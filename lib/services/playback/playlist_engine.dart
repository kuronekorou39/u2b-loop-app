import 'dart:math';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../core/audio/beat_grid.dart';
import '../../core/audio/band_swap.dart';
import '../../core/audio/crossfade_curve.dart';
import '../../core/audio/energy_profile.dart';
import '../../core/audio/entry_planner.dart';
import '../../core/audio/exit_planner.dart';
import '../../core/audio/loudness.dart';
import '../../core/audio/pair_planner.dart';
import '../../core/audio/sfx_library.dart';
import '../../core/audio/sfx_plan.dart';
import '../../core/audio/track_compatibility.dart';
import '../../core/audio/track_shape.dart';
import '../../core/audio/transition_effect.dart';
import '../../core/audio/transition_planner.dart';
import '../../core/audio/verse_ending.dart';
import '../../models/loop_item.dart';
import '../../models/playlist_mode.dart';
import '../../models/playlist_track.dart';
import '../waveform_cache.dart';
import '../audio_filters.dart';
import '../deck_tricks.dart';
import '../tail_renderer.dart';
import 'media_cache.dart';
import 'media_opener.dart';
import '../transition_sfx.dart';
import '../../providers/loop_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_player_provider.dart';
import '../../providers/data_provider.dart';

part 'crossfade_session.dart';

final playlistEngineProvider =
    Provider<PlaylistEngine>((ref) => PlaylistEngine(ref));

/// クロスフェードの進捗（0〜1）と、鳴り始めている次曲
typedef CrossfadeProgress = ({double progress, LoopItem next});

/// 交差していないときは null。
/// 画面の遷移演出（動画が引いて次曲サムネが出る）がこれを見て描く
final crossfadeProgressProvider =
    StateProvider<CrossfadeProgress?>((ref) => null);

/// 交差中に測った、2 曲の拍の頭のずれ（実時間 ms、平滑後）。正なら入る曲が遅れている。
/// 拍合わせをしていない・測れていないときは null。重ね表示に数字で出す
final beatPhaseErrorProvider = StateProvider<double?>((ref) => null);

/// ジョグホイールで手で合わせている入る曲の位置ずらし（入る曲の媒体ミリ秒、+ で曲を先へ）。
/// どの組かも持つ（組が変わったら 0 に戻す）。重ね表示の入る曲の拍の線をその場で動かし、
/// [PlaylistEngine.jog] で音にも効かせる。保存すると拍の格子に焼き込んで 0 に戻す
typedef JogOffset = ({String key, double ms});
final jogOffsetProvider = StateProvider<JogOffset?>((ref) => null);

/// ピッチフェーダーで手で直している次曲のテンポ（自動のテンポ合わせの速度に掛ける ±%）。
/// どの組かも持つ（組が変わったら 0 に戻す）。交差中は鳴っている入る曲の速度がその場で変わる。
/// 保存すると曲の BPM に焼き込んで 0 に戻す
typedef TempoTrim = ({String key, double percent});
final tempoTrimProvider = StateProvider<TempoTrim?>((ref) => null);

/// 次トラックへ進めるかの判定結果。
enum AdvanceReadiness {
  /// 同一アイテムの別区間 → シークだけで移れる（ロード不要）
  sameItem,

  /// 別アイテムだがプリロード済み → スワップで即座に移れる
  preloaded,

  /// 未準備 → ロードが必要（呼び出し側がローディング表示 or ループ継続を選ぶ）
  notReady,

  /// 次トラックが無い（プレイリスト終端かつリピートなし）
  none,
}

/// プレイリスト遷移の「機構」を1箇所に集約したもの。
///
/// 以前は PlayerScreen 用とミニプレイヤー用に遷移処理が2重実装されており、
/// 「旧プレイヤーを止め忘れて二重再生」「前曲の再生速度が残る」
/// 「オフライン保存済み動画がミニプレイヤーで再生できず次曲に進めない」など、
/// 片方にだけ修正が入る形の不具合が繰り返し発生していた。
///
/// 画面の有無で変わらない部分（URL解決・プリロード・スロット入替・遷移可否判定）を
/// ここに置き、画面固有の演出（ローディング表示・波形・字幕・フェード）だけを
/// 呼び出し側に残す。
class PlaylistEngine {
  PlaylistEngine(this._ref) {
    // 先読みした次曲は、開いたときの設定の位置で待っている。長さを変えたら置き直す
    // （DJ をオフにしても、つなぎ用の入り口のまま次の曲の頭が飛んでいた）
    _ref.listen(crossfadeProvider, (_, _) {
      final armed = _armedTrack;
      if (armed != null) unawaited(realignPreload(armed));
    });
  }

  final Ref _ref;

  /// 現在のアクティブプレイヤー（再生中の側）。
  Player get activePlayer => _ref.read(playerProvider);

  /// 現在のプリロード用プレイヤー（非アクティブ側）。
  Player get preloadPlayer => _ref.read(preloadPlayerProvider);

  // --- プリロード / ロードの共通機構 ---

  /// 高音質の音声（HqAudio）を待つ上限。プリロードは次の曲までに間に合えばよい
  static const hqAudioWait = Duration(seconds: 30);

  /// duration が取れるまで待つ上限
  static const metadataWait = Duration(seconds: 3);

  /// [player] に [track] を読み込んで再生準備を整える。開く手順そのものは [MediaOpener]
  /// （再生画面の PlayerLoader と共通）。ここは 2 枚のプレイヤーを使い回す分だけ:
  /// 進行中の交差・パーク・テンポの戻しを止め、開始位置は [effectiveStart]
  /// （区間の A 点・曲頭の無音・ドロップ・入り口）。
  ///
  /// [isStale] が true を返した時点で処理を打ち切る（曲を素早く切り替えた際のレース対策）。
  /// 戻り値は YouTube のマニフェスト（波形の先行生成に再利用するため）。
  /// キャッシュ再生・ローカルファイル・打ち切ったときは null。
  ///
  /// YouTube は自動キャッシュ（[MediaCache]）に映像が残っていれば通信なしで開く。
  /// 無ければ、[downloadFirst]（プリロード。時間に余裕がある）なら落としてから開き、
  /// そうでなければストリーミングで開いて、少し後に裏で落とす
  Future<StreamManifest?> prepare(
    Player player,
    PlaylistTrack track, {
    bool Function()? isStale,
    bool waitForMetadata = true,
    bool downloadFirst = false,
  }) async {
    // どちらのプレイヤーを読み直す場合も、進行中のクロスフェードは成立しなくなる
    disarmCrossfade();
    // パークしていた前曲のプレイヤーを別の曲で開き直すなら、もう戻れない
    if (identical(player, _parkedPlayer)) _clearParked();
    // 読み直す側がテンポを戻している途中なら、その速度を上書きされないよう止める
    if (identical(player, _tempoRampPlayer)) _cancelTempoRamp();

    final opened = await MediaOpener(
      _ref.read,
      isCancelled: () => isStale?.call() ?? false,
      logTag: 'エンジン',
    ).open(
      player,
      track.item,
      startAt: () => effectiveStart(track),
      metadataWait: metadataWait,
      hqAudioWait: hqAudioWait,
      downloadFirst: downloadFirst,
      waitForMetadata: waitForMetadata,
    );
    return opened?.manifest;
  }

  /// トラックの再生開始位置。区間があればA点。
  /// 無ければ、クロスフェード有効時は曲頭の無音を飛ばす（無音同士を重ねない）。
  /// さらに「ドロップに合わせる」がオンでミックスイン点が分かっていれば、
  /// 交差が終わる瞬間（切替点）にドロップが来るよう、その fade 秒前から始める
  Duration effectiveStart(PlaylistTrack track) {
    final startMs = track.startMs;
    if (startMs != null) return Duration(milliseconds: startMs);
    final fade = crossfadeDuration;
    if (fade == Duration.zero) return Duration.zero;
    // 1 番をエコー・残響で終えるときは、次の曲を切替点で頭から聴かせる
    if (_verseTailRecipe() != null) return _verseTailEntry(track);
    // 曲の形で決めたつなぎがあれば、その鳴り始め
    final pair = _pairPlan(track);
    if (pair != null) return _msDuration(pair.mix.inStartMs);
    final leading = Duration(milliseconds: track.item.introSkipMs);
    // 前曲の出口に合わせた入り口（静かなイントロを飛ばして、鳴っている段落の頭を切替点に）
    final entry = _smartEntryMs(track);
    if (entry != null) {
      final aligned = Duration(microseconds: (entry * 1000).round()) - fade;
      if (aligned > leading) return aligned;
    }
    final mixIn = track.item.mixInMs;
    if (mixIn != null && _ref.read(mixPointAlignProvider)) {
      final aligned = Duration(milliseconds: mixIn) - fade;
      if (aligned > leading) return aligned;
    }
    return leading;
  }

  /// 次曲 [next] の入り口（媒体ミリ秒）を、前曲（鳴っている曲）の出口の盛り上がりから選ぶ。
  /// 曲頭のままでよい・材料が無い（音量の流れが未計測・切断点が決まらない）なら null。
  /// 出口 = 切断点の手前 1 段落の平均 dB。入り口は次曲の前半の段落（フレーズ）の頭から
  double? _smartEntryMs(PlaylistTrack next) {
    if (!_ref.read(smartEntryProvider)) return null;
    final outItem = _ref.read(playlistPlayerProvider).currentTrack?.item;
    final outCurve = outItem?.energyDb;
    final inCurve = next.item.energyDb;
    if (outItem == null ||
        outCurve == null ||
        inCurve == null ||
        outItem.id == next.item.id) {
      return null;
    }
    final cut = _cutPoint()?.cut;
    if (cut == null) return null;
    const step = EnergyProfile.curveStepMs;
    final cutMs = cut.inMicroseconds / 1000;
    final outGrid = outItem.beatGridAt(cutMs);
    final exitDb = EntryPlanner.exitDb(outCurve, cutMs,
        stepMs: step, grid: outGrid != null && outGrid.reliable ? outGrid : null);
    // 入り口の候補は曲の前半。テンポが変わる曲は曲頭の区切りの格子で段落を数える
    final headMs = next.item.introSkipMs.toDouble();
    final inGrid = next.item.beatGridAt(headMs);
    final sections = EntryPlanner.sections(
      inCurve,
      stepMs: step,
      grid: inGrid != null && inGrid.reliable ? inGrid : null,
      dropMs: next.item.barAnchorAt(headMs),
      leadingSilenceMs: next.item.introSkipMs,
    );
    return EntryPlanner.entryMs(exitDb: exitDb, sections: sections);
  }

  /// 交差で入る曲の実際の開始位置: [effectiveStart] に拍合わせのずらし（±半拍）と、
  /// ジョグで手で動かした分（[jogMsFor]）を足したもの。
  /// [outStart] は出る曲の交差開始位置（省略時は予定の切断点から求める）、
  /// [inRate] は交差中の入る曲の速度。拍合わせができないときは effectiveStart のまま。
  /// 交差の開始・先読みの取り直し・重ね表示の組がすべてここを通るので、
  /// ジョグはここに入れておけば交差が始まるときに上書きされない
  Duration plannedInStart(PlaylistTrack next,
      {Duration? outStart, required double inRate}) {
    final raw = _plannedInStartRaw(next, outStart: outStart, inRate: inRate);
    final jog = jogMsFor(next);
    if (jog == 0) return raw;
    final shifted = raw + Duration(microseconds: (jog * 1000).round());
    return shifted < Duration.zero ? Duration.zero : shifted;
  }

  /// この次曲に効いているジョグの量（入る曲の媒体ミリ秒）。組が違えば 0
  double jogMsFor(PlaylistTrack next) {
    final j = _ref.read(jogOffsetProvider);
    if (j == null) return 0;
    return j.key == _pairKey(next) ? j.ms : 0;
  }

  /// この次曲に効いているテンポの微調整（±%）。組が違えば 0
  double tempoTrimFor(PlaylistTrack next) {
    final t = _ref.read(tempoTrimProvider);
    if (t == null) return 0;
    return t.key == _pairKey(next) ? t.percent : 0;
  }

  /// テンポの微調整を速度に掛ける比
  double _trimFactor(PlaylistTrack next) => 1 + tempoTrimFor(next) / 100;

  /// 今の曲から [next] へつなぐ組のキー（[MixPair.key] と同じ形）
  String _pairKey(PlaylistTrack next) => '${_armedFrom?.id}>${next.item.id}';

  Duration _plannedInStartRaw(PlaylistTrack next,
      {Duration? outStart, required double inRate}) {
    final base = effectiveStart(next);
    final plan = _beatPlan(next, inRate);
    if (plan == null) return base;
    final start = outStart ?? _plannedStart();
    if (start == null) return base;
    final aligned = BeatMatcher.alignedStartMs(
      out: plan.outBars,
      in_: plan.inBars,
      outPosMs: start.inMicroseconds / 1000,
      outRate: plan.outRate,
      inStartMs: base.inMicroseconds / 1000,
      inRate: plan.inRate,
    );
    final result = Duration(microseconds: (aligned * 1000).round());
    return result < Duration.zero ? base : result;
  }

  /// 予定の交差開始位置（切断点 − フェード秒）。切断点が決まらなければ null
  Duration? _plannedStart() {
    final cutPoint = _cutPoint();
    return cutPoint == null ? null : cutPoint.cut - crossfadeDuration;
  }

  // --- 重なる位置（テンポが途中で変わる曲は、この位置の区切りの格子・テンポでつなぐ） ---

  /// 前の曲（鳴っている曲）の重なる位置: 予定の切断点（曲の時刻 ms）。決まらなければ null
  double? _outAtMs() {
    final cut = _cutPoint()?.cut;
    return cut == null ? null : cut.inMicroseconds / 1000;
  }

  /// 前の曲の重なる位置の拍の格子
  BeatGrid? _outGrid() =>
      _ref.read(playlistPlayerProvider).currentTrack?.item.beatGridAt(_outAtMs());

  /// 次曲 [next] の重なる位置（曲の時刻 ms）: A 点 → 出口に合わせた入り口 → ドロップ → 曲頭。
  /// [effectiveStart] の土台と同じ順（フェードの長さは引かない。つなぎ方の拍数が
  /// この位置のテンポで決まるので、ここで crossfadeDuration を呼ぶと回り続ける）
  double inAtMs(PlaylistTrack next) {
    final startMs = next.startMs;
    if (startMs != null) return startMs.toDouble();
    if (_verseTailRecipe() != null) {
      return _verseTailEntry(next).inMicroseconds / 1000;
    }
    final pair = _pairPlan(next);
    if (pair != null) return pair.mix.inAtMs;
    final entry = _smartEntryMs(next);
    if (entry != null) return entry;
    final mixIn = next.item.mixInMs;
    if (mixIn != null && _ref.read(mixPointAlignProvider)) return mixIn.toDouble();
    return next.item.introSkipMs.toDouble();
  }

  /// 次曲 [next] の重なる位置の拍の格子（デッキの板・拍合わせ・ジョグが使う）
  BeatGrid? inGridFor(PlaylistTrack next) => next.item.beatGridAt(inAtMs(next));

  /// プリロード側の次曲の交差中の速度（テンポ合わせ + 手の微調整）
  double _preloadInRate(PlaylistTrack next) {
    final base = preloadPlayer.state.rate;
    return (_tempoMatchedRate(next, base) ?? base) * _trimFactor(next);
  }

  /// この差より小さければシークし直さない
  static const _seekSlack = Duration(milliseconds: 15);

  /// 交差を途中から始めるとき、この差より小さければ「開始位置から」とみなす
  /// （監視の間隔と位置の報告の粗さぶん）
  static const _resumeSlack = Duration(milliseconds: 300);

  /// プリロード済みの次曲の開始位置を今の設定・ミックス点・拍合わせで取り直す。
  /// 波形が後から届いてミックス点が決まったとき、プリロード完了時（armCrossfade）に呼ぶ
  /// （交差が始まっていれば何もしない）
  Future<void> realignPreload(PlaylistTrack track) async {
    final armed = _armedTrack;
    if (armed == null || armed.item.id != track.item.id || _crossfade != null) {
      return;
    }
    try {
      // オフならつながないので拍合わせも見ず、曲の頭（区間があれば A 点）で待つ
      final target = crossfadeDuration == Duration.zero
          ? effectiveStart(track)
          : plannedInStart(track, inRate: _preloadInRate(track));
      if ((preloadPlayer.state.position - target).abs() < _seekSlack) return;
      await preloadPlayer.seek(target);
    } catch (e) {
      debugPrint('[PlaylistEngine] 次曲の開始位置の取り直しに失敗: $e');
    }
  }

  // --- スロット入替 ---

  /// アクティブスロットを入れ替え、プリロード済みプレイヤーの再生を開始する。
  ///
  /// 旧プレイヤーは**必ず** stop する。省くと、次のプリロードが旧プレイヤーを
  /// 再openするまで（次曲が無ければ永久に）二重再生になる。
  /// completed購読の張り替えは activeSlotProvider の変化に追従して
  /// LoopNotifier が自動で行うため、ここでは呼ばない。
  ///
  /// 戻り値は新しくアクティブになったプレイヤー。
  Player swapSlots() {
    final oldPlayer = _ref.read(playerProvider);
    final oldSlot = _ref.read(activeSlotProvider);
    // 止めた状態で（重ね表示を押して）切り替えたら、新しい曲も止めたまま置く。
    // 交差中は入る曲がもう鳴っている。終端まで鳴り切った（completed）後の切り替えは鳴らす
    final wasPlaying = _crossfade != null ||
        oldPlayer.state.playing ||
        oldPlayer.state.completed;
    final newSlot = _ref.read(preloadSlotProvider);
    // 鳴っていた曲でも次の曲でもないスロット（前の曲をパーク中ならそこにいる）
    final spareSlot = ActiveSlot.values
        .firstWhere((s) => s != oldSlot && s != newSlot);
    _ref.read(activeSlotProvider.notifier).state = newSlot;

    // プロバイダ経由だと同一フレーム内で更新が反映されない場合があるため直接参照する
    final newPlayer = _ref.read(slotPlayerProvider(newSlot));

    // 交差中ならここで完了させる。監視は止める（次のプリロードで再び arm される）
    final session = _crossfade;
    _crossfade = null;
    final armed = _armedTrack;
    _armedTrack = null;
    _crossfadeMonitor?.cancel();
    _crossfadeMonitor = null;
    _ref.read(crossfadeProgressProvider.notifier).state = null;
    _ref.read(beatPhaseErrorProvider.notifier).state = null;
    final tapPair = _tapSwapPair;
    _tapSwapPair = null;

    // 切替点の瞬間の効果音（インパクト）はここで鳴らす
    session?.onCut();
    // ガチのタイプを覚えておく（次のつなぎで同じタイプを続けない）。
    // 交差の途中で覚えると、まだ予約中のこの組のレシピが変わってしまうので切り替わってから
    if (session != null) _lastStyle = session.recipe.style;
    // 重ね表示の組（交差していた / 重ね表示で切替点より後を押した）。
    // 前曲は止めずにパークして、次に切り替わるまで開き直さずに行き来できるようにする。
    // パークした曲は 3 台目にいるので、次の曲の先読みは空いているスロットで続けられる
    final pair = armed == null
        ? null
        : session != null
            ? _pairAtSwap(
                outSlot: oldSlot,
                outDuration: oldPlayer.state.duration,
                next: armed,
                inDuration: newPlayer.state.duration,
                inStart: session.inStart,
                start: session.start,
                cut: session.cut,
                recipe: session.recipe,
                inRatio: session.inRatio,
                sfx: session.sfxPlan,
              )
            : tapPair;
    // その前にパークしていた曲（2 つ前の曲）はここで手放す。そのスロットが次の先読み先になる
    releaseParked();
    final park = pair != null &&
        canPark(oldPlayer.state.duration, newPlayer.state.duration);
    if (session != null) {
      session.finishIn();
      if (park) {
        // 曲線が 0 に着く前にスワップが来た場合も、短く落としてからポーズするのでぶつぎりにならない
        _parkPlayer(oldPlayer, pair);
        // 戻ったときに低音・中音・高音が切れたまま・こもったまま鳴らないよう、止めてから初期値へ
        unawaited(_fadeOutAndPark(oldPlayer, session.outVolume, session.volume)
            .then((_) => session.clearOut(keepFilters: true)));
      } else {
        oldPlayer.stop();
        oldPlayer.setVolume(session.volume);
        session.clearOut(keepFilters: false);
      }
    } else {
      // 交差なしの切り替え: 新しい曲の大きさに合わせた音量にしてから鳴らす
      newPlayer.setVolume(
          _carryVolume(oldPlayer.state.volume, _armedFrom, armed?.item));
      if (park) {
        _parkPlayer(oldPlayer, pair);
        final volume = oldPlayer.state.volume;
        unawaited(_fadeOutAndPark(oldPlayer, volume, volume));
      } else {
        oldPlayer.stop();
      }
    }
    if (wasPlaying) {
      newPlayer.play();
    } else {
      newPlayer.pause();
    }
    // 次の曲の読み込み先: 前の曲を残すなら空いているスロット、残さないなら鳴っていた側
    _setPreloadSlot(park ? spareSlot : oldSlot);
    // テンポを寄せていた（拍合わせのナッジ込み）なら、前曲が消えた後にゆっくり本来の速度へ戻す
    if (session != null && session.appliedInRate != session.inBaseRate) {
      _startTempoRamp(
          session.inPlayer, session.appliedInRate, session.inBaseRate);
    }
    return newPlayer;
  }

  // --- 重ね表示の組と前曲のパーク ---
  //
  // 重ね表示は「1 曲目と 2 曲目をつないだ 1 本の時間軸」（[MixPair]、出る曲の時計）。
  // 切り替わる前は予定の交差から組を作り、交差して切り替わった後も前曲のプレイヤーは
  // 止めずにポーズで保持する（パーク）。重ね表示で前曲側をタップしたら、それを
  // 鳴らし直すだけで戻れる（開き直さない）。
  // パークは次に切り替わるまで続く。プレイヤーは 3 台あるので、パークしている間も
  // 空いているスロットで次の曲を先読みできる（2 曲目の間も前後の交差が両方出る）

  Player? _parkedPlayer;
  MixPair? _parkedPair;

  /// 重ね表示で切替点より後を押して起こす切り替え（交差の外から）。
  /// 次の [swapSlots] がこれを使って前曲をパークする
  MixPair? _tapSwapPair;

  /// 前曲のプレイヤーをパーク中か（この間はプリロード側を使わない）
  bool get hasParked => _parkedPlayer != null;

  /// パーク中の前曲の id（戻る先が本当にその曲か確かめる）
  String? get parkedItemId => _parkedPair?.outItem?.id;

  /// 重ね表示の組。前曲をパーク中ならその組、そうでなければ予定の交差から作る。
  /// 次曲が予約されていない・クロスフェードがオフなら null
  MixPair? mixPair() => parkedPair ?? plannedPair();

  /// パーク中の前曲との組（切り替わった後）。パークしていなければ null
  MixPair? get parkedPair => _parkedPair;

  /// 予定の交差から作る次曲との組（切り替わる前）。
  /// 次曲が予約されていない・クロスフェードがオフなら null
  MixPair? plannedPair() {
    final plan = plannedCrossfade();
    if (plan == null) return null;
    final session = _crossfade;
    final inStart = session?.inStart ??
        plannedInStart(plan.next,
            outStart: plan.start, inRate: _preloadInRate(plan.next));
    final outRate = activePlayer.state.rate;
    final inRatio = session?.inRatio ??
        (outRate > 0 ? _preloadInRate(plan.next) / outRate : 1.0);
    return _pairAtSwap(
      outSlot: _ref.read(activeSlotProvider),
      outDuration: activePlayer.state.duration,
      next: plan.next,
      inDuration: preloadPlayer.state.duration,
      inStart: inStart,
      start: plan.start,
      cut: plan.cut,
      recipe: plan.recipe,
      inRatio: inRatio,
      sfx: session?.sfxPlan ?? _sfxPlanFor(plan.recipe.effect, plan.start, plan.cut),
    );
  }

  MixPair _pairAtSwap({
    required ActiveSlot outSlot,
    required Duration outDuration,
    required PlaylistTrack next,
    required Duration inDuration,
    required Duration inStart,
    required Duration start,
    required Duration cut,
    required TransitionRecipe recipe,
    required double inRatio,
    SfxPlan? sfx,
  }) =>
      MixPair(
        outSlot: outSlot,
        outItem: _armedFrom,
        outDuration: outDuration,
        next: next,
        inDuration: inDuration,
        inStart: inStart,
        // 切替点まで止めておく曲は、時間軸でも切替点から鳴り始める（重なりが無い）
        start: recipe.holdsIn ? cut : start,
        cut: cut,
        recipe: recipe,
        inRatio: inRatio,
        sfx: sfx,
      );

  /// 次の曲を読み込むスロットを決める。C は初めて使う前に映像の出力も作っておく
  /// （止まっている間に作らないと、表に出たときに頭に戻る）
  void _setPreloadSlot(ActiveSlot slot) {
    if (slot == ActiveSlot.c) _ref.read(controllerCProvider);
    _ref.read(preloadSlotProvider.notifier).state = slot;
  }

  /// 次曲の先読みを始めなければならない、終点までの残り時間（再生画面の先読み判定）。
  /// [endPoint] は曲の終点（1 番だけモードなら B 点）、[fade] はクロスフェードの長さ
  static Duration preloadLead({
    required LoopItem item,
    required Duration endPoint,
    required bool firstVerse,
    required Duration fade,
  }) {
    // 1 番だけモードでは早めに（30 秒前）
    var sec = firstVerse
        ? 30
        : endPoint.inSeconds > 120
            ? 30
            : 10;
    // クロスフェードは曲末の無音を除いた位置の fade 秒前から始まる。
    // それまでに先読みが済むよう、その分だけ早める
    if (fade > Duration.zero && !firstVerse) {
      final trailingSec = ((item.outroSkipMs ?? 0) / 1000).ceil();
      sec = max(sec, fade.inSeconds + trailingSec + 10);
    }
    return Duration(seconds: sec);
  }

  /// 前の曲を残す（3 台目を使う）曲の長さの上限。長い動画を 3 本開いたままにすると
  /// 重いので、どちらかがこれより長ければ前の曲は残さず 2 台で回す
  /// （戻るときは開き直す）。自動キャッシュで「長い曲」とする長さと同じ
  static const maxParkDuration = MediaCache.maxDuration;

  /// [outDuration] の曲を残したまま [inDuration] の曲を鳴らしてよいか（長さが不明なら残さない）
  static bool canPark(Duration outDuration, Duration inDuration) =>
      outDuration > Duration.zero &&
      inDuration > Duration.zero &&
      outDuration <= maxParkDuration &&
      inDuration <= maxParkDuration;

  void _parkPlayer(Player player, MixPair pair) {
    _parkedPlayer = player;
    _parkedPair = pair;
  }

  /// パークの記録だけ消す（プレイヤーは呼び出し側が使う）
  void _clearParked() {
    _parkedPlayer = null;
    _parkedPair = null;
  }

  /// パークをやめて前曲のプレイヤーを止める（次に切り替わった・別の曲へ移ったとき）
  void releaseParked() {
    _tapSwapPair = null;
    final player = _parkedPlayer;
    _clearParked();
    if (player == null) return;
    // すでにアクティブ側に戻っていたら止めない
    if (identical(player, activePlayer)) return;
    try {
      player.stop();
    } catch (e) {
      debugPrint('[PlaylistEngine] パークした前曲の停止に失敗: $e');
    }
  }

  /// 重ね表示で前曲側に戻るとき、パークした前曲のプレイヤーを [oldPos] から鳴らし直す。
  /// 今アクティブな次曲のプレイヤーはポーズしてプリロード側に戻す（そのまま次曲として使える）。
  /// その次の曲を読み込んでいたスロットは空ける。
  /// 戻り値は戻れたか（パークが切れていれば false → 呼び出し側は開き直す）
  bool stepBackToParked(Duration oldPos) {
    final parked = _parkedPlayer;
    if (parked == null || identical(parked, activePlayer)) return false;
    final nextPlayer = activePlayer;
    final nextSlot = _ref.read(activeSlotProvider);
    final parkedSlot = ActiveSlot.values
        .firstWhere((s) => identical(_ref.read(slotPlayerProvider(s)), parked));
    final staleSlot = _ref.read(preloadSlotProvider);
    // 止めた状態で戻ったら前曲も止めたまま
    final wasPlaying = nextPlayer.state.playing;
    _clearParked();
    _cancelTempoRamp();
    // その次の曲への交差の予約は成り立たない（呼び出し側が次曲で予約し直す）
    disarmCrossfade();
    unawaited(nextPlayer.pause());
    _ref.read(activeSlotProvider.notifier).state = parkedSlot;
    _setPreloadSlot(nextSlot);
    if (staleSlot != parkedSlot && staleSlot != nextSlot) {
      try {
        _ref.read(slotPlayerProvider(staleSlot)).stop();
      } catch (e) {
        debugPrint('[PlaylistEngine] その次の曲の停止に失敗: $e');
      }
    }
    // シークが済んでから鳴らす。パークした位置は切替点（曲の終端の 500ms 手前のことが多い）
    // なので、位置が動く前に鳴らすと LoopNotifier が曲終了とみなして、すぐ次曲へ戻してしまう
    unawaited(parked.seek(oldPos).then((_) {
      if (wasPlaying && identical(parked, activePlayer)) return parked.play();
      return null;
    }));
    return true;
  }

  /// 重ね表示の時間軸上の [t]（出る曲の時計）へ移る。押した位置に応じて鳴らし方を合わせる:
  /// - 出る曲が鳴っているとき: 切替点より前なら出る曲を動かす（交差の中なら入る曲も
  ///   描いた位置に合わせ、交差の手前なら監視が交差を取り消す）。切替点より後なら
  ///   入る曲をその位置に置いて、その場で切り替える（遷移は曲終了と同じ経路）
  /// - 入る曲が鳴っているとき: 切替点より後は入る曲を動かす。切替点より前へ戻るのは
  ///   プレイリストの状態も戻す必要があるので、画面側が [stepBackToParked] で行う
  void seekInPair(MixPair pair, Duration t) {
    final swapped = _ref.read(activeSlotProvider) != pair.outSlot;
    if (swapped) {
      if (t < pair.cut) return;
      unawaited(activePlayer.seek(_clampTo(pair.toInClock(t), pair.inDuration)));
      return;
    }
    if (t < pair.cut) {
      unawaited(activePlayer.seek(_clampTo(t, pair.outDuration)));
      final session = _crossfade;
      if (session != null && t >= session.start) session.resync(t);
      return;
    }
    // 切替点より後: 入る曲をその位置に置いて、その場で切り替える
    unawaited(
        preloadPlayer.seek(_clampTo(pair.toInClock(t), pair.inDuration)));
    final session = _crossfade;
    if (session != null) {
      if (session.advanced) return;
      session.advanced = true;
    } else {
      _tapSwapPair = pair;
    }
    _ref.read(loopProvider.notifier).onTrackEnd?.call();
  }

  static Duration _clampTo(Duration d, Duration max) {
    if (d < Duration.zero) return Duration.zero;
    if (max > Duration.zero && d > max) return max;
    return d;
  }

  /// 前曲を [from] から 150ms で 0 に落としてポーズする（止めない）。
  /// 戻ったときに鳴るよう、音量は [restore] に戻しておく
  Future<void> _fadeOutAndPark(Player player, double from, double restore) async {
    const steps = 3;
    try {
      for (var i = 1; i <= steps; i++) {
        await Future.delayed(const Duration(milliseconds: 50));
        if (identical(player, activePlayer)) return; // もう戻っていた
        await player.setVolume(from * (1 - i / steps));
      }
      if (identical(player, activePlayer)) return;
      await player.pause();
      await player.setVolume(restore);
    } catch (e) {
      debugPrint('[PlaylistEngine] 前曲のパークに失敗: $e');
    }
  }

  // --- クロスフェード ---
  //
  // プリロード済みの次曲を切断点（B点 or 終端）の数秒前から鳴らし始め、
  // 等パワー曲線で音量を交差させる。切断点に達すると従来どおり swapSlots() が
  // 呼ばれ、そこで交差を完了する（新プレイヤーは既に再生中なので play し直すだけ）。
  // 監視タイマーはプリロード完了〜スワップの間だけ動く。

  Timer? _crossfadeMonitor;
  PlaylistTrack? _armedTrack;

  /// 予約中の次曲（プリロード側に載っていて、交差の予約が生きている曲）。無ければ null。
  /// 再生画面とミニプレイヤーの進行役が入れ替わるとき、先読みを捨てずに引き継ぐために見る
  PlaylistTrack? get armedTrack => _armedTrack;

  /// 予約したときに鳴っていた曲（スワップ時に音量正規化の補正をかけ直すため）
  LoopItem? _armedFrom;

  /// 音量正規化: [fromVolume] で鳴っている [from] から [to] に移るときの音量。オフならそのまま
  double _carryVolume(double fromVolume, LoopItem? from, LoopItem? to) {
    if (!_ref.read(volumeNormProvider)) return fromVolume;
    return Loudness.carry(fromVolume, from?.loudnessDb, to?.loudnessDb);
  }

  /// プレイリスト再生のひと続きの番号。ミニプレイヤー中の進行役（startMiniTransport）は
  /// 作られたときの値を覚え、変わっていたら何もしない。
  /// 以前は別の曲を開いても進行役が止まらず、途中だった先読みが終わると
  /// プレイリストの次の曲を読み込んでクロスフェードを予約し、単体再生の曲末で鳴り出していた
  int get session => _session;
  int _session = 0;

  /// 今のプレイリスト再生を打ち切る（進行役の先読み・遷移を無効にする）。
  /// [keepCrossfade] は同じプレイリストの再生画面に戻るとき（予約はそのまま使える）
  void endSession({bool keepCrossfade = false}) {
    _session++;
    if (!keepCrossfade) {
      disarmCrossfade();
      releaseParked();
    }
  }

  /// リピートなしで最後の曲の終点（B 点）に達した。次の曲は無いので鳴らすのをやめ、
  /// 区間の頭（A 点か曲の頭）に戻しておく。B 点に置いたままだと、再生を押しても
  /// B 点の判定が済んだ扱いで区間の外を鳴らし続け、後からリピートを入れても次へ進めない。
  /// 前曲のパークはそのまま残す（重ね表示から戻れる）
  Future<void> pauseAtPlaylistEnd() async {
    final ls = _ref.read(loopProvider);
    final track = _ref.read(playlistPlayerProvider).currentTrack;
    final restart = (ls.enabled ? ls.pointA : null) ??
        Duration(milliseconds: track?.startMs ?? 0);
    try {
      await activePlayer.pause();
      await activePlayer.seek(restart);
    } catch (e) {
      debugPrint('[PlaylistEngine] プレイリストの終わりで止められない: $e');
    }
  }

  /// 単体再生・AB 設定など、プレイリストでない再生を始めるとき。
  /// ミニプレイヤーで続いていたプレイリストの後始末（進行役・クロスフェード予約・
  /// ループのコールバック・プレイリストの状態）をまとめて行う
  void endPlaylist() {
    endSession();
    _ref.read(loopProvider.notifier)
      ..onBPointReached = null
      ..onTrackEnd = null;
    _ref.read(playlistPlayerProvider.notifier).clear();
  }
  _CrossfadeSession? _crossfade;

  /// 交差中か。画面側はこの間、旧プレイヤーの音量を触らないこと
  bool get isCrossfading => _crossfade != null;

  /// 予定または進行中のクロスフェード区間（旧曲の時計で start〜cut）と次曲、つなぎ方。
  /// 次曲がプリロード済みでクロスフェードが有効なときだけ返す（ミックスビュー用）
  ({Duration start, Duration cut, PlaylistTrack next, TransitionRecipe recipe})?
      plannedCrossfade() {
    final next = _armedTrack;
    final fade = crossfadeDuration;
    if (next == null || fade == Duration.zero) return null;
    final session = _crossfade;
    if (session != null) {
      return (start: session.start, cut: session.cut, next: next, recipe: session.recipe);
    }
    final cutPoint = _cutPoint();
    if (cutPoint == null) return null;
    return (
      start: cutPoint.cut - fade,
      cut: cutPoint.cut,
      next: next,
      recipe: recipeFor(next),
    );
  }

  /// 次曲 [next] へのつなぎ方。おまかせがオンなら 2 曲の解析結果から選ぶ（TransitionPlanner）、
  /// オフなら手動の設定をまとめたもの。クロスフェードの設定が 0（オフ）ならどちらも長さ 0
  TransitionRecipe recipeFor(PlaylistTrack next) {
    final manualBeats = _ref.read(crossfadeProvider);
    final current = _ref.read(playlistPlayerProvider).currentTrack?.item;
    if (manualBeats > 0) {
      final verseTail = _verseTailRecipe();
      if (verseTail != null) return verseTail;
      final pair = _pairPlan(next);
      if (pair != null) return _pairRecipe(pair.mix, pair.cut);
    }
    if (manualBeats > 0 && current != null && _ref.read(autoMixProvider)) {
      final pro = _ref.read(djProProvider);
      final planned = TransitionPlanner.plan(current, next.item,
          pro: pro,
          outTailMid: pro ? _tailMid(current) : null,
          inHeadMid: pro ? _headMid(next.item) : null,
          outAtMs: _outAtMs(),
          inAtMs: inAtMs(next),
          lastStyle: _lastStyle,
          seed: TransitionPlanner.seedFor(current.id, next.item.id));
      // 長さの設定が 32 拍より長ければ、長いつなぎをその分伸ばす
      return _fitToTracks(
          TransitionPlanner.stretch(planned, manualBeats), current, next.item);
    }
    return _fitToTracks(
        TransitionRecipe(
          beats: manualBeats,
          curve: _ref.read(crossfadeCurveProvider),
          bands: _ref.read(bandSwapProvider),
          effect: _ref.read(transitionEffectProvider),
          beatMatch: _ref.read(beatMatchProvider),
          tempoMatch: _ref.read(tempoMatchProvider),
        ),
        current,
        next.item);
  }

  // --- 1 番の終わり方（重ねる / エコー / 残響） ---

  /// 今の曲の 1 番の終わりに選ばれたつなぎ方。1 番だけモードで B 点で切る曲だけ
  VerseEnding _verseEnding() {
    final playlist = _ref.read(playlistPlayerProvider);
    final track = playlist.currentTrack;
    final loop = _ref.read(loopProvider);
    if (!playlist.firstVerseMode ||
        track == null ||
        track.hasRegion ||
        !loop.enabled ||
        loop.pointB == null) {
      return VerseEnding.overlap;
    }
    // 画面が持つ item は古いことがあるので保存済みの方を見る
    final saved = _ref.read(loopItemsProvider.notifier).byId(track.item.id);
    return (saved ?? track.item).verseEnding;
  }

  /// 1 番をエコー・残響で終えるレシピ。尾の音ができていなければ null（ふだんのつなぎ）
  TransitionRecipe? _verseTailRecipe() {
    final ending = _verseEnding();
    final effect = ending.effect;
    final b = _ref.read(loopProvider).pointB;
    if (effect == null || b == null) return null;
    final request = _tailRequest(effect, b);
    return TransitionPlanner.verseTail(ending,
        rendered: request != null && TailRenderer.ready(request.key) != null);
  }

  /// 1 番を尾で終えたあと、次の曲が鳴り始める位置: その曲の 1 番の始まりか、曲の頭
  Duration _verseTailEntry(PlaylistTrack next) {
    final saved = _ref.read(loopItemsProvider.notifier).byId(next.item.id) ?? next.item;
    return Duration(milliseconds: max(saved.introSkipMs, saved.firstVerseAMs ?? 0));
  }

  /// 重ねてよい長さは、短いほうの曲（曲でない部分を除く）のこの割合まで
  static const _maxOverlapRatio = 1 / 3;

  /// つなぎが曲に対して長すぎるとき、収まるまで半分にする（長いつなぎを短い曲に使うと、
  /// 曲の頭から重なったり、交差そのものが始まらなかったりする）。長さが分からない曲は見ない
  TransitionRecipe _fitToTracks(
      TransitionRecipe recipe, LoopItem? out, LoopItem next) {
    double? playable(LoopItem? item) {
      final d = item?.durationMs;
      if (item == null || d == null) return null;
      return (d - item.introSkipMs - (item.outroSkipMs ?? 0)).toDouble();
    }

    final lengths = [playable(out), playable(next)].whereType<double>();
    if (lengths.isEmpty || recipe.beats <= 0) return recipe;
    final fitted = TransitionPlanner.fitBeats(
        recipe.beats,
        60000 / _referenceBpm(),
        lengths.reduce(min) * _maxOverlapRatio);
    return fitted == recipe.beats ? recipe : recipe.copyWith(beats: fitted);
  }

  /// 直前のつなぎのガチのタイプ（切り替わったときに覚える）
  MixStyle? _lastStyle;

  /// ガチの歌のぶつかり判定で見る長さ（曲の終わり・始まりから）
  static const _vocalWindowMs = 30000.0;

  /// 前の曲の終わり（曲でない部分・無音を除いた最後の 30 秒）の中音の平均
  double? _tailMid(LoopItem item) {
    final bands = WaveformCache.cachedBands(item.id);
    final d = item.durationMs;
    if (bands == null || d == null) return null;
    final end = (d - (item.outroSkipMs ?? 0)).toDouble();
    return bands.meanMid(end - _vocalWindowMs, end);
  }

  /// 次の曲の始まり（曲でない部分・無音を除いた最初の 30 秒）の中音の平均
  double? _headMid(LoopItem item) {
    final bands = WaveformCache.cachedBands(item.id);
    if (bands == null) return null;
    final start = item.introSkipMs.toDouble();
    return bands.meanMid(start, start + _vocalWindowMs);
  }

  /// クロスフェードの長さ。設定は拍数（DJ は小節で数える）なので、出る曲の
  /// 実効テンポ（BPM × 速度）で秒にする。BPM が無い曲は 120 BPM とみなす（8 拍 = 4 秒）。
  /// おまかせのときの拍数は次曲が予約されてから決まる（それまでは手動の値）
  Duration get crossfadeDuration {
    final manual = _ref.read(crossfadeProvider);
    if (manual <= 0) return Duration.zero;
    // 曲の形で決めたつなぎは、重ね始めから消えるまで（前の曲の時刻）
    final pair = _pairPlan();
    if (pair != null) return pair.cut - _msDuration(pair.mix.startMs);
    final armed = _armedTrack;
    final beats = armed == null ? manual : recipeFor(armed).beats;
    if (beats <= 0) return Duration.zero;
    return Duration(milliseconds: (beats * 60000 / _referenceBpm()).round());
  }

  /// 拍を秒に直すときのテンポ。今鳴っている曲 → 予約済みの次曲 → 120
  double _referenceBpm() {
    final current = _ref.read(playlistPlayerProvider).currentTrack?.item;
    final armed = _armedTrack;
    final bpm = current != null
        ? current.bpmAt(_outAtMs())
        : armed?.item.bpmAt(inAtMs(armed));
    if (bpm == null || bpm <= 0) return 120;
    final rate = current == null ? 1.0 : activePlayer.state.rate;
    return bpm * (rate > 0 ? rate : 1);
  }

  /// 出る曲の 1 拍（媒体のミリ秒）。格子が無ければ [_referenceBpm] から
  double _outBeatMs() {
    final grid = _outGrid();
    return grid != null && grid.reliable ? grid.periodMs : 60000 / _referenceBpm();
  }

  /// 次曲のプリロードが完了したら呼ぶ。切断点の手前で自動的に交差を始める。
  /// 拍合わせの分だけ開始位置をずらすシークはここで済ませておく（交差開始時の遅れを減らす）
  void armCrossfade(PlaylistTrack next) {
    _armedTrack = next;
    _armedFrom = _ref.read(playlistPlayerProvider).currentTrack?.item;
    _crossfadeMonitor ??= Timer.periodic(
        const Duration(milliseconds: 100), (_) => _crossfadeTick());
    if (crossfadeDuration != Duration.zero) {
      unawaited(realignPreload(next));
      unawaited(_preloadSfx());
    }
  }

  // --- 効果音 ---

  /// 切り替えごとに回す（同じ長さのライザーが何種類かある）
  int _sfxVariant = 0;

  /// 今の演出で鳴らす効果音の予定（[start] 〜 [cut] の交差。出る曲の小節に合わせる）。
  /// 効果音を使わない演出なら null。曲の音から作る演出は、作り終えていればそれを使う
  /// （エコー・残響はまだなら尾なし、スピンバックは素材の音）
  SfxPlan? _sfxPlanFor(TransitionEffect effect, Duration start, Duration cut) {
    if (!effect.usesSfx) return null;
    final request = _tailRequest(effect, cut);
    final grid = _ref
        .read(playlistPlayerProvider)
        .currentTrack
        ?.item
        .beatGridAt(cut.inMicroseconds / 1000);
    return SfxPlan.plan(
      effect: effect,
      startMs: start.inMicroseconds / 1000,
      cutMs: cut.inMicroseconds / 1000,
      outRate: activePlayer.state.rate,
      barMediaMs: grid != null && grid.reliable
          ? grid.periodMs * BeatGrid.beatsPerBar
          : null,
      variant: _sfxVariant,
      rendered: request == null ? null : TailRenderer.ready(request.key),
    );
  }

  /// 曲の音から作る演出（エコー・残響・スピンバック）の注文。切替点 [cut] の手前の
  /// 今鳴っている曲から作る。それ以外の演出・曲が無いときは null
  TailRequest? _tailRequest(TransitionEffect effect, Duration cut) {
    if (!effect.rendersAudio) return null;
    final item = _ref.read(playlistPlayerProvider).currentTrack?.item;
    if (item == null) return null;
    return TailRequest(
      effect: effect,
      item: item,
      cutMs: cut.inMicroseconds / 1000,
      beatMediaMs: _outBeatMs(),
      outRate: activePlayer.state.rate,
    );
  }

  /// 交差が始まる前に、曲の音から作る演出の音を作っておく（切替点が動いたら作り直す）。
  /// できたら効果音のプレイヤーに開いておく
  void _prepareRendered(PlaylistTrack next, Duration cut) {
    // 1 番の尾はできるまでレシピに出ないので、選ばれた演出を直接見る
    final request = _tailRequest(_verseEnding().effect ?? recipeFor(next).effect, cut);
    if (request == null ||
        TailRenderer.ready(request.key) != null ||
        TailRenderer.pending(request.key)) {
      return;
    }
    unawaited(TailRenderer.ensure(request).then((clip) {
      if (clip != null && _crossfade == null) {
        unawaited(_preloadSfx());
        // 1 番の尾ができたら、次の曲の開始位置が頭に変わる
        unawaited(realignPreload(next));
      }
    }));
  }

  /// 出る曲の [fromMs] 〜 [to]（媒体）が実時間で何ミリ秒か
  int _realMs(double fromMs, Duration to) {
    final rate = activePlayer.state.rate;
    final ms = (to.inMicroseconds / 1000 - fromMs) / (rate > 0 ? rate : 1);
    return ms <= 0 ? 0 : ms.round();
  }

  /// 出る曲のいまの位置（媒体ミリ秒）。state.position は mpv からの報告なので 100ms ほど
  /// 遅れていることがある。効果音の予定（切替点までの残り時間）には mpv に直接聞いた値を使う
  Future<double> _precisePositionMs(Player player) async {
    final platform = player.platform;
    if (platform is NativePlayer) {
      try {
        final sec = double.tryParse(await platform.getProperty('time-pos'));
        if (sec != null && sec >= 0) return sec * 1000;
      } catch (_) {
        // 取れなければ報告された位置で
      }
    }
    return player.state.position.inMicroseconds / 1000;
  }

  /// 効果音を使う演出なら、プレイヤーを起こして音源を開いておく（交差の開始で待たないため）。
  /// 演出は交差を始めるときにもう一度読むので、ここで開いたものと違えばそのとき開き直す
  Future<void> _preloadSfx() async {
    final next = _armedTrack;
    if (next == null) return;
    final effect = _verseEnding().effect ?? recipeFor(next).effect;
    if (!effect.usesSfx) return;
    final planned = plannedCrossfade();
    // 曲の音から作る演出は、作り終えてから開く（作れなければ尾なし・素材の音）
    final request = planned == null ? null : _tailRequest(effect, planned.cut);
    if (request != null) {
      await TailRenderer.ensure(request);
      if (!identical(_armedTrack, next)) return;
    }
    final plan = planned == null
        ? _sfxPlanFor(effect, Duration.zero, crossfadeDuration)
        : _sfxPlanFor(effect, planned.start, planned.cut);
    if (plan == null) return;
    try {
      await _ref.read(transitionSfxProvider).load(plan.clips);
    } catch (e) {
      debugPrint('[PlaylistEngine] 効果音の先読みに失敗: $e');
    }
  }

  /// トリック（ブレーキ・ループロール）の終わりで、切替点を待たずに遷移を起こす。
  /// 出る曲の位置が切替点に届かない（遅くなる・戻る）ので、実時間で合図する
  void _forceCut(_CrossfadeSession session) {
    if (_crossfade != session || session.advanced) return;
    session.advanced = true;
    _ref.read(loopProvider.notifier).onTrackEnd?.call();
  }

  /// プリロードが無効になったら呼ぶ（キャンセル・取り直し・読み直し）。進行中なら取り消す
  void disarmCrossfade() {
    _armedTrack = null;
    _tapSwapPair = null;
    _crossfadeMonitor?.cancel();
    _crossfadeMonitor = null;
    _cancelCrossfade();
  }

  /// 曲末の無音をこれより多く飛ばすときだけ、曲末を待たずに自分で遷移を起こす
  /// （LoopNotifier は終端の 500ms 手前で onTrackEnd を呼ぶので、それ未満なら任せる）
  static const _minSilenceCut = Duration(milliseconds: 500);

  /// 切断点（スワップが実際に起きる位置）。ABループ有効ならB点。
  /// なければ「ドロップに合わせる」がオンならアウトロの落ち込み（ミックスアウト点）、
  /// 無ければ曲末の無音を除いた位置、不明なら曲の終端の [LoopNotifier.trackEndLead] 手前
  /// （LoopNotifier がそこで曲終了を発火するため。終端に合わせて曲線を引くと、
  ///   旧曲が 10〜40% の音量で止まって「ぶつぎり」に聞こえる）。
  /// [advancesAtCut] は、終端より手前で切るため遷移をこちらから起こす必要があるか
  ({Duration cut, bool advancesAtCut})? _cutPoint() {
    final ls = _ref.read(loopProvider);
    final b = ls.pointB;
    if (ls.enabled && b != null && (ls.pointA ?? Duration.zero) < b) {
      return (cut: b, advancesAtCut: false);
    }
    final d = activePlayer.state.duration;
    if (d <= Duration.zero) return null;
    final pair = _pairPlan();
    if (pair != null) return (cut: pair.cut, advancesAtCut: pair.advancesAtCut);
    final item = _ref.read(playlistPlayerProvider).currentTrack?.item;
    return _smartExit(item, _plainCutPoint(item, d));
  }

  // --- 曲の形で決めるつなぎ（PairPlanner。2026-12 の聞き比べで今までの決め方より良かった） ---

  static Duration _msDuration(double ms) => Duration(microseconds: (ms * 1000).round());

  /// 曲の形（[TrackShape]）の覚え。帯域の波形・長さ・飛ばす長さが変われば求め直す
  final _shapes = <String, ({Object key, TrackShape? shape})>{};

  /// [item]（長さ [durationMs]）の曲の形。帯域の波形がまだ無ければ null（裏で読み始める）
  TrackShape? _shapeOf(LoopItem item, int durationMs) {
    final bands = WaveformCache.cachedBands(item.id);
    if (bands == null) return null;
    final key = (bands, durationMs, item.introSkipMs, item.outroSkipMs ?? 0);
    final hit = _shapes[item.id];
    if (hit != null && hit.key == key) return hit.shape;
    final shape = TrackShape.of(bands,
        durationMs: durationMs,
        introSkipMs: item.introSkipMs,
        outroSkipMs: item.outroSkipMs ?? 0);
    _shapes[item.id] = (key: key, shape: shape);
    // 覚えておくのは最近の数曲だけ
    if (_shapes.length > 8) _shapes.remove(_shapes.keys.first);
    return shape;
  }

  static PairSide _sideOf(LoopItem item, TrackShape shape, int durationMs) => PairSide(
        shape: shape,
        gridAt: item.beatGridAt,
        barAnchorAt: item.barAnchorAt,
        beatStartMs: (item.musicHeadMs ?? 0).toDouble(),
        beatEndMs: (durationMs - (item.musicTailMs ?? 0)).toDouble(),
      );

  /// 次に鳴る曲: 予約済みならその曲、まだなら再生順の次
  PlaylistTrack? _upcomingTrack() {
    final armed = _armedTrack;
    if (armed != null) return armed;
    final state = _ref.read(playlistPlayerProvider);
    final i = state.peekNextTrackIndex();
    return i == null || i < 0 || i >= state.tracks.length ? null : state.tracks[i];
  }

  /// 直前に決めたつなぎ（同じ材料なら決め直さない。毎 100ms の監視から何度も呼ばれる）
  ({Object key, PairMix mix})? _pairMemo;

  /// 今の曲から [next]（省略時は次に鳴る曲）へ、曲の形で決めたつなぎと、前の曲を切る位置。
  /// おまかせと「出入り口を選ぶ」がオンで、AB ループ・区間・1 番だけの B 点で切らない組だけ。
  /// 材料（帯域の波形・長さ）が無い、同じ曲が続く、もう切る位置を過ぎたなら null
  /// （今までの決め方 [_smartExit] / [_smartEntryMs] / [TransitionPlanner] に任せる）。
  /// [crossfadeDuration] / [recipeFor] / [inAtMs] を呼ばないこと（それらがここを呼ぶ）
  ({PairMix mix, Duration cut, bool advancesAtCut})? _pairPlan([PlaylistTrack? next]) {
    if (_ref.read(crossfadeProvider) <= 0 ||
        !_ref.read(autoMixProvider) ||
        !_ref.read(smartEntryProvider)) {
      return null;
    }
    next ??= _upcomingTrack();
    if (next == null || next.startMs != null) return null;
    final ls = _ref.read(loopProvider);
    final b = ls.pointB;
    if (ls.enabled && b != null && (ls.pointA ?? Duration.zero) < b) return null;
    final current = _ref.read(playlistPlayerProvider).currentTrack;
    if (current == null || current.hasRegion) return null;
    final outItem = current.item, inItem = next.item;
    if (outItem.id == inItem.id) return null;
    final d = activePlayer.state.duration;
    final inD = inItem.durationMs;
    if (d <= Duration.zero || inD == null) return null;
    final outShape = _shapeOf(outItem, d.inMilliseconds);
    final inShape = _shapeOf(inItem, inD);
    if (outShape == null || inShape == null) return null;
    // 拍の格子（ジョグ・フェーダーで直す）も材料
    final key = (
      outShape,
      inShape,
      (outItem.beatBpm, outItem.beatOffsetMs, outItem.downbeatMs, outItem.sectionGridData),
      (inItem.beatBpm, inItem.beatOffsetMs, inItem.downbeatMs, inItem.sectionGridData),
    );
    var memo = _pairMemo;
    if (memo == null || memo.key != key) {
      memo = (
        key: key,
        mix: PairPlanner.plan(_sideOf(outItem, outShape, d.inMilliseconds),
            _sideOf(inItem, inShape, inD)),
      );
      _pairMemo = memo;
      debugPrint('[PairPlan] ${outItem.title} → ${inItem.title}: ${memo.mix.kind.label}'
          '（${memo.mix.reason}）重ね ${memo.mix.startMs.round()}〜${memo.mix.cutMs.round()}ms '
          '次は ${memo.mix.inStartMs.round()}ms から ×${memo.mix.inRate.toStringAsFixed(3)}');
    }
    final mix = memo.mix;
    // 曲の終端の少し手前で LoopNotifier が曲の終わりを知らせるので、それより後ろでは切れない
    final last = d - LoopNotifier.trackEndLead;
    final cut = _msDuration(mix.cutMs);
    if (cut >= last) return (mix: mix, cut: last, advancesAtCut: false);
    if (activePlayer.state.position >= cut) return null;
    return (mix: mix, cut: cut, advancesAtCut: true);
  }

  /// 曲の形で決めたつなぎのレシピ（演出・効果音なし。テンポと拍は合わせられる組だけ）
  TransitionRecipe _pairRecipe(PairMix mix, Duration cut) {
    final fadeMs = cut.inMicroseconds / 1000 - mix.startMs;
    return TransitionRecipe(
      beats: max(1, (fadeMs / _outBeatMs()).round()),
      curve: mix.outCurve,
      bands: mix.bassSwap ? BandSwap.bass : BandSwap.none,
      effect: TransitionEffect.none,
      beatMatch: mix.bassSwap,
      tempoMatch: mix.bassSwap,
      name: mix.kind.label,
      reason: mix.reason,
      auto: true,
    );
  }

  /// [_cutPoint] の AB ループ以外: アウトロ点 → 曲末の無音の手前 → 曲の終端の少し手前
  ({Duration cut, bool advancesAtCut}) _plainCutPoint(LoopItem? item, Duration d) {
    final mixOut = item?.mixOutMs;
    final curve = item?.energyDb;
    final quietOutro = mixOut != null &&
        (curve == null ||
            ExitPlanner.outroIsQuiet(
              curve,
              stepMs: EnergyProfile.curveStepMs,
              mixOutMs: mixOut.toDouble(),
              endMs: (d.inMilliseconds - (item?.bodyOutroSkipMs ?? 0)).toDouble(),
            ));
    if (mixOut != null && quietOutro && _ref.read(mixPointAlignProvider)) {
      final cut = Duration(milliseconds: mixOut);
      // すでに通り過ぎていたら曲末で切る
      if (cut < d - _minSilenceCut && activePlayer.state.position < cut) {
        // アウトロの落ち込みは検出の誤差で少し前後するので、後ろのフレーズの頭も候補にする
        return _snapToGrid(item, (cut: cut, advancesAtCut: true),
            latestMs: (d - _minSilenceCut).inMicroseconds / 1000);
      }
    }
    final trailing = Duration(milliseconds: item?.outroSkipMs ?? 0);
    if (trailing < _minSilenceCut || trailing >= d) {
      return _snapToGrid(
          item, (cut: d - LoopNotifier.trackEndLead, advancesAtCut: false));
    }
    return _snapToGrid(item, (cut: d - trailing, advancesAtCut: true));
  }

  /// 出口を選ぶ（[ExitPlanner]）: 最後の盛り上がりの後が静かで長いアウトロなら、
  /// 盛り上がりの終わり（フレーズの頭）で切る。「出入り口を選ぶ」（[smartEntryProvider]）が
  /// オンでクロスフェードするときだけ。もう通り過ぎていたら [raw] のまま。
  /// クロスフェードの長さは見ない（crossfadeDuration → recipeFor → 切断点 と回り続ける）
  ({Duration cut, bool advancesAtCut}) _smartExit(
      LoopItem? item, ({Duration cut, bool advancesAtCut}) raw) {
    final curve = item?.energyDb;
    if (item == null ||
        curve == null ||
        !_ref.read(smartEntryProvider) ||
        _ref.read(crossfadeProvider) <= 0) {
      return raw;
    }
    final rawMs = raw.cut.inMicroseconds / 1000;
    final grid = item.beatGridAt(rawMs);
    // 静かなアウトロかは本体の終わりまでで見る（最後の一節を「静かな残り」に数えない）
    final bodyEndMs =
        activePlayer.state.duration.inMilliseconds - (item.bodyOutroSkipMs ?? 0);
    final exit = ExitPlanner.exitMs(
      curve,
      stepMs: EnergyProfile.curveStepMs,
      cutMs: min(rawMs, bodyEndMs.toDouble()),
      grid: grid != null && grid.reliable ? grid : null,
      dropMs: item.barAnchorAt(rawMs),
      leadingSilenceMs: item.introSkipMs,
    );
    var cutMs = exit != null && exit < rawMs ? exit : rawMs;
    // フェードアウトが始まる前の小節頭で渡す（フェードの途中だと次の曲が急に大きく聞こえる）
    final fade = ExitPlanner.fadeStartMs(curve, stepMs: EnergyProfile.curveStepMs);
    if (fade != null && fade < cutMs) {
      final fadeGrid = item.beatGridAt(fade);
      cutMs = fadeGrid != null && fadeGrid.reliable
          ? snapCutMs(fadeGrid, fade, dropMs: item.barAnchorAt(fade))
          : fade;
    }
    if (cutMs >= rawMs) return raw;
    final cut = Duration(microseconds: (cutMs * 1000).round());
    if (activePlayer.state.position >= cut) return raw;
    return (cut: cut, advancesAtCut: true);
  }

  /// 鳴っている曲を切る予定の位置（先読みを始める時刻の基準）。決まらなければ null
  Duration? plannedCut() => _cutPoint()?.cut;

  /// 切断点をフレーズの頭か小節頭へ寄せる（[snapCutMs]）。DJ は段落の区切りで切り替える。
  /// 格子が無い・信用できない曲はそのまま。[latestMs] より後ろへは動かさない（null なら手前だけ）。
  /// 動かしたら遷移はこちらから起こす
  ({Duration cut, bool advancesAtCut}) _snapToGrid(
      LoopItem? item, ({Duration cut, bool advancesAtCut}) raw,
      {double? latestMs}) {
    final rawMs = raw.cut.inMicroseconds / 1000;
    final grid = item?.beatGridAt(rawMs);
    if (grid == null || !grid.reliable) return raw;
    final dropMs = item!.barAnchorAt(rawMs);
    var snappedMs =
        snapCutMs(grid, rawMs, dropMs: dropMs, allowLater: latestMs != null);
    if (latestMs != null && snappedMs > latestMs) {
      snappedMs = snapCutMs(grid, rawMs, dropMs: dropMs);
    }
    final snapped = Duration(microseconds: (snappedMs * 1000).round());
    if (snapped <= Duration.zero ||
        (snapped - raw.cut).abs() <= const Duration(milliseconds: 1) ||
        activePlayer.state.position >= snapped) {
      return raw;
    }
    return (cut: snapped, advancesAtCut: true);
  }

  /// フレーズの頭が切断点の前後この小節数以内にあればそこへ寄せる。
  /// それより遠いと曲の終わりを大きく削るので、小節頭までにする
  static const maxPhraseSnapBars = 2;

  /// 切断点 [rawMs] をフレーズ（8 小節）の頭か小節頭へ寄せる（純粋関数）。
  ///
  /// フレーズの位置はドロップ [dropMs]（段落の頭）から数える。ドロップの前後
  /// [maxPhraseSnapBars] 小節以内にフレーズの頭があればそこ（[allowLater] が false なら手前だけ）、
  /// 無ければ直前の小節頭。ドロップが無い曲はフレーズの位置が分からないので小節頭まで
  static double snapCutMs(BeatGrid grid, double rawMs,
      {double? dropMs, bool allowLater = false}) {
    final bars = grid.barGrid(dropMs);
    final floorBar = bars.floorBeatMs(rawMs);
    if (dropMs == null) return floorBar;
    final phrases = grid.phraseGrid(dropMs);
    final before = phrases.floorBeatMs(rawMs);
    final limit = bars.periodMs * maxPhraseSnapBars + 1;
    if (rawMs - before <= limit) return before;
    final after = before + phrases.periodMs;
    if (allowLater && after - rawMs <= limit) return after;
    return floorBar;
  }

  /// 交差中に出る曲の位置 [pos] が、交差の開始位置 [start] より手前へ巻き戻されたか。
  /// ループロール中（[rolling]）は始点へ戻すのが演出で、始点は [start] と同じことがある。
  /// 戻った位置は丸めやフレームの分だけ手前に出るので、[_rollSlack] までは巻き戻しとみなさない
  /// （みなすと交差を取り消してやり直し、入る曲が頭に戻って聞こえる）
  @visibleForTesting
  static bool isRewound(Duration pos,
          {required Duration start, required bool rolling}) =>
      pos < (rolling ? start - _rollSlack : start);

  static const _rollSlack = Duration(milliseconds: 500);

  void _crossfadeTick() {
    final next = _armedTrack;
    final fade = crossfadeDuration;
    if (next == null || fade == Duration.zero) return;
    final active = activePlayer;
    final pos = active.state.position;

    final session = _crossfade;
    if (session != null) {
      // 終端に達した（playing=false になる）。スワップは LoopNotifier 経由で来る
      if (active.state.completed) return;
      // 一時停止・巻き戻し（ABループでA点に戻った場合も）は取り消す。
      // 重ね表示で交差の中へ動かした直後は、位置の報告が落ち着くまで巻き戻しとみなさない
      // （シーク中の古い位置で取り消すと、入る曲が止まって頭に戻り、出る曲が一瞬大きく鳴る）
      if (!active.state.playing ||
          (!session.settling &&
              isRewound(pos, start: session.start, rolling: session.rolling))) {
        _cancelCrossfade();
        return;
      }
      final progress = session.step(pos);
      _ref.read(beatPhaseErrorProvider.notifier).state =
          session.nudgeBeats(pos);
      _ref.read(crossfadeProgressProvider.notifier).state =
          (progress: progress, next: next.item);
      // 曲末の無音を飛ばす場合、切断点で自分から遷移を起こす（B点到達と同じ経路）
      if (session.advancesAtCut && !session.advanced && pos >= session.cut) {
        session.advanced = true;
        _ref.read(loopProvider.notifier).onTrackEnd?.call();
      }
      return;
    }

    if (!active.state.playing) return;
    final ls = _ref.read(loopProvider);
    if (ls.isInGap) return;
    if (_ref.read(playlistPlayerProvider).repeatMode == RepeatMode.single) {
      return;
    }
    final cutPoint = _cutPoint();
    if (cutPoint == null) return;
    final cut = cutPoint.cut;
    final start = cut - fade;
    _prepareRendered(next, cut);
    // 区間が短いと頭から交差になるので、最低2秒は素で鳴らす
    final current = _ref.read(playlistPlayerProvider).currentTrack;
    final regionStart = ls.enabled
        ? (ls.pointA ?? Duration.zero)
        : current != null
            ? effectiveStart(current)
            : Duration.zero;
    if (start < regionStart + const Duration(seconds: 2)) return;
    if (pos < start || pos >= cut) return;
    _beginCrossfade(next, start, cut, advancesAtCut: cutPoint.advancesAtCut);
  }

  Future<void> _beginCrossfade(PlaylistTrack next, Duration start, Duration cut,
      {required bool advancesAtCut}) async {
    final inPlayer = preloadPlayer;
    final baseRate = inPlayer.state.rate;
    final recipe = recipeFor(next);
    final inMatchedRate = _tempoMatchedRate(next, baseRate) ?? baseRate;
    final inRate = inMatchedRate * _trimFactor(next);
    final beat = _beatPlan(next, inRate);
    final inStart = plannedInStart(next, outStart: start, inRate: inRate);
    // 切替点で前の曲を止める演出（トリック・尾）は、曲線はカットで帯域は入れ替えない
    final curve = recipe.effectiveCurve;
    final bands = recipe.effectiveBands;
    // 帯域を入れ替える位置: 曲線の決める進捗を、出る曲の次の拍の頭へ寄せる（区切りで一動作）
    final beatMs = _outBeatMs();
    final outGrid = _ref
        .read(playlistPlayerProvider)
        .currentTrack
        ?.item
        .beatGridAt(cut.inMicroseconds / 1000);
    final startMs = start.inMicroseconds / 1000;
    final cutMs = cut.inMicroseconds / 1000;
    // 進捗 [at] で入れ替えを始めて 2 拍で終える区間（出る曲の媒体ミリ秒）。1 以上は切替点
    (double, double) swapWindow(double at) {
      if (at >= 1) return (cutMs, cutMs);
      final atMs = startMs + (cutMs - startMs) * at;
      var from = atMs;
      if (outGrid != null && outGrid.reliable) {
        final floor = outGrid.floorBeatMs(atMs);
        final ceil = floor < atMs - 1 ? floor + outGrid.periodMs : floor;
        if (ceil < cutMs) from = ceil;
      }
      return (from, min(from + beatMs * _CrossfadeSession.bassSwapBeats, cutMs));
    }

    final low = swapWindow(curve.bassSwapAt);
    final mid = swapWindow(BandSwap.midAt(curve));
    final high = swapWindow(BandSwap.highAt(curve));
    // フィルターインは低音が入る所で開き切る（入れ替えないなら曲線の主役が替わる所）
    final openEndMs = bands != BandSwap.none
        ? low.$1
        : startMs + (cutMs - startMs) * curve.bassSwapAt;
    final outRate = activePlayer.state.rate;
    final beatRealMs = beatMs / (outRate > 0 ? outRate : 1);
    final effect = recipe.effect;
    final volume = activePlayer.state.volume;
    final outItem = _ref.read(playlistPlayerProvider).currentTrack?.item;
    final sfxPlan = _sfxPlanFor(effect, start, cut);
    final session = _CrossfadeSession(
      recipe: recipe,
      outPlayer: activePlayer,
      inPlayer: inPlayer,
      start: start,
      cut: cut,
      advancesAtCut: advancesAtCut,
      volume: volume,
      inVolume: _carryVolume(volume, outItem, next.item),
      inStart: inStart,
      inBaseRate: baseRate,
      inMatchedRate: inMatchedRate,
      inRate: inRate,
      curve: curve,
      bands: bands,
      effect: effect,
      holdsIn: recipe.holdsIn,
      beat: beat,
      swapStartMs: low.$1,
      swapEndMs: low.$2,
      midStartMs: mid.$1,
      midEndMs: mid.$2,
      highStartMs: high.$1,
      highEndMs: high.$2,
      openEndMs: openEndMs,
      outRate: outRate,
      beatRealMs: beatRealMs,
      beatMediaMs: beatMs,
      sfx: sfxPlan != null ? _ref.read(transitionSfxProvider) : null,
      sfxPlan: sfxPlan,
      sfxVolume: TransitionSfx.volumeFor(
          volume, _ref.read(sfxLevelProvider) + recipe.sfxDb),
      sfxOffsetMs: _ref.read(sfxOffsetMsProvider),
      jogMs: jogMsFor(next),
      onForceCut: _forceCut,
      // 曲の形で決めたつなぎは、その音量の動き（前の曲を終わりまで 100% で聴かせる・次の曲は最初から 100% など）
      levelsAt: _pairPlan(next)?.mix.levels,
    );
    _crossfade = session;
    try {
      if (beat != null) {
        debugPrint('[BeatMatch] 入る曲の開始 ${effectiveStart(next)} → $inStart '
            '(出 ${beat.outGrid} ×${beat.outRate} / 入 ${beat.inGrid} ×$inRate, '
            '合わせ続ける=${beat.lock})');
      }
      // 入る曲の位置。ふつうは armCrossfade で交差の開始位置に置いてあるので動かさない
      // （拍合わせのときだけ、ずれていれば置き直す）。
      // 交差の途中から始めるとき（重ね表示で交差の中へ戻った・飛んだ）は、その分だけ進めた位置に置く
      final offset = activePlayer.state.position - start;
      final midway = offset >= _resumeSlack;
      // 入る曲は速度が違う（テンポ合わせ）ので、進めた量もその比で
      final target =
          midway && !session.holdsIn ? inStart + offset * session.inRatio : inStart;
      final slack = beat != null ? _seekSlack : _resumeSlack;
      if ((inPlayer.state.position - target).abs() >= slack) {
        await inPlayer.seek(target);
      }
      if (session.inRate != baseRate) await inPlayer.setRate(session.inRate);
      await inPlayer.setVolume(0);
      // 入る曲は低音（3 帯域なら中音も）を切った状態で重ね始める
      // （鳴らす前に値を変えるので音切れしない）
      if (session.bands != BandSwap.none) {
        await AudioFilters.setBassDb(inPlayer, AudioFilters.bassCutDb);
      }
      if (session.bands == BandSwap.three) {
        await AudioFilters.setMidDb(inPlayer, AudioFilters.bandCutDb);
      }
      // フィルターイン: 入る曲はこもった音から
      if (effect.sweepsIn) {
        await AudioFilters.setSweep(inPlayer, AudioFilters.sweepHz(1));
      }
      // 頭から聴かせる曲は切替点まで止めておく（鳴らすのは [_CrossfadeSession._cutNow]）
      if (!session.holdsIn) await inPlayer.play();
      // 効果音を開く（armCrossfade で同じものを開いてあれば一瞬で返る）
      if (session.sfx != null && sfxPlan != null) {
        await session.sfx!.load(sfxPlan.clips);
        _sfxVariant++;
      }
      // 効果音・トリックは実時間で予定する（切替点までの残り時間から）。
      // 位置は mpv に直接聞く（報告された位置は遅れていることがある）
      final posMs = await _precisePositionMs(activePlayer);
      if (_crossfade == session) {
        final toCutMs = _realMs(posMs, cut);
        session.startTricks(wallToCutMs: toCutMs);
        if (recipe.auto) debugPrint('[DjFx] おまかせ: $recipe');
        if (effect != TransitionEffect.none || bands != BandSwap.none) {
          debugPrint('[DjFx] 演出 ${effect.name} 帯域 ${bands.name} 切替点まで ${toCutMs}ms '
              '1拍 ${beatRealMs.round()}ms 効果音 ${sfxPlan?.cues ?? const []} '
              '補正 ${session.sfxOffsetMs}ms '
              '開始遅延見込み ${TransitionSfx.startLatencyMs.round()}ms');
          if (effect.rendersAudio &&
              !(sfxPlan?.cues.any((c) => c.clip.isRendered) ?? false)) {
            debugPrint('[DjFx] 曲の音から作った音が間に合わなかった（${effect.name}）');
          }
        }
        _ref.read(crossfadeProgressProvider.notifier).state =
            (progress: 0, next: next.item);
      }
    } catch (e) {
      debugPrint('[PlaylistEngine] クロスフェード開始に失敗: $e');
      if (_crossfade == session) _crossfade = null;
    }
  }

  void _cancelCrossfade() {
    final session = _crossfade;
    if (session == null) return;
    _crossfade = null;
    _ref.read(crossfadeProgressProvider.notifier).state = null;
    _ref.read(beatPhaseErrorProvider.notifier).state = null;
    session.rollback();
  }

  // --- 拍合わせ ---

  /// 拍合わせの計画。設定オンで両方の曲に拍の格子があるときだけ。
  /// 実効テンポ（倍/半を同一視）が 0.5% 以内で揃っていれば交差中も合わせ続ける（lock）。
  /// 揃っていなければ重ね始めの拍だけ揃える（ずれていくのは仕方ない）
  _BeatPlan? _beatPlan(PlaylistTrack next, double inRate) {
    if (!recipeFor(next).beatMatch) return null;
    final outItem = _ref.read(playlistPlayerProvider).currentTrack?.item;
    final outAt = _outAtMs();
    final inAt = inAtMs(next);
    final outGrid = outItem?.beatGridAt(outAt);
    final inGrid = next.item.beatGridAt(inAt);
    // 格子が当てはまっていない曲（生演奏・揺れる曲）は合わせようとしない方が自然
    if (outGrid == null || inGrid == null || !outGrid.reliable || !inGrid.reliable) {
      return null;
    }
    final outRate = activePlayer.state.rate;
    if (outRate <= 0 || inRate <= 0) return null;
    final ratio = TrackCompatibility.tempoRatio(
        outGrid.bpm * outRate, inGrid.bpm * inRate);
    return _BeatPlan(
      outGrid: outGrid,
      inGrid: inGrid,
      // 重ね始めは小節（ドロップを小節頭とみなして 4 拍ごと）で揃える。
      // 切断点も小節頭なので、入る曲のドロップが切り替わりの瞬間に来る
      outBars: outGrid.barGrid(outItem!.barAnchorAt(outAt)),
      inBars: inGrid.barGrid(next.item.barAnchorAt(inAt)),
      outRate: outRate,
      inRate: inRate,
      lock: ratio != null && (ratio - 1).abs() < 0.005,
    );
  }

  // --- ジョグホイール（入る曲の拍の位置を手で合わせる） ---

  /// ジョグで動かせる小節数（片側）。半小節では「もっと回したい」と言われたので
  /// フレーズの半分まで。入りの場所を何小節か前後にずらす使い方ができる
  static const jogMaxBars = BeatGrid.barsPerPhrase ~/ 2;

  /// ジョグで動かせる幅（入る曲の媒体ミリ秒、片側）= [jogMaxBars] 小節。
  /// 保存（ピン）は拍の位相と小節頭を格子に焼き込むので、次回の自動の拍合わせは
  /// 同じ拍・同じ小節の位置に寄せる。ただし寄せるのは入り口から ±半小節の中なので、
  /// 何小節も動かした分（小節のまとまり）は次回には残らない（この回だけ）。
  /// 格子が無い・信用できない曲は null（手で合わせても自動が使わない）
  double? jogMaxMs(MixPair pair) {
    final grid = inGridFor(pair.next);
    if (grid == null || !grid.reliable) return null;
    return grid.periodMs * BeatGrid.beatsPerBar * jogMaxBars;
  }

  /// ジョグ中に見せる拍のずれ（実時間 ms、+ で入る曲が遅れている）。
  /// 交差中は実際に測った値（[beatPhaseErrorProvider]）、交差の前は組の開始位置
  /// （ジョグ込み）から出す予想値。測れないときは null
  double? jogErrorMs(MixPair pair) {
    if (_crossfade != null) return _ref.read(beatPhaseErrorProvider);
    final out = _outGrid();
    final in_ = inGridFor(pair.next);
    if (out == null || in_ == null || !out.reliable || !in_.reliable) return null;
    final outRate = activePlayer.state.rate;
    final inRate = _preloadInRate(pair.next);
    if (outRate <= 0 || inRate <= 0) return null;
    return BeatMatcher.phaseErrorMs(
      out: out,
      in_: in_,
      outPosMs: activePlayer.state.position.inMicroseconds / 1000,
      outRate: outRate,
      inPosMs: pair.inStart.inMicroseconds / 1000,
      inRate: inRate,
    );
  }

  /// ジョグを音に効かせる。[jogMs] は入る曲を進める媒体ミリ秒（絶対値。
  /// 呼ぶ前に [jogOffsetProvider] へ入れておく）。
  /// 交差中は鳴っている入る曲を動かす（手で合わせている間は自動ナッジを止める）、
  /// 交差の前は止まっている次曲（プリロード）を予定の開始位置（ジョグ込み）へ置き直す
  void jog(MixPair pair, double jogMs, {required bool touching}) {
    final session = _crossfade;
    if (session != null) {
      session.applyJog(jogMs, touching: touching);
      return;
    }
    final target = plannedInStart(pair.next, inRate: _preloadInRate(pair.next));
    unawaited(preloadPlayer.seek(_clampTo(target, pair.inDuration)));
  }

  /// 重ね表示の下の棒（次曲）でのシーク。[u] は入る曲の時計。
  /// 切り替わった後は鳴っている入る曲を、交差中は重なって鳴っている入る曲を動かす。
  /// 交差の前は開始位置を決めるのは拍合わせとジョグなので、ここでは動かさない（false）
  bool seekInTrack(MixPair pair, Duration u) {
    final target = _clampTo(u, pair.inDuration);
    if (_ref.read(activeSlotProvider) != pair.outSlot) {
      unawaited(activePlayer.seek(target));
      return true;
    }
    final session = _crossfade;
    if (session == null) return false;
    session.seekIn(target);
    return true;
  }

  /// 手で合わせた分を入る曲の拍の格子に焼き込んで保存する（次回から自動がこの位置で合わせる）。
  /// 音はもう合っているので動かさない。拍の線は新しい格子で引き直される
  Future<void> saveJog(MixPair pair, double jogMs) async {
    final item = pair.next.item;
    final at = inAtMs(pair.next);
    final grid = item.beatGridAt(at);
    if (grid == null || jogMs == 0) return;
    item.setBeatGridAt(at, grid.shiftedBy(jogMs));
    _crossfade?.acceptJog();
    await _ref.read(loopItemsProvider.notifier).update(item);
  }

  // --- ピッチフェーダー（入る曲のテンポを手で合わせる） ---

  /// テンポの微調整を音に効かせる（[percent] は呼ぶ前に [tempoTrimProvider] へ入れておく）。
  /// 交差中は重なって鳴っている入る曲の速度をその場で変える。交差の前は次曲はまだ鳴って
  /// いないので、速度で変わる予定の開始位置だけ取り直す（速度は交差が始まるときに効く）
  void trimTempo(MixPair pair, double percent) {
    final session = _crossfade;
    debugPrint('[Deck] テンポ微調整 ${percent.toStringAsFixed(2)}% '
        '(${session != null ? '交差中' : '交差前'})');
    if (session != null) {
      session.applyTempoTrim(1 + percent / 100);
      return;
    }
    final target = plannedInStart(pair.next, inRate: _preloadInRate(pair.next));
    unawaited(preloadPlayer.seek(_clampTo(target, pair.inDuration)));
  }

  /// 手で合わせたテンポを入る曲の BPM に焼き込む: 速度を +p% して合ったなら、
  /// 本当の BPM は解析値 ÷ (1 + p/100)。格子は組の開始位置の拍を動かさずに引き直す。
  /// 音はもう合っているので動かさない（次回からは自動のテンポ合わせが同じ速度を出す）
  Future<void> saveTempo(MixPair pair, double percent) async {
    if (percent == 0) return;
    await _rescaleBpm(pair, 1 / (1 + percent / 100),
        anchorMs: pair.inStart.inMicroseconds / 1000);
    _crossfade?.acceptTempo();
  }

  Future<void> _rescaleBpm(MixPair pair, double factor,
      {required double anchorMs}) async {
    final item = pair.next.item;
    final at = inAtMs(pair.next);
    final grid = item.beatGridAt(at);
    if (grid == null) return;
    item.setBeatGridAt(at, grid.withBpm(grid.bpm * factor, anchorMs: anchorMs));
    // 表示・相性用の BPM（0.1 刻み）も同じ比で（テンポが変わる曲はその区切りの値）
    item.scaleBpmAt(at, factor);
    await _ref.read(loopItemsProvider.notifier).update(item);
  }

  /// 前曲が鳴っているテンポ（BPM × 速度）。BPM が無ければ null。円盤の下に出す
  double? outTempoBpm(MixPair pair) {
    final bpm = pair.outItem?.bpmAt(pair.cut.inMicroseconds / 1000);
    if (bpm == null) return null;
    return bpm * _ref.read(slotPlayerProvider(pair.outSlot)).state.rate;
  }

  /// 次曲のテンポ（BPM × 速度）。交差の前・交差中はテンポ合わせと微調整を入れた速度で
  /// （ナッジの一時的な速度は除く）、切り替わった後は鳴っている速度で
  double? inTempoBpm(MixPair pair) {
    final bpm = pair.next.item.bpmAt(inAtMs(pair.next));
    if (bpm == null) return null;
    final rate = _ref.read(activeSlotProvider) != pair.outSlot
        ? activePlayer.state.rate
        : _crossfade?.inRate ?? _preloadInRate(pair.next);
    return bpm * rate;
  }

  // --- テンポ合わせ ---
  //
  // 交差中は次曲の速度を前曲の「実際に鳴っているテンポ」に寄せ、前曲が消えた後に
  // 本来の速度へ数秒かけて戻す（DJ がピッチフェーダーを戻す動き）。
  // 倍/半テンポは同一視し、速度変化が大きすぎる組み合わせは何もしない。

  static const _tempoRampDuration = Duration(seconds: 4);
  static const _tempoRampStep = Duration(milliseconds: 200);

  Timer? _tempoRamp;
  Player? _tempoRampPlayer;

  /// 次曲に設定すべき速度。合わせない（設定オフ・不明・差が大きい）なら null。
  /// BPM は拍の格子の精密な値（板に出す数字と同じ）。差がどれだけ小さくても寄せる
  /// （数字まで揃え、交差中の拍合わせが常に効くように）。上限は ±[TrackCompatibility.maxTempoAdjustPercent]
  double? _tempoMatchedRate(PlaylistTrack next, double inBaseRate) {
    if (!recipeFor(next).tempoMatch) return null;
    final outItem = _ref.read(playlistPlayerProvider).currentTrack?.item;
    final outAt = _outAtMs();
    final inAt = inAtMs(next);
    final outGrid = outItem?.beatGridAt(outAt);
    final inGrid = next.item.beatGridAt(inAt);
    // 格子が当てはまっていない曲はテンポも揺れている。寄せても合わないので触らない
    if (outGrid?.reliable == false || inGrid?.reliable == false) return null;
    final outBpm = outItem?.bpmAt(outAt);
    final inBpm = next.item.bpmAt(inAt);
    if (outBpm == null || inBpm == null) return null;
    final ratio = TrackCompatibility.tempoRatio(
        outBpm * activePlayer.state.rate, inBpm * inBaseRate);
    if (ratio == null) return null;
    if ((ratio - 1).abs() * 100 > TrackCompatibility.maxTempoAdjustPercent) {
      return null;
    }
    return inBaseRate * ratio;
  }

  /// 自動のテンポ合わせが次曲の速度に掛けた分（曲本来の速度からの ±%）。
  /// フェーダーのつまみの土台（手の微調整はこの上に足す）。交差の前は予定、交差中は
  /// 決めた値、切り替わった後は鳴っている速度（本来の速度へ戻るランプで 0 へ帰っていく）
  double autoTempoPercent(MixPair pair) {
    if (_ref.read(activeSlotProvider) != pair.outSlot) {
      final base = pair.next.item.speed;
      return base > 0 ? (activePlayer.state.rate / base - 1) * 100 : 0;
    }
    final session = _crossfade;
    if (session != null) {
      return (session.inMatchedRate / session.inBaseRate - 1) * 100;
    }
    final base = preloadPlayer.state.rate;
    if (base <= 0) return 0;
    return ((_tempoMatchedRate(pair.next, base) ?? base) / base - 1) * 100;
  }

  void _startTempoRamp(Player player, double from, double to) {
    _cancelTempoRamp();
    _tempoRampPlayer = player;
    final startedAt = DateTime.now();
    _tempoRamp = Timer.periodic(_tempoRampStep, (timer) {
      final elapsed = DateTime.now().difference(startedAt).inMilliseconds;
      final t = (elapsed / _tempoRampDuration.inMilliseconds).clamp(0.0, 1.0);
      player.setRate(from + (to - from) * t);
      if (t >= 1) _cancelTempoRamp();
    });
  }

  void _cancelTempoRamp() {
    _tempoRamp?.cancel();
    _tempoRamp = null;
    _tempoRampPlayer = null;
  }

  // --- 区間の適用 ---

  /// トラックのAB区間を loopProvider に反映する。区間なしならループ解除。
  void applyRegion(PlaylistTrack track) {
    final notifier = _ref.read(loopProvider.notifier);
    if (!track.hasRegion) {
      notifier.reset();
      return;
    }
    notifier.setPointA(
        track.startMs != null ? Duration(milliseconds: track.startMs!) : null);
    notifier.setPointB(
        track.endMs != null ? Duration(milliseconds: track.endMs!) : null);
    if (!_ref.read(loopProvider).enabled) notifier.toggleEnabled();
  }

  // --- 遷移可否の判定 ---

  /// 次トラックへ進めるかを判定する。
  ///
  /// [preloadedIndex] はプリロード済みトラックのインデックス（未プリロードなら null）。
  /// [pendingJumpIndex] は手動選択の予約（次の自動遷移でそこへ跳ぶ）。
  AdvanceReadiness readiness({
    int? preloadedIndex,
    int? pendingJumpIndex,
  }) {
    final ps = _ref.read(playlistPlayerProvider);
    final nextIdx = ps.peekNextTrackIndex();
    if (nextIdx == null && pendingJumpIndex == null) return AdvanceReadiness.none;

    final current = ps.currentTrack;
    if (nextIdx != null &&
        current != null &&
        ps.tracks[nextIdx].isSameItem(current)) {
      return AdvanceReadiness.sameItem;
    }
    if (preloadedIndex != null &&
        (pendingJumpIndex == preloadedIndex || nextIdx == preloadedIndex)) {
      return AdvanceReadiness.preloaded;
    }
    return AdvanceReadiness.notReady;
  }
}

/// 重ね表示の 1 組: 1 曲目（出る曲）と 2 曲目（入る曲）をつないだ 1 本の時間軸。
/// 時刻は出る曲の時計（入る曲の時計との換算は [toOutClock] / [toInClock]）。
/// 切り替わる前（予定の交差）も後（前曲をパーク中）も同じ形で持ち、
/// どちらが鳴っているかは [outSlot] と activeSlotProvider を見比べて決める
class MixPair {
  const MixPair({
    required this.outSlot,
    required this.outItem,
    required this.outDuration,
    required this.next,
    required this.inDuration,
    required this.inStart,
    required this.start,
    required this.cut,
    required this.recipe,
    this.inRatio = 1,
    this.sfx,
  });

  /// 出る曲の時計 1ms あたり、入る曲の時計が進む量（入る曲の速度 ÷ 出る曲の速度）。
  /// テンポ合わせで入る曲の速度を変えると 1 ではなくなる。重ね表示の下段と拍の線を
  /// 実際の鳴り方と揃えるのに使う（1 のまま描くと拍の線が少しずつずれて見えた）
  final double inRatio;

  /// 出る曲が載っているスロット
  final ActiveSlot outSlot;
  final LoopItem? outItem;
  final Duration outDuration;

  /// 入る曲
  final PlaylistTrack next;
  final Duration inDuration;

  /// 入る曲が鳴り始める位置（入る曲の時計。曲頭の無音や A 点、拍合わせのずらしの後）
  final Duration inStart;

  /// 交差の開始と切替点（出る曲の時計）
  final Duration start;
  final Duration cut;

  /// つなぎ方（曲線・低音の印・おまかせの説明）
  final TransitionRecipe recipe;

  /// 効果音の予定（ライザーの始まり・インパクトの位置を重ね表示に描く）。使わなければ null
  final SfxPlan? sfx;

  /// 入る曲の時計 → 出る曲の時計
  Duration toOutClock(Duration inPos) =>
      start + (inPos - inStart) * (1 / inRatio);

  /// 出る曲の時計 → 入る曲の時計
  Duration toInClock(Duration t) => inStart + (t - start) * inRatio;

  /// 組の見分け（画面側が手動の表示切替を覚えておく単位）
  String get key => '${outItem?.id}>${next.item.id}';
}
