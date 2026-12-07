import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/loop/region_range.dart';

void main() {
  group('fraction', () {
    test('曲の長さに対する割合。A と B が逆でも同じ', () {
      final f = RegionRange.fraction(aMs: 30000, bMs: 60000, durationMs: 120000);
      expect(f, (start: 0.25, end: 0.5));
      expect(RegionRange.fraction(aMs: 60000, bMs: 30000, durationMs: 120000),
          f);
    });

    test('未設定・長さが分からない（0 以下）なら null', () {
      expect(RegionRange.fraction(aMs: null, bMs: 1, durationMs: 100), isNull);
      expect(RegionRange.fraction(aMs: 1, bMs: null, durationMs: 100), isNull);
      expect(RegionRange.fraction(aMs: 1, bMs: 2, durationMs: null), isNull);
      expect(RegionRange.fraction(aMs: 1, bMs: 2, durationMs: 0), isNull);
      expect(RegionRange.fraction(aMs: 1, bMs: 2, durationMs: -5), isNull);
    });

    test('曲の長さを超える位置は端に丸める', () {
      expect(RegionRange.fraction(aMs: -500, bMs: 999999, durationMs: 1000),
          (start: 0.0, end: 1.0));
    });
  });

  group('span', () {
    test('ふつうは割合どおり', () {
      final s = RegionRange.span((start: 0.25, end: 0.5), 200, minWidth: 4);
      expect(s, (left: 50.0, right: 100.0));
    });

    test('100 万時間の曲の 10 秒でも、下限の幅で見える', () {
      const durationMs = 1000000 * 3600 * 1000;
      final f = RegionRange.fraction(
          aMs: durationMs ~/ 2, bMs: durationMs ~/ 2 + 10000, durationMs: durationMs)!;
      final s = RegionRange.span(f, 300, minWidth: 4);
      expect(s.right - s.left, closeTo(4, 1e-6));
      expect((s.left + s.right) / 2, closeTo(150, 0.01));
    });

    test('端の短い区間は、はみ出さずに内側へ寄る', () {
      final head = RegionRange.span((start: 0, end: 0.001), 100, minWidth: 4);
      expect(head, (left: 0.0, right: 4.0));
      final tail = RegionRange.span((start: 0.999, end: 1), 100, minWidth: 4);
      expect(tail, (left: 96.0, right: 100.0));
    });

    test('幅が 0 や下限より狭くても壊れない', () {
      expect(RegionRange.span((start: 0.2, end: 0.3), 0, minWidth: 4),
          (left: 0.0, right: 0.0));
      final s = RegionRange.span((start: 0.5, end: 0.5), 2, minWidth: 4);
      expect(s, (left: 0.0, right: 2.0));
    });
  });

  group('thin', () {
    test('各本はその範囲の最大値', () {
      expect(RegionRange.thin([0.1, 0.9, 0.2, 0.3, 0.5, 0.4], 3),
          [0.9, 0.3, 0.5]);
    });

    test('本数より短ければそのまま。空・0 本は空', () {
      expect(RegionRange.thin([0.1, 0.2], 10), [0.1, 0.2]);
      expect(RegionRange.thin(const [], 10), isEmpty);
      expect(RegionRange.thin([0.1, 0.2], 0), isEmpty);
    });
  });
}
