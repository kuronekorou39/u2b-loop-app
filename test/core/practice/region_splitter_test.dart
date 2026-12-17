import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/loop/region_edit_controller.dart';
import 'package:u2b_loop_app/core/practice/region_splitter.dart';
import 'package:u2b_loop_app/models/loop_region.dart';

void main() {
  LoopRegion region(String name, int? a, int? b) =>
      LoopRegion(id: name, name: name, pointAMs: a, pointBMs: b);

  group('RegionSplitter.bars', () {
    // BPM 120 = 1 拍 500ms。3 拍子の 1 小節は 1500ms
    List<(String, int?, int?)> split(int a, int b,
            {double? offset, int meter = 3, int bars = 2}) =>
        RegionSplitter.bars(region('x', a, b),
                periodMs: 500,
                beatOffsetMs: offset,
                beatsPerBar: meter,
                barsPerChunk: bars)
            .map((p) => (p.name, p.pointAMs, p.pointBMs))
            .toList();

    test('A から数えて小節ごとに割り、B は次の区間の 1 拍目まで含める', () {
      expect(split(1000, 10000), [
        ('1-2小節', 1000, 4500),
        ('3-4小節', 4000, 7500),
        ('5-6小節', 7000, 10000),
      ]);
    });

    test('4 拍子・1 小節ずつ', () {
      expect(split(0, 6000, meter: 4, bars: 1), [
        ('1小節', 0, 2500),
        ('2小節', 2000, 4500),
        ('3小節', 4000, 6000),
      ]);
    });

    test('終わりの余りが 1 小節に満たなければ前の区間に含める', () {
      // 3000 ごとに切ると 7000 の後ろは 1000（1 小節 1500 に満たない）
      expect(split(1000, 8000), [
        ('1-2小節', 1000, 4500),
        ('3-5小節', 4000, 8000),
      ]);
    });

    test('拍の格子があれば、切れ目を A に一番近い拍から数える（最初の A は動かさない）', () {
      // 拍は 100, 600, 1100, …。A = 1000 に近い拍は 1100
      expect(split(1000, 8200, offset: 100), [
        ('1-2小節', 1000, 4600),
        ('3-5小節', 4100, 8200),
      ]);
    });

    test('1 つにしかならない区間・A・B がそろっていない区間は割らない', () {
      expect(split(0, 4000), isEmpty);
      expect(
          RegionSplitter.bars(region('x', 0, null),
              periodMs: 500, beatsPerBar: 3, barsPerChunk: 2),
          isEmpty);
      expect(
          RegionSplitter.bars(region('x', 0, 10000),
              periodMs: 0, beatsPerBar: 3, barsPerChunk: 2),
          isEmpty);
    });
  });

  group('RegionSplitter.equal', () {
    test('同じ長さに割り、隙間も重なりも無い', () {
      final parts = RegionSplitter.equal(region('Part 2', 25000, 49000), 4);
      expect(parts.map((p) => (p.name, p.pointAMs, p.pointBMs)), [
        ('Part 2 (1/4)', 25000, 31000),
        ('Part 2 (2/4)', 31000, 37000),
        ('Part 2 (3/4)', 37000, 43000),
        ('Part 2 (4/4)', 43000, 49000),
      ]);
      expect(parts.map((p) => p.id).toSet().length, 4);
    });

    test('割り切れなくても最後は元の B', () {
      final parts = RegionSplitter.equal(region('x', 0, 10000), 3);
      expect(parts.map((p) => p.pointAMs), [0, 3333, 6666]);
      expect(parts.last.pointBMs, 10000);
    });

    test('長い名前は区間名の長さに収める', () {
      final parts = RegionSplitter.equal(region('あ' * 20, 0, 10000), 2);
      expect(parts.first.name, '${'あ' * 14} (1/2)');
    });

    test('A・B がそろっていない区間・短すぎる区間は割らない', () {
      expect(RegionSplitter.equal(region('x', 0, null), 2), isEmpty);
      expect(RegionSplitter.equal(region('x', 5000, 5000), 2), isEmpty);
      expect(RegionSplitter.equal(region('x', 0, 3000), 4), isEmpty);
      expect(RegionSplitter.equal(region('x', 0, 10000), 1), isEmpty);
    });
  });

  group('RegionEditController', () {
    test('addAll: 同じ A・B の区間は足さず、上限で止まる', () {
      final editor = RegionEditController(
          regions: [region('a', 0, 1000)], selected: 0, maxRegions: 3);
      final added = editor.addAll([
        region('dup', 0, 1000),
        region('b', 1000, 2000),
        region('c', 2000, 3000),
        region('d', 3000, 4000),
      ]);
      expect(added, 2);
      expect(editor.regions.map((r) => r.name), ['a', 'b', 'c']);
      expect(editor.selected, 0);
    });

    test('replace: 選択中を割ると最初の 1 つ、後ろを選んでいたらずれる', () {
      List<LoopRegion> list() =>
          [region('a', 0, 1000), region('b', 1000, 2000), region('c', 2000, 3000)];
      final parts = [region('b1', 1000, 1500), region('b2', 1500, 2000)];

      final onIt = RegionEditController(regions: list(), selected: 1);
      expect(onIt.replace(1, parts), isTrue);
      expect(onIt.regions.map((r) => r.name), ['a', 'b1', 'b2', 'c']);
      expect(onIt.selected, 1);

      final after = RegionEditController(regions: list(), selected: 2);
      after.replace(1, parts);
      expect(after.current!.name, 'c');

      final before = RegionEditController(regions: list(), selected: 0);
      before.replace(1, parts);
      expect(before.current!.name, 'a');
    });

    test('replace: 上限を超えるなら何もしない', () {
      final editor = RegionEditController(
          regions: [region('a', 0, 1000), region('b', 1000, 2000)],
          selected: 0,
          maxRegions: 2);
      expect(
          editor.replace(
              0, [region('a1', 0, 500), region('a2', 500, 1000)]),
          isFalse);
      expect(editor.regions.length, 2);
    });
  });

  group('RegionSplitter.follow', () {
    List<(int?, int?)> follow(List<LoopRegion> refs, int end,
            {double? Function(double, double)? rise}) =>
        RegionSplitter.follow(refs,
                endMs: end, riseNear: rise, name: (i) => 'n$i')
            .map((p) => (p.pointAMs, p.pointBMs))
            .toList();

    test('手本が 1 つなら B から同じ長さで、余りが半分未満なら前に含める', () {
      expect(follow([region('a', 1000, 5000)], 18000), [
        (5000, 9000),
        (9000, 13000),
        (13000, 18000),
      ]);
    });

    test('手本が続いて 2 つなら A から A の間隔で、重なりもまねる', () {
      // 間隔 4000、1 つ目は 500 重なっている
      final refs = [region('a', 1000, 5500), region('b', 5000, 9500)];
      expect(follow(refs, 21000), [
        (9000, 13500),
        (13000, 17500),
        (17000, 21000),
      ]);
    });

    test('切れ目は立ち上がりに寄せ、寄せたところから次を数える', () {
      // 立ち上がりは毎回 100ms 遅れる（テンポが少しずつ遅くなる曲）
      double? rise(double t, double w) => t + 100;
      expect(follow([region('a', 0, 4000)], 16000, rise: rise), [
        (4000, 8100),
        (8100, 12200),
        (12200, 16000),
      ]);
    });

    test('後ろに半分も残らなければ空', () {
      expect(follow([region('a', 0, 4000)], 5000), isEmpty);
    });

    test('referenceChain は手前に続けて置いた区間をたどる', () {
      final regions = [
        region('x', 0, 2000),
        region('a', 10000, 14000),
        region('b', 14000, 18000),
      ];
      expect(RegionSplitter.referenceChain(regions, 2).map((r) => r.name),
          ['a', 'b']);
      expect(RegionSplitter.referenceChain(regions, 1).map((r) => r.name),
          ['a']);
    });
  });
}
