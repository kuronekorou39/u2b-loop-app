import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/loop/region_sequence.dart';
import '../core/practice/practice_ladder.dart';
import '../core/storage/app_boxes.dart';
import '../core/utils/rate_label.dart';
import '../models/loop_region.dart';
import '../models/loop_state.dart';
import '../models/practice_state.dart';
import '../services/practice_click.dart';
import 'loop_provider.dart';
import 'player_provider.dart';

/// 練習モードの今の状態。null なら練習モードではない
final practiceProvider =
    StateNotifierProvider<PracticeController, PracticeSession?>((ref) {
  final controller = PracticeController(ref);
  // ループを切る・連続再生にする・区間を「全体」にする → 練習は続けられないので終える
  ref.listen(loopProvider, (_, next) => controller._onLoopChanged(next));
  // 周の途中で止めたら、クリックも止める（周の間はループが止めているだけなので鳴らし続ける）
  ref.listen(playingProvider, (_, next) {
    if (next.valueOrNull == false) controller._onPaused();
  }, onError: (_, _) {});
  return controller;
});

/// 練習中の画面に出すもの
class PracticeSession {
  final String itemId;
  final String regionId;
  final String regionName;
  final ChunkProgress progress;
  final LadderParams params;

  /// いまの周にミスの印が付いている
  final bool missFlagged;

  /// 直前の周がミスだった（周の間に出す・取り消す）
  final bool lastRepMiss;

  /// 直前の周で起きたこと（「速度アップ 60% → 65%」など）
  final String? note;

  /// 見本なしの段階のカウントインの拍数（0 = なし）と、周の間のクリック
  final int countInBeats;
  final bool clickOn;

  /// カウントインの 1 拍の長さ（ミリ秒、いまの速度で）。カウントインを鳴らさない
  /// （見本なしの段階でない・テンポが分からない・拍数 0）なら null
  final double? countInBeatMs;

  const PracticeSession({
    required this.itemId,
    required this.regionId,
    required this.regionName,
    required this.progress,
    required this.params,
    this.missFlagged = false,
    this.lastRepMiss = false,
    this.note,
    this.countInBeats = PracticeItemState.defaultCountInBeats,
    this.clickOn = true,
    this.countInBeatMs,
  });

  LadderState get ladder => progress.ladder;

  /// 映像を隠す段階か
  bool get hidesVideo => ladder.stage != PracticeStage.withModel;

  /// 見本の音を消す段階か
  bool get mutes => ladder.stage == PracticeStage.solo;

  /// 次へ進むまでの成功の残り回数
  int get cleanLeft => params.cleanToAdvance - ladder.cleanStreak;
}

/// 判定を付け直すために覚えておく、直前の周の前の状態
typedef _JudgedRep = ({String regionId, ChunkProgress before, bool miss});

/// 練習モードの進行役。1 周の終わり（[LoopNotifier.onRepEnd]）ごとに、ミスの有無で
/// 速度を上げ下げする。段階と区間は利用者が選ぶ（勝手に変えない）。
///
/// 区間の切り替えは連続再生（LoopNotifier._advanceChain）と同じく、画面を通さずに
/// [activeRegionIndexProvider] とループの A・B を直接書く
class PracticeController extends StateNotifier<PracticeSession?> {
  PracticeController(this._ref) : super(null);

  final Ref _ref;

  /// 周と周の間の長さ（秒）の下限。ミスに気づいて叩く・取り消す時間
  static const minGapSeconds = 2.0;

  /// カウントインの前に空ける長さ（秒）。結果の表示を見る・構え直す時間
  static const _countInLeadSeconds = 0.5;

  PracticeItemState _item = PracticeItemState();
  _JudgedRep? _lastRep;

  /// いまの周の間が終わる（次の周が始まる）時刻。周の間でなければ null
  DateTime? _gapEndsAt;

  PracticeClick get _click => _ref.read(practiceClickProvider);
  bool _stopping = false;

  /// 自分でループを書き換えている最中（途中の状態を見て練習を終えないように）
  bool _entering = false;

  void _onLoopChanged(LoopState loop) {
    if (_entering) return;
    if (!loop.enabled || loop.chainRegions) stop(restoreLoop: false);
  }

  void _onPaused() {
    if (state == null || _ref.read(loopProvider).isInGap) return;
    _click.cancel();
  }

  /// 始める前の速度とループの間（終えたら戻す）
  ({double rate, double gap, bool chain})? _saved;

  LoopNotifier get _loop => _ref.read(loopProvider.notifier);

  List<LoopRegion> _regions(String itemId) =>
      AppBoxes.loopItems.get(itemId)?.effectiveRegions ?? const [];

  /// 練習を始める。A・B のそろった区間が無ければ false
  bool start(String itemId) {
    if (state != null) return true;
    final regions = _regions(itemId);
    final playable = RegionSequence.playableIndexes(regions);
    if (playable.isEmpty) return false;

    final raw = AppBoxes.practice.get(itemId);
    _item = raw is Map ? PracticeItemState.fromMap(raw) : PracticeItemState();
    _item.prune(regions.map((r) => r.id));

    // 選んでいる区間から。選んでいない・再生できない区間なら、一覧の最初の再生できる区間
    final active = _ref.read(activeRegionIndexProvider);
    final index = playable.contains(active) ? active : playable.first;

    final loop = _ref.read(loopProvider);
    _saved = (
      rate: _ref.read(playerProvider).state.rate,
      gap: loop.gapSeconds,
      chain: loop.chainRegions,
    );
    _lastRep = null;
    _entering = true;
    try {
      _loop.setChainRegions(false);
      if (loop.gapSeconds < minGapSeconds) _loop.setGap(minGapSeconds);
    } finally {
      _entering = false;
    }
    _loop.onRepEnd = _onRepEnd;
    _enter(itemId, regions, index, seek: true);
    return true;
  }

  /// 練習を終える。速度とループの間を始める前に戻す。
  /// [restoreLoop] が false のとき（ループを切った・連続再生にした）はループには触らない
  void stop({bool restoreLoop = true}) {
    if (state == null || _stopping) return;
    _stopping = true;
    try {
      _loop.onRepEnd = null;
      final saved = _saved;
      _saved = null;
      _lastRep = null;
      _gapEndsAt = null;
      _click.cancel();
      if (saved != null) {
        _ref.read(playerProvider).setRate(saved.rate);
        if (restoreLoop) {
          _loop.setGap(saved.gap);
          _loop.setChainRegions(saved.chain);
        }
      }
      state = null;
    } finally {
      _stopping = false;
    }
  }

  /// 画面で区間を選び直した: その区間を練習の対象にする（再生できない区間なら終える）
  void retarget() {
    final s = state;
    if (s == null) return;
    final regions = _regions(s.itemId);
    final index = _ref.read(activeRegionIndexProvider);
    if (index < 0 ||
        index >= regions.length ||
        !RegionSequence.isPlayable(regions[index])) {
      stop();
      return;
    }
    _lastRep = null;
    _gapEndsAt = null;
    _click.cancel();
    _enter(s.itemId, regions, index, seek: false);
  }

  /// ミスの印を付ける。周と周の間なら、直前の周をミスに付け直す
  void markMiss() => _setMiss(true);

  /// ミスの印を取り消す
  void undoMiss() => _setMiss(false);

  void _setMiss(bool miss) {
    final s = state;
    if (s == null) return;
    if (!_ref.read(loopProvider).isInGap) {
      if (s.missFlagged != miss) state = _copy(s, missFlagged: miss);
      return;
    }
    final last = _lastRep;
    if (last == null || last.miss == miss) return;
    _judge(s.itemId, last.regionId, last.before, miss: miss);
    // 判定が変わると段階・速度・区間が変わりうるので、予約し直す
    if (state != null) _scheduleClick();
  }

  /// いまの区間をやり直す（最初の段階・開始速度から）
  void resetCurrent() {
    final s = state;
    if (s == null) return;
    _item.chunks.remove(s.regionId);
    _save(s.itemId);
    _reenter(s);
  }

  /// この曲の全部の区間をやり直す
  void resetAll() {
    final s = state;
    if (s == null) return;
    _item.chunks.clear();
    _save(s.itemId);
    _reenter(s);
  }

  void _reenter(PracticeSession s) {
    final regions = _regions(s.itemId);
    final index = regions.indexWhere((r) => r.id == s.regionId);
    if (index < 0) {
      stop();
      return;
    }
    _lastRep = null;
    _gapEndsAt = null;
    _click.cancel();
    _enter(s.itemId, regions, index, seek: false);
  }

  /// いまの区間の段階を選び直す（速度はそのまま、連続回数は数え直し）
  void setStage(PracticeStage stage) {
    final s = state;
    if (s == null || s.ladder.stage == stage) return;
    _item.chunks[s.regionId] = ChunkProgress(
      ladder: s.ladder.withStage(stage),
      totalReps: s.progress.totalReps,
      totalMisses: s.progress.totalMisses,
    );
    _save(s.itemId);
    _reenter(s);
  }

  /// カウントインの拍数を変える（0 = なし）
  void setCountIn(int beats) {
    final s = state;
    if (s == null || !PracticeItemState.countInChoices.contains(beats)) return;
    _item.countInBeats = beats;
    _save(s.itemId);
    _refreshSettings(s);
  }

  /// 見本なしの間のクリックを入れる・切る
  void setClick(bool on) {
    final s = state;
    if (s == null) return;
    _item.clickOn = on;
    _save(s.itemId);
    _refreshSettings(s);
  }

  /// 設定を変えた: 画面に出し、周の間の長さを合わせ直す（鳴らし方は次の周から変わる）
  void _refreshSettings(PracticeSession s) {
    state = _copy(s, missFlagged: s.missFlagged);
    _applyGap(s.itemId, s.ladder);
  }

  void _onRepEnd() {
    final s = state;
    if (s == null) return;
    _judge(s.itemId, s.regionId, s.progress, miss: s.missFlagged);
    if (state == null) return;
    // このあとループが周の間を待ってから A へ戻る（LoopNotifier._jumpTo）
    final gap = _ref.read(loopProvider).gapSeconds;
    _gapEndsAt =
        DateTime.now().add(Duration(milliseconds: (gap * 1000).round()));
    _scheduleClick();
  }

  /// A 地点（省けばいまのループの A）で効くテンポ（BPM）。分からなければ null
  double? _bpm(String itemId, {int? aMs}) {
    final item = AppBoxes.loopItems.get(itemId);
    final a = aMs?.toDouble() ??
        _ref.read(loopProvider).pointA?.inMilliseconds.toDouble();
    final bpm = item?.bpmAt(a);
    return bpm != null && bpm > 0 ? bpm : null;
  }

  /// 画面に出すカウントインの 1 拍の長さ（[PracticeSession.countInBeatMs]）
  double? _countInBeatMs(String itemId, int? aMs, LadderState ladder) {
    if (ladder.stage != PracticeStage.solo || _item.countInBeats == 0) {
      return null;
    }
    final bpm = _bpm(itemId, aMs: aMs);
    return bpm == null ? null : 60000 / (bpm * ladder.rate);
  }

  /// 周の間の長さを段階に合わせる: 見本なしの段階はカウントインが収まる長さに延ばす
  void _applyGap(String itemId, LadderState ladder) {
    final saved = _saved;
    if (saved == null) return;
    var gap = saved.gap < minGapSeconds ? minGapSeconds : saved.gap;
    final bpm = _bpm(itemId);
    if (ladder.stage == PracticeStage.solo && bpm != null) {
      final countIn = _item.countInBeats * 60 / (bpm * ladder.rate);
      if (countIn + _countInLeadSeconds > gap) gap = countIn + _countInLeadSeconds;
    }
    if (_ref.read(loopProvider).gapSeconds == gap) return;
    _entering = true;
    try {
      _loop.setGap(gap);
    } finally {
      _entering = false;
    }
  }

  /// 次の周のカウントインとクリックを予約する（見本なしの段階だけ。ほかは取り消す）
  void _scheduleClick() {
    final s = state;
    final startsAt = _gapEndsAt;
    final loop = _ref.read(loopProvider);
    final a = loop.pointA, b = loop.pointB;
    if (s == null || !s.mutes || startsAt == null || a == null || b == null) {
      _click.cancel();
      return;
    }
    final bpm = _bpm(s.itemId);
    final rate = s.ladder.rate;
    _click.schedule(
      repStartsAt: startsAt,
      beatMs: bpm == null ? null : 60000 / (bpm * rate),
      countInBeats: _item.countInBeats,
      repMs: (b - a).inMilliseconds / rate,
      clicks: _item.clickOn,
      volume: _ref.read(userVolumeProvider),
    );
  }

  /// 区間 [regionId] の 1 周を [before] の状態から判定して、段階・速度・次の対象を決める
  void _judge(
    String itemId,
    String regionId,
    ChunkProgress before, {
    required bool miss,
  }) {
    final regions = _regions(itemId);
    final index = regions.indexWhere((r) => r.id == regionId);
    if (index < 0 || !RegionSequence.isPlayable(regions[index])) {
      stop();
      return;
    }
    final step = PracticeLadder.apply(before.ladder, miss: miss, p: _item.params);
    final after = ChunkProgress(
      ladder: step.state,
      totalReps: before.totalReps + 1,
      totalMisses: before.totalMisses + (miss ? 1 : 0),
    );
    _item.chunks[regionId] = after;
    _save(itemId);
    _lastRep = (regionId: regionId, before: before, miss: miss);

    final note = _note(step.event, before.ladder, step.state, miss: miss);
    _enter(itemId, regions, index, seek: false, note: note, lastRepMiss: miss);
  }

  /// 区間 [index] を練習の対象にして、A・B と速度を合わせる
  void _enter(
    String itemId,
    List<LoopRegion> regions,
    int index, {
    required bool seek,
    String? note,
    bool lastRepMiss = false,
  }) {
    final region = regions[index];
    final progress = _item.progressOf(region.id);
    final a = Duration(milliseconds: region.pointAMs!);
    final b = Duration(milliseconds: region.pointBMs!);

    state = PracticeSession(
      itemId: itemId,
      regionId: region.id,
      regionName: region.name,
      progress: progress,
      params: _item.params,
      lastRepMiss: lastRepMiss,
      note: note,
      countInBeats: _item.countInBeats,
      clickOn: _item.clickOn,
      countInBeatMs: _countInBeatMs(itemId, region.pointAMs, progress.ladder),
    );
    if (_ref.read(activeRegionIndexProvider) != index) {
      _ref.read(activeRegionIndexProvider.notifier).state = index;
    }
    _entering = true;
    try {
      final loop = _ref.read(loopProvider);
      if (loop.pointA != a) _loop.setPointA(a);
      if (loop.pointB != b) _loop.setPointB(b);
      if (!loop.enabled) _loop.toggleEnabled();
    } finally {
      _entering = false;
    }
    _applyGap(itemId, progress.ladder);

    final player = _ref.read(playerProvider);
    if (!sameRate(player.state.rate, progress.ladder.rate)) {
      player.setRate(progress.ladder.rate);
    }
    if (seek) player.seek(a);
  }

  PracticeSession _copy(PracticeSession s, {required bool missFlagged}) =>
      PracticeSession(
        itemId: s.itemId,
        regionId: s.regionId,
        regionName: s.regionName,
        progress: s.progress,
        params: s.params,
        missFlagged: missFlagged,
        lastRepMiss: s.lastRepMiss,
        note: s.note,
        countInBeats: _item.countInBeats,
        clickOn: _item.clickOn,
        countInBeatMs: _countInBeatMs(s.itemId, null, s.ladder),
      );

  void _save(String itemId) => AppBoxes.practice.put(itemId, _item.toMap());

  static String _percent(double rate) => '${(rate * 100).round()}%';

  String _note(
    LadderEvent event,
    LadderState before,
    LadderState after, {
    required bool miss,
  }) {
    final left = _item.params.cleanToAdvance - after.cleanStreak;
    return switch (event) {
      LadderEvent.none => miss ? L10n.current.miss : L10n.current.practiceLeft(left),
      LadderEvent.rateUp =>
        L10n.current.practiceRateUp(_percent(before.rate), _percent(after.rate)),
      LadderEvent.rateDown =>
        L10n.current.practiceRateDown(_percent(before.rate), _percent(after.rate)),
      LadderEvent.atTarget => L10n.current.practiceAtTarget,
    };
  }

  /// 段階の名前（画面のバッジと共通）
  static String stageLabel(PracticeStage stage) => switch (stage) {
        PracticeStage.withModel => L10n.current.stageWithModel,
        PracticeStage.audioOnly => L10n.current.stageAudioOnly,
        PracticeStage.solo => L10n.current.stageSolo,
      };
}
