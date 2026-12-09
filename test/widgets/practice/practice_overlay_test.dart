import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:media_kit/media_kit.dart' show PlatformPlayer, Player, PlayerState;
import 'package:u2b_loop_app/core/practice/practice_ladder.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/core/theme/app_theme.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/loop_region.dart';
import 'package:u2b_loop_app/models/loop_state.dart';
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';
import 'package:u2b_loop_app/providers/practice_provider.dart';
import 'package:u2b_loop_app/services/practice_click.dart';
import 'package:u2b_loop_app/widgets/practice/practice_overlay.dart';

class _FakePlayer implements Player {
  PlayerState _s = const PlayerState(rate: 1.0);

  @override
  PlayerState get state => _s;
  @override
  PlatformPlayer? platform;
  @override
  Future<void> seek(Duration d, {bool synchronized = true}) async =>
      _s = _s.copyWith(position: d);
  @override
  Future<void> setRate(double r, {bool synchronized = true}) async =>
      _s = _s.copyWith(rate: r);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeLoop extends StateNotifier<LoopState> implements LoopNotifier {
  _FakeLoop() : super(const LoopState());

  @override
  void Function()? onRepEnd;
  @override
  void setPointA(Duration? d) => state = state.copyWith(pointA: () => d);
  @override
  void setPointB(Duration? d) => state = state.copyWith(pointB: () => d);
  @override
  void setGap(double seconds) => state = state.copyWith(gapSeconds: seconds);
  @override
  void setChainRegions(bool on) => state = state.copyWith(chainRegions: on);
  @override
  void toggleEnabled() => state = state.copyWith(enabled: !state.enabled);

  void setInGap(bool inGap) => state = state.copyWith(
      isInGap: inGap,
      gapEndsAt: () =>
          inGap ? DateTime.now().add(const Duration(seconds: 3)) : null);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

typedef _ClickCall = ({double? beatMs, int countInBeats, double repMs, bool clicks});

/// クリックの予約を記録するだけ（本物は一時ファイルと効果音のプレイヤーが要る）
class _FakeClick implements PracticeClick {
  final calls = <_ClickCall>[];
  int cancels = 0;

  @override
  Future<void> schedule({
    required DateTime repStartsAt,
    required double? beatMs,
    required int countInBeats,
    required double repMs,
    required bool clicks,
    required double volume,
  }) async =>
      calls.add((
        beatMs: beatMs,
        countInBeats: countInBeats,
        repMs: repMs,
        clicks: clicks
      ));

  @override
  void cancel() => cancels++;
}

void main() {
  setUpAll(() async {
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox(AppBoxes.practiceName, bytes: Uint8List(0));
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
  });
  tearDownAll(() => Hive.close());

  late _FakeLoop loop;

  setUp(() async {
    await AppBoxes.practice.clear();
    await AppBoxes.loopItems.put(
        'song',
        LoopItem(
            id: 'song',
            title: 't',
            uri: 'u',
            sourceType: SourceTypes.local,
            regions: [
              LoopRegion(id: '1', name: 'Part 1', pointAMs: 0, pointBMs: 10000),
            ]));
    loop = _FakeLoop();
  });

  /// 練習を始めた状態の動画枠（縦画面の 16:9）
  Future<ProviderContainer> pumpOverlay(WidgetTester tester,
      {bool fullscreen = false, VoidCallback? onToggleFullscreen}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        playerProvider.overrideWithValue(_FakePlayer()),
        loopProvider.overrideWith((ref) => loop),
        practiceClickProvider.overrideWithValue(_FakeClick()),
        playingProvider.overrideWith((ref) => Stream.value(true)),
        positionProvider
            .overrideWith((ref) => Stream.value(const Duration(seconds: 4))),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 202,
              child: Consumer(builder: (context, ref, _) {
                final session = ref.watch(practiceProvider);
                return session == null
                    ? const SizedBox()
                    : PracticeOverlay(
                        session: session,
                        video: const Placeholder(),
                        fullscreen: fullscreen,
                        onToggleFullscreen: onToggleFullscreen,
                      );
              }),
            ),
          ),
        ),
      ),
    ));
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    c.read(practiceProvider.notifier).start('song');
    await tester.pump();
    return c;
  }

  final missArea = find.byKey(const ValueKey('practiceMissArea'));
  final undo = find.byKey(const ValueKey('practiceUndoMiss'));

  testWidgets('段階・速度が出る。360 幅で溢れない', (tester) async {
    await pumpOverlay(tester);
    expect(find.text('① 見本あり'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.byType(Placeholder), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('動画枠を叩くとミス。取り消すと消える', (tester) async {
    final c = await pumpOverlay(tester);
    expect(undo.hitTestable(), findsNothing);

    await tester.tapAt(tester.getCenter(missArea));
    await tester.pump();
    expect(c.read(practiceProvider)!.missFlagged, isTrue);
    expect(undo.hitTestable(), findsOneWidget);

    await tester.tap(undo);
    await tester.pump();
    expect(c.read(practiceProvider)!.missFlagged, isFalse);
    expect(undo.hitTestable(), findsNothing);
  });

  testWidgets('周の間に叩くと直前の周がミスになり、結果の 1 行が変わる', (tester) async {
    final c = await pumpOverlay(tester);
    loop.onRepEnd!();
    loop.setInGap(true);
    await tester.pump();
    expect(find.text('成功 あと 2 回'), findsOneWidget);

    await tester.tapAt(tester.getCenter(missArea));
    await tester.pump();
    expect(find.text('成功 あと 2 回'), findsNothing);
    expect(c.read(practiceProvider)!.ladder.cleanStreak, 0);
    expect(undo.hitTestable(), findsOneWidget);
  });

  testWidgets('周の間は、始まるまでの秒数を出す', (tester) async {
    await pumpOverlay(tester);
    expect(find.text('3'), findsNothing);
    loop.onRepEnd!();
    loop.setInGap(true);
    await tester.pump();
    expect(find.text('3'), findsOneWidget);

    loop.setInGap(false);
    await tester.pump();
    expect(find.text('3'), findsNothing);
  });

  testWidgets('右上のボタンで全画面に入る（ミスにはならない）', (tester) async {
    var toggled = 0;
    final c = await pumpOverlay(tester, onToggleFullscreen: () => toggled++);
    expect(find.byTooltip('一時停止'), findsNothing);
    await tester.tap(find.byTooltip('全画面'));
    expect(toggled, 1);
    expect(c.read(practiceProvider)!.missFlagged, isFalse);
  });

  testWidgets('全画面では、解除と再生・一時停止のボタンも出る', (tester) async {
    await pumpOverlay(tester, fullscreen: true, onToggleFullscreen: () {});
    await tester.pump();
    expect(find.byTooltip('全画面を解除'), findsOneWidget);
    expect(find.byTooltip('一時停止'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('映像なしの段階は動画を覆う（動画は外さない）', (tester) async {
    final c = await pumpOverlay(tester);
    c.read(practiceProvider.notifier).setStage(PracticeStage.audioOnly);
    await tester.pump();
    expect(c.read(practiceProvider)!.ladder.stage, PracticeStage.audioOnly);
    expect(find.text('② 映像なし'), findsOneWidget);
    expect(find.text('音だけを聞いて弾く'), findsOneWidget);
    expect(find.byType(Placeholder), findsOneWidget);
  });

  testWidgets('左上の札を押すと段階を選べる（ミスにはならない）', (tester) async {
    final c = await pumpOverlay(tester);
    await tester.tap(find.byKey(const ValueKey('practiceStageTag')));
    await tester.pumpAndSettle();
    expect(c.read(practiceProvider)!.missFlagged, isFalse);

    await tester.tap(find.text('③ 見本なし'));
    await tester.pumpAndSettle();
    expect(c.read(practiceProvider)!.ladder.stage, PracticeStage.solo);
    expect(c.read(practiceProvider)!.mutes, isTrue);
    expect(find.text('何も見ず、聞かずに弾く'), findsOneWidget);
  });
}
