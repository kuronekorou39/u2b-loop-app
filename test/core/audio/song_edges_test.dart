import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/audio/song_edges.dart';

void main() {
  // 窓は 16 秒・8 秒ずらし。窓 i は i×8 秒〜i×8+16 秒
  group('SongEdges.extend', () {
    test('和音が続く歌い出しは曲頭まで広げる', () {
      final tonal = List.filled(20, 0.8);
      final r = SongEdges.extend(tonal,
          beatStartMs: 78000, beatEndMs: 160000, lengthMs: 168000);
      expect(r.startMs, 0);
    });

    test('和音が途切れた所（セリフ）で止める', () {
      final tonal = List.filled(20, 0.8);
      tonal[2] = 0.3; // 16〜32 秒
      final r = SongEdges.extend(tonal,
          beatStartMs: 60000, beatEndMs: 160000, lengthMs: 168000);
      expect(r.startMs, 24000);
    });

    test('頭は、わずかに届かない窓 1 つなら越える', () {
      final tonal = List.filled(20, 0.6);
      tonal[4] = 0.49; // 32〜48 秒
      final r = SongEdges.extend(tonal,
          beatStartMs: 50000, beatEndMs: 160000, lengthMs: 168000);
      expect(r.startMs, 0);
    });

    test('届かない窓が 2 つ続けば止める', () {
      final tonal = List.filled(20, 0.6);
      tonal[3] = 0.45;
      tonal[4] = 0.45;
      final r = SongEdges.extend(tonal,
          beatStartMs: 50000, beatEndMs: 160000, lengthMs: 168000);
      expect(r.startMs, 40000);
    });

    test('拍の始まりの手前がセリフなら広げない', () {
      final tonal = List.filled(20, 0.3);
      final r = SongEdges.extend(tonal,
          beatStartMs: 50000, beatEndMs: 120000, lengthMs: 168000);
      expect(r.startMs, 50000);
      expect(r.endMs, 120000);
    });

    test('歌い上げる終わりは曲末まで広げる', () {
      final tonal = List.filled(20, 0.8);
      final r = SongEdges.extend(tonal,
          beatStartMs: 0, beatEndMs: 100000, lengthMs: 170000);
      expect(r.endMs, 170000);
    });

    test('終わりも和音が途切れた所で止める', () {
      final tonal = List.filled(20, 0.8);
      tonal[15] = 0.2; // 120〜136 秒
      final r = SongEdges.extend(tonal,
          beatStartMs: 0, beatEndMs: 100000, lengthMs: 170000);
      expect(r.endMs, 14 * 8000 + 16000);
    });

    test('窓が無い短い曲はそのまま', () {
      final r = SongEdges.extend(const [],
          beatStartMs: 1000, beatEndMs: 9000, lengthMs: 10000);
      expect(r, (startMs: 1000, endMs: 9000));
    });
  });
}
