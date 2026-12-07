import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:media_kit/media_kit.dart' show PlatformPlayer, Player, PlayerState;
import 'package:u2b_loop_app/core/practice/practice_ladder.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/loop_region.dart';
import 'package:u2b_loop_app/models/loop_state.dart';
import 'package:u2b_loop_app/models/practice_state.dart';
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';
import 'package:u2b_loop_app/providers/practice_provider.dart';
import 'package:u2b_loop_app/services/practice_click.dart';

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

/// ループの状態だけ持つ（本物は 100ms のタイマーとプレイヤーの購読が要る）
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

  void setInGap(bool inGap) => state = state.copyWith(isInGap: inGap);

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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox(AppBoxes.practiceName, bytes: Uint8List(0));
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
  });
  tearDownAll(() => Hive.close());

  const itemId = 'song';
  late _FakePlayer player;
  late _FakeLoop loop;
  late _FakeClick click;
  late ProviderContainer c;

  LoopRegion region(String id, int a, int b) =>
      LoopRegion(id: id, name: 'Part $id', pointAMs: a, pointBMs: b);

  Future<void> putItem(List<LoopRegion> regions) => AppBoxes.loopItems.put(
      itemId,
      LoopItem(
          id: itemId,
          title: 't',
          uri: 'u',
          sourceType: SourceTypes.local,
          regions: regions));

  PracticeController controller() => c.read(practiceProvider.notifier);
  PracticeSession session() => c.read(practiceProvider)!;

  /// 1 周を終える（[miss] ならその周の途中で叩いておく）
  void rep({bool miss = false}) {
    if (miss) controller().markMiss();
    loop.onRepEnd!();
  }

  setUp(() async {
    await AppBoxes.loopItems.clear();
    await AppBoxes.practice.clear();
    await putItem([region('1', 0, 10000), region('2', 10000, 20000)]);
    player = _FakePlayer();
    loop = _FakeLoop();
    click = _FakeClick();
    c = ProviderContainer(overrides: [
      playerProvider.overrideWithValue(player),
      loopProvider.overrideWith((ref) => loop),
      practiceClickProvider.overrideWithValue(click),
    ]);
    addTearDown(c.dispose);
    // 画面が watch している状態にする（ループの見張りが動く）
    c.listen(practiceProvider, (_, _) {});
  });

  test('A・B のそろった区間が無ければ始めない', () async {
    await putItem([LoopRegion(id: 'x', name: 'x', pointAMs: 5)]);
    expect(controller().start(itemId), isFalse);
    expect(c.read(practiceProvider), isNull);
  });

  test('始めると最初の区間・開始速度・ループの間 2 秒になる', () {
    expect(controller().start(itemId), isTrue);
    expect(session().regionId, '1');
    expect(session().ladder.stage, PracticeStage.withModel);
    expect(session().hidesVideo, isFalse);
    expect(player.state.rate, 0.6);
    expect(player.state.position, Duration.zero);
    expect(loop.state.enabled, isTrue);
    expect(loop.state.pointB, const Duration(seconds: 10));
    expect(loop.state.gapSeconds, PracticeController.minGapSeconds);
    expect(c.read(activeRegionIndexProvider), 0);
  });

  test('選んでいる区間が習得前なら、そこから始める', () {
    c.read(activeRegionIndexProvider.notifier).state = 1;
    controller().start(itemId);
    expect(session().regionId, '2');
    expect(loop.state.pointA, const Duration(seconds: 10));
  });

  test('ミスなしで 3 周すると速度が上がり、段階は変わらない。進み具合が保存される', () {
    controller().start(itemId);
    rep();
    expect(session().note, '成功 あと 2 回');
    rep();
    rep();
    expect(session().ladder.stage, PracticeStage.withModel);
    expect(session().ladder.rate, 0.65);
    expect(session().note, '速度アップ 60% → 65%');
    expect(player.state.rate, 0.65);
    final saved =
        PracticeItemState.fromMap(AppBoxes.practice.get(itemId) as Map);
    expect(saved.chunks['1']!.ladder.rate, 0.65);
    expect(saved.chunks['1']!.totalReps, 3);
  });

  test('段階は自分で選ぶ。速度はそのままで、連続回数は数え直し。保存される', () {
    controller().start(itemId);
    rep();
    controller().setStage(PracticeStage.audioOnly);
    expect(session().hidesVideo, isTrue);
    expect(session().mutes, isFalse);
    expect(session().ladder.cleanStreak, 0);
    expect(session().progress.totalReps, 1);

    controller().setStage(PracticeStage.solo);
    expect(session().mutes, isTrue);
    expect(session().ladder.rate, 0.6);
    final saved =
        PracticeItemState.fromMap(AppBoxes.practice.get(itemId) as Map);
    expect(saved.chunks['1']!.ladder.stage, PracticeStage.solo);
  });

  test('見本が残っている段階では、目標の速度で成功を重ねても習得にせず、区間も移らない', () async {
    await AppBoxes.practice
        .put(itemId, PracticeItemState(startRate: 1, targetRate: 1).toMap());
    controller().start(itemId);
    for (var i = 0; i < 4; i++) {
      rep();
    }
    expect(session().regionId, '1');
    expect(session().ladder.mastered, isFalse);
    expect(session().note, '目標の速度で弾けています');
  });

  test('周の途中で叩くとその周はミス。次の周には持ち越さない', () {
    controller().start(itemId);
    rep();
    rep(miss: true);
    expect(session().ladder.cleanStreak, 0);
    expect(session().missFlagged, isFalse);
    expect(session().lastRepMiss, isTrue);
    expect(session().progress.totalMisses, 1);
  });

  test('叩いたあと取り消すと、その周は成功', () {
    controller().start(itemId);
    controller().markMiss();
    expect(session().missFlagged, isTrue);
    controller().undoMiss();
    rep();
    expect(session().ladder.cleanStreak, 1);
  });

  test('周の間に叩くと直前の周がミスになり、取り消すと成功に戻る', () {
    controller().start(itemId);
    rep();
    rep();
    loop.setInGap(true);
    controller().markMiss();
    expect(session().ladder.cleanStreak, 0);
    expect(session().lastRepMiss, isTrue);
    expect(session().progress.totalReps, 2);
    controller().undoMiss();
    expect(session().ladder.cleanStreak, 2);
    expect(session().progress.totalMisses, 0);
  });

  group('習得', () {
    setUp(() => AppBoxes.practice
        .put(itemId, PracticeItemState(startRate: 1, targetRate: 1).toMap()));

    /// 開始速度 = 目標速度なら、見本なしの段階で 3 周
    void master() {
      controller().setStage(PracticeStage.solo);
      for (var i = 0; i < 3; i++) {
        rep();
      }
    }

    test('習得したら一覧の順で次の区間へ移る', () {
      controller().start(itemId);
      master();
      expect(session().regionId, '2');
      expect(session().ladder.stage, PracticeStage.withModel);
      expect(session().note, '「Part 1」習得！ 次は「Part 2」');
      expect(loop.state.pointA, const Duration(seconds: 10));
      expect(c.read(activeRegionIndexProvider), 1);
    });

    test('習得の周を、周の間にミスへ付け直すと前の区間に戻る', () {
      controller().start(itemId);
      master();
      loop.setInGap(true);
      controller().markMiss();
      expect(session().regionId, '1');
      expect(session().ladder.mastered, isFalse);
      expect(loop.state.pointA, Duration.zero);
      expect(c.read(activeRegionIndexProvider), 0);
    });

    test('全部習得したらその区間に留まる。次に始めるときも落ちない', () {
      controller().start(itemId);
      master();
      master();
      expect(session().regionId, '2');
      expect(session().ladder.mastered, isTrue);
      expect(session().note, contains('全部の区間を習得'));
      rep();
      expect(session().note, '習得済み');
      controller().stop();
      expect(controller().start(itemId), isTrue);
    });

    test('習得済みの区間は飛ばして始める。やり直すと最初から', () {
      controller().start(itemId);
      master();
      controller().stop();
      c.read(activeRegionIndexProvider.notifier).state = 0;
      controller().start(itemId);
      expect(session().regionId, '2');
      controller().resetAll();
      expect(AppBoxes.practice.get(itemId)['chunks'], isEmpty);
    });
  });

  test('終えると速度とループの間を戻す', () {
    player.setRate(0.8);
    loop.setGap(0.5);
    controller().start(itemId);
    expect(player.state.rate, 0.6);
    controller().stop();
    expect(c.read(practiceProvider), isNull);
    expect(player.state.rate, 0.8);
    expect(loop.state.gapSeconds, 0.5);
    expect(loop.onRepEnd, isNull);
  });

  test('ループを切る・連続再生にすると練習を終える', () {
    controller().start(itemId);
    loop.toggleEnabled();
    expect(c.read(practiceProvider), isNull);
    expect(player.state.rate, 1.0);

    loop.toggleEnabled();
    controller().start(itemId);
    loop.setChainRegions(true);
    expect(c.read(practiceProvider), isNull);
  });

  test('区間を選び直すとその区間を練習する。再生できない区間なら終える', () async {
    await putItem([
      region('1', 0, 10000),
      region('2', 10000, 20000),
      LoopRegion(id: '3', name: 'x'),
    ]);
    controller().start(itemId);
    rep();
    c.read(activeRegionIndexProvider.notifier).state = 1;
    controller().retarget();
    expect(session().regionId, '2');
    expect(session().ladder.cleanStreak, 0);

    c.read(activeRegionIndexProvider.notifier).state = 2;
    controller().retarget();
    expect(c.read(practiceProvider), isNull);
  });

  group('カウントインとクリック', () {
    /// 見本なしの段階を選んで 1 周する
    void toSolo() {
      controller().setStage(PracticeStage.solo);
      rep();
    }

    Future<void> putItemWithBpm(double bpm) => AppBoxes.loopItems.put(
        itemId,
        LoopItem(
            id: itemId,
            title: 't',
            uri: 'u',
            sourceType: SourceTypes.local,
            bpm: bpm,
            regions: [region('1', 0, 10000)]));

    test('見本ありの段階では鳴らさない', () {
      controller().start(itemId);
      rep();
      expect(click.calls, isEmpty);
    });

    test('見本なしに入る周の終わりから、速度に合わせた拍で予約する。周の間はカウントインが収まる長さ', () async {
      await putItemWithBpm(120);
      controller().start(itemId);
      toSolo();
      // BPM 120 を 60% で鳴らすと 1 拍 833ms。4 拍のカウントイン + 0.5 秒
      expect(click.calls.single.beatMs, closeTo(833.3, 0.1));
      expect(click.calls.single.countInBeats, 4);
      expect(click.calls.single.repMs, closeTo(10000 / 0.6, 0.1));
      expect(click.calls.single.clicks, isTrue);
      expect(loop.state.gapSeconds, closeTo(4 * 0.8333 + 0.5, 0.01));

      controller().stop();
      expect(loop.state.gapSeconds, 0);
    });

    test('テンポが分からない曲は拍なしで予約する（合図音だけ）。周の間は延ばさない', () {
      controller().start(itemId);
      toSolo();
      expect(click.calls.single.beatMs, isNull);
      expect(loop.state.gapSeconds, PracticeController.minGapSeconds);
    });

    test('見本なしの段階をやめたら、予約を取り消す', () {
      controller().start(itemId);
      toSolo();
      expect(click.calls, hasLength(1));
      final cancels = click.cancels;
      controller().setStage(PracticeStage.audioOnly);
      expect(click.cancels, cancels + 1);
      rep();
      expect(click.calls, hasLength(1));
    });

    test('設定は保存され、次の周から効く。終えると取り消す', () {
      controller().start(itemId);
      controller().setCountIn(2);
      controller().setClick(false);
      expect(session().countInBeats, 2);
      expect(session().clickOn, isFalse);
      final saved =
          PracticeItemState.fromMap(AppBoxes.practice.get(itemId) as Map);
      expect(saved.countInBeats, 2);
      expect(saved.clickOn, isFalse);

      toSolo();
      expect(click.calls.single.countInBeats, 2);
      expect(click.calls.single.clicks, isFalse);

      final cancels = click.cancels;
      controller().stop();
      expect(click.cancels, cancels + 1);
    });

    test('知らない拍数は既定の 4 拍にする', () {
      expect(PracticeItemState.fromMap({'countInBeats': 7}).countInBeats, 4);
      expect(PracticeItemState.fromMap({}).clickOn, isTrue);
    });
  });

  group('PracticeItemState', () {
    test('保存して読み直せる', () {
      final state = PracticeItemState(startRate: 0.5, targetRate: 0.9)
        ..chunks['a'] = const ChunkProgress(
          ladder: LadderState(
              stage: PracticeStage.solo,
              rate: 0.75,
              cleanStreak: 2,
              missStreak: 1),
          totalReps: 30,
          totalMisses: 4,
        );
      final back = PracticeItemState.fromMap(state.toMap());
      expect(back.startRate, 0.5);
      expect(back.targetRate, 0.9);
      expect(back.chunks['a']!.ladder, state.chunks['a']!.ladder);
      expect(back.chunks['a']!.totalReps, 30);
      expect(back.chunks['a']!.totalMisses, 4);
    });

    test('読めない進み具合は捨てて最初から', () {
      final back = PracticeItemState.fromMap({
        'chunks': {
          'a': {'stage': 9, 'rate': 0.5},
          'b': 'x',
        },
      });
      expect(back.chunks, isEmpty);
      expect(back.progressOf('a').ladder, LadderState.initial(back.params));
    });

    test('もう無い区間の進み具合を捨てる', () {
      final state = PracticeItemState()
        ..chunks['a'] = ChunkProgress(ladder: LadderState.soloAt(0.6))
        ..chunks['b'] = ChunkProgress(ladder: LadderState.soloAt(0.6));
      state.prune(['b', 'c']);
      expect(state.chunks.keys, ['b']);
    });
  });
}
