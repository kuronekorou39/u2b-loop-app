import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/video_recorded_at.dart';
import 'package:u2b_loop_app/services/local_media_import.dart';

Uint8List _box(String type, List<int> body) => Uint8List.fromList([
      ...(ByteData(4)..setUint32(0, body.length + 8)).buffer.asUint8List(),
      ...ascii.encode(type),
      ...body,
    ]);

List<int> _mvhd(DateTime utc) => _box('mvhd', [
      0, 0, 0, 0, //
      ...(ByteData(4)
            ..setUint32(0, utc.difference(DateTime.utc(1904)).inSeconds))
          .buffer
          .asUint8List(),
      ...List.filled(92, 0),
    ]);

void main() {
  const placeholder =
      'image_4AADFE5F-B31C-4E69-9D57-51FABE8C0D09_1797179434.mov';
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('recorded'));
  tearDown(() => dir.deleteSync(recursive: true));

  String write(List<int> moovBody) {
    final f = File('${dir.path}/a.mov')
      ..writeAsBytesSync([
        ..._box('ftyp', List.filled(12, 0)),
        ..._box('mdat', List.filled(5000, 7)),
        ..._box('moov', moovBody),
      ]);
    return f.path;
  }

  test('iPhone の撮影日時（撮った場所の時刻）を優先する', () async {
    final path = write([
      ..._mvhd(DateTime.utc(2026, 12, 13)),
      ...ascii.encode(
          'com.apple.quicktime.creationdate....2026-12-01T19:34:22+0900'),
    ]);
    expect(await videoRecordedAt(path), DateTime(2026, 12, 1, 19, 34, 22));
    expect(await LocalMediaImport.titleFor(path, placeholder),
        '2026-12-01 19:34');
  });

  test('無ければ目次の作成日時', () async {
    final at = DateTime.utc(2026, 12, 13, 3, 4, 5);
    expect(await videoRecordedAt(write(_mvhd(at))), at.toLocal());
  });

  test('読めないときと、ふつうの名前はそのまま', () async {
    expect(await videoRecordedAt('${dir.path}/none.mov'), isNull);
    final broken = File('${dir.path}/b.mov')..writeAsBytesSync([1, 2, 3]);
    expect(await LocalMediaImport.titleFor(broken.path, placeholder), placeholder);
    expect(await LocalMediaImport.titleFor(write(_mvhd(DateTime.utc(2026))), 'live.mov'),
        'live.mov');
  });
}
