import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:u2b_loop_app/services/youtube_http.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// 動画の配信サーバー（googlevideo）の一部は、HEAD に keep-alive と答えながら同じ接続の
/// 次のリクエストには答えずに閉じる。youtube_explode_dart は同じ URL に HEAD を 2 回続けて
/// 送るので、そういうサーバーの動画（S9pj8HZRypA）が「The page needs to be reloaded.」で
/// 再生できなかった。HEAD は接続を使い回さないようにして避ける。
///
/// 本物の接続を使うので testWidgets は使わない（テストのバインディングは HTTP を差し替える）
void main() {
  late ServerSocket server;
  late Uri url;
  var connections = 0;

  setUp(() async {
    connections = 0;
    // 接続の最初のリクエストには keep-alive で答え、2 つめが来たら答えずに閉じる
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((socket) {
      connections++;
      var requests = 0;
      var buffer = '';
      socket.listen((data) {
        buffer += latin1.decode(data);
        while (buffer.contains('\r\n\r\n')) {
          buffer = buffer.substring(buffer.indexOf('\r\n\r\n') + 4);
          requests++;
          if (requests > 1) {
            socket.destroy();
            return;
          }
          socket.add(latin1.encode('HTTP/1.1 200 OK\r\n'
              'Content-Length: 1000\r\n'
              'Connection: keep-alive\r\n\r\n'));
        }
      }, onError: (_) {}, onDone: socket.destroy);
    });
    url = Uri.parse('http://127.0.0.1:${server.port}/videoplayback?itag=18');
  });

  tearDown(() => server.close());

  test('そのままの http クライアントでは 2 回目の HEAD が閉じた接続を使い回して落ちる', () async {
    final client = http.Client();
    addTearDown(client.close);
    expect((await client.head(url)).statusCode, 200);
    await expectLater(
      client.head(url),
      throwsA(isA<http.ClientException>().having((e) => e.message, 'message',
          contains('Connection closed before full header was received'))),
    );
  });

  test('YoutubeRequestClient なら HEAD を続けて送っても毎回新しい接続で通る', () async {
    final client = YoutubeRequestClient(http.Client());
    addTearDown(client.close);
    for (var i = 0; i < 3; i++) {
      expect((await client.head(url)).statusCode, 200);
    }
    expect(connections, 3);
  });

  test('GET は接続を使い回せるまま（ダウンロードを遅くしない）', () async {
    final seen = <(String, bool)>[];
    final client = YoutubeRequestClient(_Recorder(seen));
    await client.get(url);
    await client.head(url);
    expect(seen, [('GET', true), ('HEAD', false)]);
  });

  test('www.youtube.com（watch ページ・player）は接続を使い回さない', () async {
    // 同じ接続で watch ページを続けて取ると、ときどきボット確認のページが返り、
    // ライブラリが「動画が無い」と判断して読み込みエラーになっていた
    final seen = <(String, bool)>[];
    final client = YoutubeRequestClient(_Recorder(seen));
    await client.get(Uri.parse('https://www.youtube.com/watch?v=PeSVLxLFjwA'));
    await client.post(Uri.parse('https://www.youtube.com/youtubei/v1/player'));
    await client.get(Uri.parse('https://rr1---sn-x.googlevideo.com/videoplayback'));
    expect(seen, [('GET', false), ('POST', false), ('GET', true)]);
  });

  group('watch ページのボット確認', () {
    final watch = Uri.parse('https://www.youtube.com/watch?v=PeSVLxLFjwA');
    const bot = '<html>"status":"LOGIN_REQUIRED","reason":"Sign in to confirm you’re not a bot"</html>';
    const ok = '<html><meta property="og:url" content="x"><div id="player"></div></html>';

    test('ボット確認のページなら新しい接続で取り直し、通った中身を返す', () async {
      final pages = [bot, ok];
      final seen = <(String, bool)>[];
      final client = YoutubeRequestClient(_Pages(pages, seen));
      final res = await client.get(watch);
      expect(res.body, ok);
      expect(seen, [('GET', false), ('GET', false)]);
    });

    test('取り直しても駄目なら「動画が無い」ではなくボット判定で失敗する（曲に印を残さない）', () async {
      final pages = List.filled(YoutubeRequestClient.botRetries + 1, bot);
      final seen = <(String, bool)>[];
      final client = YoutubeRequestClient(_Pages(pages, seen));
      await expectLater(
        client.get(watch),
        throwsA(isA<VideoUnplayableException>()
            .having((e) => e.toString(), 'message', contains('not a bot'))),
      );
      expect(seen, hasLength(YoutubeRequestClient.botRetries + 1));
    });

    test('ふつうのページは 1 回で返す', () async {
      final seen = <(String, bool)>[];
      final client = YoutubeRequestClient(_Pages([ok], seen));
      expect((await client.get(watch)).body, ok);
      expect(seen, hasLength(1));
    });
  });

  test('HLS の一覧は取りに行かず、ストリーム 0 件の一覧を返す', () async {
    // VISIONOS の HLS の一覧に長さの無い行があるとライブラリが落ち、取れていた映像・音声も
    // 捨てられていた（PeSVLxLFjwA）。アプリは HLS を使わないので空にする
    final seen = <(String, bool)>[];
    final client = YoutubeRequestClient(_Recorder(seen));
    final res = await client.get(Uri.parse(
        'https://manifest.googlevideo.com/api/manifest/hls_variant/expire/1/id/x/file/index.m3u8'));
    expect(res.statusCode, 200);
    expect(res.body, YoutubeRequestClient.emptyHlsPlaylist);
    expect(seen, isEmpty);
    expect(
        YoutubeRequestClient.isHlsManifest(
            Uri.parse('https://rr1---sn-x.googlevideo.com/videoplayback?itag=18')),
        isFalse);
  });
}

/// 送られたリクエストのメソッドと、接続を使い回すかどうかを記録する
class _Recorder extends http.BaseClient {
  _Recorder(this.seen);

  final List<(String, bool)> seen;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    seen.add((request.method, request.persistentConnection));
    return http.StreamedResponse(const Stream.empty(), 200, request: request);
  }
}

/// 順に [pages] を返す（watch ページの取り直しを見る）
class _Pages extends http.BaseClient {
  _Pages(this.pages, this.seen);

  final List<String> pages;
  final List<(String, bool)> seen;
  var _i = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    seen.add((request.method, request.persistentConnection));
    final body = utf8.encode(pages[_i++]);
    return http.StreamedResponse(Stream.value(body), 200,
        contentLength: body.length, request: request);
  }
}
