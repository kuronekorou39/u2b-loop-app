import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/providers/loudness_scan_provider.dart';

/// 音量正規化のための、曲の大きさのまとめての計測
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
  });
  tearDownAll(() => Hive.close());

  late List<LoopItem> items;
  setUp(() async {
    await AppBoxes.loopItems.clear();
    items = [
      for (var i = 0; i < 4; i++)
        LoopItem(id: 'i$i', title: '曲$i', uri: 'u$i', sourceType: 'local'),
    ];
    for (final i in items) {
      await AppBoxes.loopItems.put(i.id, i);
    }
  });

  /// 測った順を記録する。[fail] の曲は測れない（大きさが残らない）
  (LoudnessScanNotifier, List<String>) setUpScan(
      {Set<String> fail = const {}}) {
    final measured = <String>[];
    final container = ProviderContainer(overrides: [
      loudnessScanProvider.overrideWith((ref) => LoudnessScanNotifier(ref,
              pause: Duration.zero, measure: (item) async {
            measured.add(item.id);
            if (fail.contains(item.id)) throw StateError('開けない');
            AppBoxes.loopItems.get(item.id)!.loudnessDb = -10;
          })),
    ]);
    addTearDown(container.dispose);
    return (container.read(loudnessScanProvider.notifier), measured);
  }

  Future<void> settle(LoudnessScanNotifier scan) async {
    for (var i = 0; i < 50 && scan.state != null; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('測っていない曲だけを順に測り、終わると止まる', () async {
    items[1].loudnessDb = -12;
    final (scan, measured) = setUpScan();
    scan.start(items);
    expect(scan.state!.total, 3);
    await settle(scan);
    expect(scan.state, isNull);
    expect(measured, ['i0', 'i2', 'i3']);
    expect(LoudnessScanNotifier.coverage(items), (measured: 4, total: 4));
  });

  test('30 分を超える曲は測らない（数にも入れない）', () async {
    items[0].durationMs = 31 * 60 * 1000;
    final (scan, measured) = setUpScan();
    expect(LoudnessScanNotifier.coverage(items), (measured: 0, total: 3));
    scan.start(items);
    await settle(scan);
    expect(measured, ['i1', 'i2', 'i3']);
    expect(LoudnessScanNotifier.coverage(items), (measured: 3, total: 3));
  });

  test('測れなかった曲は、この起動中はもう取りに行かない', () async {
    final (scan, measured) = setUpScan(fail: {'i2'});
    scan.start(items);
    await settle(scan);
    expect(measured, ['i0', 'i1', 'i2', 'i3']);
    expect(LoudnessScanNotifier.coverage(items), (measured: 3, total: 4));

    scan.start(items);
    expect(scan.state, isNull);
    expect(measured.length, 4);
  });

  test('止めると、いまの曲で終わる。動いている間に足した曲は列に入る', () async {
    final (scan, measured) = setUpScan();
    scan.start(items.take(2));
    scan.start(items);
    expect(scan.state!.total, 4);
    scan.stop();
    await settle(scan);
    expect(scan.state, isNull);
    expect(measured, ['i0']);
  });

  test('同じ曲が 2 回入っているプレイリストは 1 曲と数える', () {
    expect(LoudnessScanNotifier.coverage([...items, items.first]),
        (measured: 0, total: 4));
  });
}
