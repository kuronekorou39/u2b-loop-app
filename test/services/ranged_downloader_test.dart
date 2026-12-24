import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/services/ranged_downloader.dart';

void main() {
  final body = Uint8List.fromList([for (var i = 0; i < 1000; i++) i % 251]);
  late HttpServer server;
  late Directory dir;
  late File out;
  String? reason;

  /// [reply] は（何回目の要求か, 頼まれた先頭, 終わり）→（状態, 実際の先頭, 終わり）
  Future<DownloadState> download(
      (int, int, int) Function(int n, int from, int to) reply,
      {int total = 1000}) async {
    var n = 0;
    server.listen((req) async {
      final m = RegExp(r'bytes=(\d+)-(\d+)')
          .firstMatch(req.headers.value('range')!)!;
      final (status, from, to) =
          reply(++n, int.parse(m.group(1)!), int.parse(m.group(2)!));
      final res = req.response..statusCode = status;
      if (status == 206) {
        res.headers.set('content-range', 'bytes $from-$to/${body.length}');
      }
      res.add(body.sublist(from, to + 1));
      await res.close();
    });
    return RangedDownloader.download(
        'http://127.0.0.1:${server.port}/v', total, out,
        chunk: 400, onFailed: (r) => reason = r);
  }

  setUp(() async {
    reason = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    dir = await Directory.systemTemp.createTemp('ranged');
    out = File('${dir.path}/out');
  });
  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  test('分けて落としたものをつなぐと元と同じになる', () async {
    expect(await download((n, from, to) => (206, from, to)), DownloadState.ok);
    expect(await out.readAsBytes(), body);
  });

  test('途中の要求に 200 で先頭から返ったら、継ぎ足さずに失敗にする', () async {
    expect(await download((n, from, to) => n == 1 ? (206, from, to) : (200, 0, 999)),
        DownloadState.failed);
    expect(reason, contains('範囲が違う'));
  });

  test('頼んだのと違う範囲が返ったら失敗にする', () async {
    expect(await download((n, from, to) => (206, 0, to - from)),
        DownloadState.failed);
  });

  test('最初の要求に 200 で全体が返るのは成功', () async {
    expect(await download((n, from, to) => (200, 0, 999)), DownloadState.ok);
    expect(await out.readAsBytes(), body);
  });

  test('全体のはずの応答が短ければ失敗にする', () async {
    expect(await download((n, from, to) => (200, 0, 499)), DownloadState.failed);
    expect(reason, contains('長さが違う'));
  });

  test('長さが分からないときは、短い応答を終わりとみなす', () async {
    expect(
        await download((n, from, to) => (206, from, to > 999 ? 999 : to),
            total: 0),
        DownloadState.ok);
    expect(await out.readAsBytes(), body);
  });
}
