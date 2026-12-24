import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/services/playback/media_integrity.dart';

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('integrity'));
  tearDown(() => dir.delete(recursive: true));

  List<int> box(String type, int content) {
    final size = content + 8;
    return [
      size >> 24 & 255, size >> 16 & 255, size >> 8 & 255, size & 255,
      ...type.codeUnits,
      ...List.filled(content, 7),
    ];
  }

  final whole = [
    ...box('ftyp', 16),
    ...box('moov', 300),
    for (var i = 0; i < 4; i++) ...[...box('moof', 40), ...box('mdat', 900)],
  ];
  var n = 0;
  Future<bool> check(List<int> bytes) async {
    final f = File('${dir.path}/${n++}.mp4');
    await f.writeAsBytes(bytes);
    return MediaIntegrity.isIntact(f);
  }

  test('そろっている mp4 は通す', () async {
    expect(await check(whole), isTrue);
  });

  test('途中で切れたもの・先頭が紛れ込んだものは壊れている', () async {
    expect(await check(whole.sublist(0, whole.length ~/ 2)), isFalse);
    expect(await check(whole.sublist(0, whole.length - 1)), isFalse);
    expect(await check([...whole.sublist(0, whole.length ~/ 2), ...whole]),
        isFalse);
  });

  test('長さが 64 ビットの箱と「終わりまで」の箱も読める', () async {
    expect(
        await check([
          ...box('ftyp', 16),
          0, 0, 0, 1, ...'mdat'.codeUnits, 0, 0, 0, 0, 0, 0, 0, 26, //
          ...List.filled(10, 7),
          0, 0, 0, 0, ...'mdat'.codeUnits, 1, 2, 3,
        ]),
        isTrue);
  });

  test('mp4 でないもの（webm）は調べずに通す', () async {
    expect(await check([0x1A, 0x45, 0xDF, 0xA3, ...List.filled(500, 1)]), isTrue);
  });

  test('無いファイルは false', () async {
    expect(await MediaIntegrity.isIntact(File('${dir.path}/none.mp4')), isFalse);
  });
}
