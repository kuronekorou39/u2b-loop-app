import 'dart:math';

import 'beat_grid.dart';
import 'crossfade_curve.dart';
import 'track_compatibility.dart';
import 'track_shape.dart';

/// つなぐ 2 曲の片方: 曲の形と、位置ごとの拍の格子
class PairSide {
  const PairSide({
    required this.shape,
    required this.gridAt,
    required this.barAnchorAt,
    required this.beatStartMs,
    required this.beatEndMs,
  });

  final TrackShape shape;

  /// その位置で効く拍の格子（LoopItem.beatGridAt）
  final BeatGrid? Function(double ms) gridAt;

  /// 小節頭が分からないときの基準（LoopItem.barAnchorAt）
  final double? Function(double ms) barAnchorAt;

  /// 拍のはっきりした範囲。この外（拍の揺れる歌い出し・終わり）では格子を使わない
  final double beatStartMs;
  final double beatEndMs;

  /// [ms] で信用できる小節の格子。無ければ null
  BeatGrid? barsAt(double ms) {
    final g = gridAt(ms);
    if (g == null || !g.reliable) return null;
    final bar = g.periodMs * BeatGrid.beatsPerBar;
    if (ms < beatStartMs - bar || ms > beatEndMs + bar) return null;
    return g.barGrid(barAnchorAt(ms));
  }
}

/// つなぎ 1 回分の位置と音量の動き
class PairMix {
  const PairMix({
    required this.kind,
    required this.startMs,
    required this.cutMs,
    required this.inStartMs,
    required this.inAtMs,
    required this.inRate,
    required this.inFull,
    required this.outCurve,
    required this.bassSwap,
    required this.reason,
    this.outFadeFromMs,
  });

  final PairKind kind;

  /// 次の曲が鳴り始める位置（前の曲の時刻）。ここまでは前の曲だけ
  final double startMs;

  /// 前の曲が消える位置（前の曲の時刻）
  final double cutMs;

  /// 次の曲が鳴り始める位置（次の曲の時刻）
  final double inStartMs;

  /// 次の曲の目印（本体の頭）。重ねるつなぎでは切替点に来る
  final double inAtMs;

  /// 重ねている間の次の曲の速度（テンポを合わせないなら 1）
  final double inRate;

  /// 次の曲を最初から 100% で鳴らす（曲自身の始まり方がそのままつなぎになる）。
  /// false なら [outCurve] の入る側の曲線で上げる
  final bool inFull;

  /// 前の曲（と、[inFull] でなければ次の曲）の音量曲線
  final CrossfadeCurve outCurve;

  /// 前の曲を下げ始める位置（前の曲の時刻）。ここまでは 100% で、ここから [cutMs] までを
  /// [outCurve] で下げる。null なら [startMs] から（重ね始めと同時に曲線を始める）
  final double? outFadeFromMs;

  final bool bassSwap;
  final String reason;

  double get fadeMs => cutMs - startMs;

  /// 進捗 [t]（0 = [startMs]、1 = [cutMs]）の音量（前の曲・次の曲）
  ({double out, double in_}) levels(double t) {
    final from = outFadeFromMs;
    if (from == null || from <= startMs || cutMs <= from) {
      final l = outCurve.levels(t);
      return (out: l.out, in_: inFull ? 1 : l.in_);
    }
    final posMs = startMs + (cutMs - startMs) * t.clamp(0.0, 1.0);
    final out = posMs <= from ? 1.0 : outCurve.levels((posMs - from) / (cutMs - from)).out;
    return (out: out, in_: inFull ? 1 : outCurve.levels(t).in_);
  }
}

/// つなぎの型
enum PairKind {
  /// 終わりを聴かせてから入れ替える（きっぱり終わる曲）
  afterEnding('終わりを聴かせてから'),

  /// アウトロにイントロを重ねる
  blend('アウトロにイントロを重ねる'),

  /// アウトロを少し聴かせて、頭から全開の曲へ入れ替える
  dropIn('アウトロのあと頭から');

  const PairKind(this.label);
  final String label;
}

/// 2 曲の型の組み合わせから、つなぐ位置を決める（純 Dart・副作用なし）。
///
/// 考え方:
/// - 前の曲の本体の終わり（[TrackShape.exitMs]）までは、次の曲を重ねない。きっぱり終わる曲の
///   終わりの一節や、最後の盛り上がりに次の曲がかぶると「もう少し聴かせてほしかった」になる
/// - 重ねるのは前の曲のアウトロ・フェード・余韻と、次の曲のイントロ。どちらかが無ければ短く入れ替える
/// - だんだん大きくなって始まる曲は、頭から鳴らすなら 100% で（曲自身のフェードインがつなぎ）
/// - 長いイントロは、本体の頭が前の曲の消える所に来るぶんだけ使う
/// - 2026-12 の聞き比べ（49 組）: 両方が大きいまま重なる時間を作らない（盛り上がる途中の曲を
///   前の曲の終わりに重ねると「ごちゃごちゃ」）。重ねが長いと「切り替えが遅い」
class PairPlanner {
  PairPlanner._();

  /// 重ねる長さの上限（ミリ秒）。フェードアウトする曲は、さらに短く
  static const maxBlendMs = 10000.0;
  static const maxFadeBlendMs = 8000.0;

  /// これより短くしか重ねられない組は、重ねずに入れ替える（ミリ秒）
  static const minBlendMs = 2000.0;

  /// きっぱり終わる曲の余韻に次の曲を重ねる長さの範囲（ミリ秒）。余韻は直線で下げる
  /// （等パワーだと後半に前の曲が残る）
  static const minRingMs = 1000.0, maxRingMs = 3000.0;

  /// どちらも拍がはっきりしているのにテンポを合わせられない組の、重ねる長さの上限（ミリ秒）。
  /// 違うテンポの拍が 2 つ鳴ると「もったり」「ごちゃつく」（2026-12 の聞き比べ: Bug Fables・
  /// ZUTOMAYO で 6〜9 秒重ねた組）。拍の揺れる歌（hellaverse）は長く重ねても好評だったので対象外
  static const clashBlendMs = 4000.0;

  /// 頭から全開の曲へ入れ替える前に、アウトロを聴かせる長さの上限と、入れ替えにかける長さ（ミリ秒）。
  /// 4 秒だと前の曲が小さくなりきる前に次の曲が全開で入り「急に上がる」（2026-12、Kirby）
  static const dropHoldMs = 8000.0, dropFadeMs = 2000.0;

  static PairMix plan(PairSide out, PairSide next) {
    final o = out.shape, n = next.shape;
    if (o.ending == EndingType.hard) return _afterEnding(out, next);
    // 本体の終わりを、近くの小節頭へ寄せる（前後半小節まで）
    final outBars = out.barsAt(o.exitMs);
    var exit = o.exitMs;
    if (outBars != null) {
      final floor = outBars.floorBeatMs(exit);
      exit = exit - floor <= outBars.periodMs / 2 ? floor : floor + outBars.periodMs;
    }
    final tail = o.tailEndMs - exit;
    final intro = n.intro == IntroType.cold ? 0.0 : n.introMs;
    final cap = o.ending == EndingType.fade ? maxFadeBlendMs : maxBlendMs;
    // テンポが近く、どちらも拍がはっきりしていれば、テンポと小節を合わせる
    final inBars = next.barsAt(n.riseMs);
    var rate = 1.0;
    var matched = false;
    if (outBars != null && inBars != null) {
      final ratio = TrackCompatibility.tempoRatio(outBars.bpm, inBars.bpm);
      if (ratio != null &&
          (ratio - 1).abs() * 100 <= TrackCompatibility.maxTempoAdjustPercent) {
        rate = ratio;
        matched = true;
      }
    }
    final clash = outBars != null && inBars != null && !matched;
    var blend = min(min(intro, tail), clash ? min(cap, clashBlendMs) : cap);
    // 小節の数で重ねる（1 小節より短くはしない）
    if (outBars != null && blend >= outBars.periodMs) {
      blend = (blend / outBars.periodMs).floor() * outBars.periodMs;
    }
    if (blend < minBlendMs) return _dropIn(out, next, exit, tail);
    var inStart = max(n.songStartMs, n.riseMs - blend * rate);
    if (matched) {
      final aligned = BeatMatcher.alignedStartMs(
        out: outBars!,
        in_: inBars!,
        outPosMs: exit,
        outRate: 1,
        inStartMs: inStart,
        inRate: rate,
      );
      if (aligned >= 0) inStart = aligned;
    }
    // だんだん大きくなる曲は、頭から鳴らすときだけ 100%（途中からいきなり 100% だと「ブツッ」と入る）
    final ramp = n.intro == IntroType.ramp && inStart <= n.songStartMs + 500;
    return PairMix(
      kind: PairKind.blend,
      startMs: exit,
      cutMs: exit + blend,
      inStartMs: inStart,
      inAtMs: n.riseMs,
      inRate: rate,
      inFull: ramp,
      outCurve: CrossfadeCurve.nextFirst,
      bassSwap: matched,
      reason: '${o.ending.label} + ${n.intro.label}'
          '${matched ? ' · 拍を合わせる' : clash ? ' · テンポが違うので短く' : ''}',
    );
  }

  /// きっぱり終わる曲: 終わりの一節は 100% で聴かせ、最後の音が減り始めたら次の曲を 100% で鳴らす。
  /// 余韻は短く下げる。次の曲がだんだん大きくなる曲でも、前の曲の終わりより前には重ねない
  /// （以前は坂の頂上を終わりに合わせていたが、聞き比べで 5 組とも「両方鳴ってごちゃごちゃ」）。
  /// 次の曲はイントロが長くても頭から（以前は本体の 5〜16 秒前から始めていたが、
  /// 2026-12 の聞き比べで 40 秒のイントロも含めて 7 組が「頭切りすぎ・もったいない」）
  static PairMix _afterEnding(PairSide out, PairSide next) {
    final o = out.shape, n = next.shape;
    final ring = (o.tailEndMs - o.exitMs).clamp(minRingMs, maxRingMs);
    return PairMix(
      kind: PairKind.afterEnding,
      startMs: o.exitMs,
      cutMs: o.exitMs + ring,
      inStartMs: n.songStartMs,
      inAtMs: n.intro == IntroType.cold ? n.songStartMs : n.riseMs,
      inRate: 1,
      inFull: true,
      outCurve: CrossfadeCurve.linear,
      outFadeFromMs: o.exitMs,
      bassSwap: false,
      reason: '${o.ending.label} → ${n.intro.label}',
    );
  }

  /// 重ねる余地が無い組: アウトロを少し聴かせてから、次の曲を頭から 100% で
  static PairMix _dropIn(PairSide out, PairSide next, double exit, double tail) {
    final o = out.shape, n = next.shape;
    final outBars = out.barsAt(exit);
    var hold = min(tail / 2, dropHoldMs);
    var fade = min(tail - hold, dropFadeMs);
    if (outBars != null && hold >= outBars.periodMs) {
      // 小節の区切りで入れ替える
      hold = (hold / outBars.periodMs).floor() * outBars.periodMs;
      fade = min(tail - hold, max(dropFadeMs, outBars.periodMs));
    }
    fade = max(fade, 300);
    return PairMix(
      kind: PairKind.dropIn,
      startMs: exit + hold,
      cutMs: exit + hold + fade,
      inStartMs: n.songStartMs,
      inAtMs: n.songStartMs,
      inRate: 1,
      inFull: true,
      outCurve: CrossfadeCurve.equalPower,
      bassSwap: false,
      reason: '${o.ending.label} → ${n.intro.label}',
    );
  }
}
