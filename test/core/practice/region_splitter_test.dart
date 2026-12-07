import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/loop/region_edit_controller.dart';
import 'package:u2b_loop_app/core/practice/region_splitter.dart';
import 'package:u2b_loop_app/models/loop_region.dart';

void main() {
  LoopRegion region(String name, int? a, int? b) =>
      LoopRegion(id: name, name: name, pointAMs: a, pointBMs: b);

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
}
