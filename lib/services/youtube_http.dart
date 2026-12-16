import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// youtube_explode_dart を作る入口。`YoutubeExplode()` を直に呼ばずにこれを使う
/// （通信のクライアントを [YoutubeRequestClient] にするため）
YoutubeExplode newYoutubeExplode() => YoutubeExplode(
      httpClient: YoutubeHttpClient(YoutubeRequestClient(http.Client())),
    );

/// youtube_explode_dart の通信を、YouTube 側の癖に合わせて少し変える http クライアント。
///
/// **HEAD は接続を使い回さない。** 動画の配信サーバー（googlevideo）の一部は、HEAD に
/// 「Connection: keep-alive」と答えながら、同じ接続に次のリクエストが来ると答えずに閉じる。
/// dart:io はその接続を使い回して「Connection closed before full header was received」で
/// 失敗する（ブラウザや curl は自動でやり直すので見えない）。youtube_explode_dart は 360p の
/// 一体型（itag 18）の長さを HEAD で聞き、すぐに同じ URL へ HEAD を送って使えるかを確かめるので、
/// そういうサーバーの動画では毎回 2 回目で落ちた（S9pj8HZRypA、2026-11-21）。
///
/// **www.youtube.com（watch ページと player API）も接続を使い回さない。** 同じ接続で
/// watch ページを続けて取ると、YouTube がときどき「Sign in to confirm you’re not a bot」の
/// ページを返す。ライブラリはそれを「動画が無い（unavailable）」として扱い、本来は通る
/// player の問い合わせまで進まない。プレイリストを取り込むと数曲に 1 曲が読み込みエラーに
/// なっていた（2026-12-17、デジモンのプレイリストで 26 曲中 15 曲 → 毎回新しい接続で 3 曲）。
/// それでもボット確認のページが来たら、新しい接続で [botRetries] 回まで取り直し、駄目なら
/// 「動画が無い」ではなくボット判定（時間をおけば直る）として失敗させる。「動画が無い」は
/// ずっと再生できない理由として曲に印が残り、プレイリストで飛ばされ続けるため
/// ///
/// **HLS の一覧は取らずに空で返す。** VISIONOS の応答に付く HLS の一覧には、長さ（clen）の
/// 無い行が混じることがあり、ライブラリがそこで null に `!` を付けて落ちる。そのとき、
/// すでに取れていた映像・音声専用の一覧も一緒に捨てられて、その曲は再生できなかった
/// （PeSVLxLFjwA など）。アプリは HLS を使わない（[StreamManifest.hls] を見ない）ので、
/// 空の一覧にして先へ進ませる
///
/// 動画のダウンロード（googlevideo への GET）は接続を使い回せるまま（遅くしない）
class YoutubeRequestClient extends http.BaseClient {
  YoutubeRequestClient(this._inner);

  final http.Client _inner;

  /// ボット確認のページが来たときに取り直す回数
  static const botRetries = 2;

  /// ライブラリが読める一番小さい HLS の一覧（ストリームは 0 件）
  static const emptyHlsPlaylist = '#EXTM3U\n#EXT-X-INDEPENDENT-SEGMENTS\n';

  /// [url] が HLS の一覧（hls_variant / hls_playlist）か
  static bool isHlsManifest(Uri url) =>
      url.host == 'manifest.googlevideo.com' &&
      url.path.startsWith('/api/manifest/hls');

  /// [url] が動画の watch ページか
  static bool isWatchPage(Uri url) =>
      url.host == 'www.youtube.com' && url.path == '/watch';

  /// watch ページの中身がボット確認か（動画の情報 og:url が無く、ボット確認の文がある）
  static bool isBotCheck(String body) =>
      !body.contains('og:url') && body.contains('not a bot');

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (isWatchPage(request.url) && request is http.Request) {
      return _sendWatchPage(request);
    }
    if (isHlsManifest(request.url)) {
      final body = utf8.encode(emptyHlsPlaylist);
      return http.StreamedResponse(
        Stream.value(body),
        200,
        contentLength: body.length,
        request: request,
        headers: const {'content-type': 'application/vnd.apple.mpegurl'},
      );
    }
    // 「Connection: close」で送り、答えを受け取ったら閉じる（次は新しい接続）
    if (request.method == 'HEAD' || request.url.host == 'www.youtube.com') {
      request.persistentConnection = false;
    }
    return _inner.send(request);
  }

  Future<http.StreamedResponse> _sendWatchPage(http.Request request) async {
    for (var attempt = 0;; attempt++) {
      // 送ったリクエストは使い回せないので、毎回作り直す
      final copy = http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..persistentConnection = false
        ..followRedirects = request.followRedirects
        ..maxRedirects = request.maxRedirects;
      final res = await http.Response.fromStream(await _inner.send(copy));
      if (!isBotCheck(res.body)) {
        return http.StreamedResponse(
          Stream.value(res.bodyBytes),
          res.statusCode,
          contentLength: res.bodyBytes.length,
          request: request,
          headers: res.headers,
          isRedirect: res.isRedirect,
          persistentConnection: false,
          reasonPhrase: res.reasonPhrase,
        );
      }
      if (attempt >= botRetries) {
        throw VideoUnplayableException(
            'Video page returned a bot check. Reason: Sign in to confirm you’re not a bot');
      }
      await Future.delayed(Duration(milliseconds: 400 * (attempt + 1)));
    }
  }

  @override
  void close() => _inner.close();
}
