import 'dart:math';
import 'dart:typed_data';

import 'wave_bands.dart';

/// 曲の始まり方
enum IntroType {
  /// 頭から全開（重ねる余地が無い。区切りで入れ替える）
  cold('頭から全開'),

  /// 静かな・薄いイントロ（前の曲の終わりに重ねられる）
  soft('静かなイントロ'),

  /// だんだん大きくなって始まる（曲自身のフェードインがそのままつなぎになる）
  ramp('だんだん大きくなる');

  const IntroType(this.label);
  final String label;
}

/// 曲の終わり方
enum EndingType {
  /// 最後まで鳴って、きっぱり終わる（終わりの一節に次の曲を重ねない）
  hard('きっぱり終わる'),

  /// 最後の盛り上がりのあとに静かなアウトロが続く
  outro('静かなアウトロ'),

  /// フェードアウト
  fade('フェードアウト');

  const EndingType(this.label);
  final String label;
}

/// 曲の「形」: 始まり方と終わり方、その目印の位置（純 Dart・副作用なし）。
///
/// つなぎの位置は 2 曲の型の組み合わせで決まる（[PairPlanner]）。材料は帯域の波形
/// （[WaveBands]、50ms ごとの低・中・高）と、曲の範囲（曲頭・曲末で飛ばす長さ）だけなので、
/// 解析し直さずにその場で求められる
class TrackShape {
  const TrackShape({
    required this.songStartMs,
    required this.songEndMs,
    required this.intro,
    required this.riseMs,
    required this.ending,
    required this.exitMs,
    required this.tailEndMs,
    required this.bodyLevel,
  });

  /// 曲の範囲（無音・曲でない部分・共通の端を除いたもの）
  final double songStartMs;
  final double songEndMs;

  final IntroType intro;

  /// 本体が鳴り始める位置（[IntroType.cold] なら [songStartMs]）
  final double riseMs;

  final EndingType ending;

  /// 本体の終わり。きっぱり終わる曲は最後の音が減り始める所、アウトロのある曲はその頭、
  /// フェードアウトは小さくなり始める所。ここまでは前の曲だけで聴かせる
  final double exitMs;

  /// 前の曲を消し終える一番遅い位置（きっぱり終わる曲は余韻の終わり、ほかは曲の終わり）
  final double tailEndMs;

  /// 本体の鳴り（0〜1。[activity] の曲の範囲の上位 3 割の境目）
  final double bodyLevel;

  double get introMs => riseMs - songStartMs;
  double get tailMs => tailEndMs - exitMs;

  /// 本体が鳴っているとみなす鳴り（本体に対する割合）
  static const fullRatio = 0.7;

  /// イントロ・アウトロとみなす長さの下限（ミリ秒）。これより短いのは頭の一拍・余韻
  static const minIntroMs = 2500.0;
  static const minTailMs = 6000.0;

  /// だんだん大きくなる始まりの、始まりの鳴りの上限（本体に対する割合）
  static const rampStartRatio = 0.45;

  /// だんだん大きくなるとみなす、3 つに割った区間ごとの上がり幅の下限（本体に対する割合）。
  /// 平らなイントロのわずかな揺れを坂と間違えない
  static const rampStepRatio = 0.08;

  /// フェードアウトとみなす、終わりの 1/3 の鳴りの上限（本体に対する割合）
  static const fadeEndRatio = 0.3;

  /// 余韻が消えたとみなす鳴り（本体に対する割合）
  static const silentRatio = 0.15;

  /// 曲の後ろのエンドクレジットの見分け方: 本体の鳴りの [creditsEdgeRatio] 未満が
  /// [minCreditsGapMs] 以上続き、一番小さい所が [creditsGapRatio] 未満（ほぼ無音）の切れ目のあとに、
  /// [minCreditsMs]〜[maxCreditsMs] の長さで本体の [creditsLevelRatio] 以上の音が鳴っていれば、
  /// 切れ目までを曲とする。曲の中の溜め（最後のサビの前の間）は、そのあと 40 秒より長く続くので切らない
  static const creditsEdgeRatio = 0.35;
  static const creditsGapRatio = 0.1;
  static const minCreditsGapMs = 1500.0;
  static const minCreditsMs = 4000.0, maxCreditsMs = 40000.0;
  static const creditsLevelRatio = 0.45;

  /// 切れ目の手前が曲だったとみなす鳴り（直前 10 秒の平均、本体に対する割合）
  static const creditsBeforeRatio = 0.6;

  /// 帯域をまとめた「鳴り」（0〜1）。低音（キック・ベース）と中音（歌・和音）を重く見る
  static Float64List activity(WaveBands b) {
    final a = Float64List(b.length);
    for (var i = 0; i < b.length; i++) {
      a[i] = (0.45 * b.low[i] + 0.35 * b.mid[i] + 0.20 * b.high[i]) / 255;
    }
    return a;
  }

  /// 前後 [k] 点ずつの移動平均（端は窓を縮める）
  static Float64List smooth(Float64List v, int k) {
    final n = v.length;
    final prefix = Float64List(n + 1);
    for (var i = 0; i < n; i++) {
      prefix[i + 1] = prefix[i] + v[i];
    }
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      final lo = max(0, i - k), hi = min(n, i + k + 1);
      out[i] = (prefix[hi] - prefix[lo]) / (hi - lo);
    }
    return out;
  }

  /// [introSkipMs] / [outroSkipMs] は曲頭・曲末で飛ばす長さ。曲が短すぎる・帯域が
  /// 曲の終わりまで無いなら null
  static TrackShape? of(
    WaveBands bands, {
    required int durationMs,
    required int introSkipMs,
    required int outroSkipMs,
  }) {
    final step = bands.stepMs;
    if (bands.durationMs < durationMs - 2000) return null;
    final from = (introSkipMs / step).ceil();
    var to = min(bands.length, ((durationMs - outroSkipMs) / step).floor());
    if (to - from < 20000 ~/ step) return null;
    int pts(num ms) => max(1, (ms / step).round());
    final raw = activity(bands);
    // 1 秒の平均（拍ごとの山谷をならす）と、細かい動きを見る 0.3 秒の平均
    final a = smooth(raw, pts(500));
    final fine = smooth(raw, pts(150));
    final sorted = Float64List.sublistView(Float64List.fromList(a), from, to)..sort();
    final body = sorted[(sorted.length * 0.7).floor()];
    if (body <= 0) return null;
    final full = body * fullRatio;
    double mean(int lo, int hi) {
      lo = lo.clamp(from, to - 1);
      hi = hi.clamp(lo + 1, to);
      var s = 0.0;
      for (var i = lo; i < hi; i++) {
        s += a[i];
      }
      return s / (hi - lo);
    }

    // --- 曲の後ろのエンドクレジット（BGM 付きで、曲より大きいこともある）を除く ---
    final credits = _creditsBreak(a, from, to, body, mean, pts);
    if (credits != null) to = credits;
    if (to - from < 20000 ~/ step) return null;

    // --- 始まり方: 本体の鳴りに届いて、そのまま 4 秒続く最初の点 ---
    var firstFull = to;
    for (var i = from; i < to; i++) {
      if (a[i] >= full && mean(i, i + pts(4000)) >= full) {
        firstFull = i;
        break;
      }
    }
    var intro = IntroType.cold;
    var rise = from;
    final half = (from + to) ~/ 2;
    if (firstFull < half && (firstFull - from) * step >= minIntroMs) {
      // 立ち上がり: 届いた点の手前 3 秒で、細かい鳴りが一番急に上がる所
      rise = _steepest(fine, max(from, firstFull - pts(3000)), min(to - 1, firstFull + pts(500)),
          pts(300), rising: true);
      if ((rise - from) * step < minIntroMs) rise = firstFull;
      // だんだん大きくなるか: 始まりが小さく、3 つに割った平均が順に上がる
      // （立ち上がりの直前は、ならした本体の音が混ざるので見ない）
      final top = max(from + 3, rise - pts(750));
      final third = (top - from) ~/ 3;
      final m0 = mean(from, from + third),
          m1 = mean(from + third, from + third * 2),
          m2 = mean(from + third * 2, top);
      final stepUp = body * rampStepRatio;
      final rising = third > 0 &&
          m1 - m0 >= stepUp &&
          m2 - m1 >= stepUp &&
          m0 <= body * rampStartRatio;
      intro = rising ? IntroType.ramp : IntroType.soft;
    }

    // --- 終わり方: 本体の鳴りが最後に 2 秒続いた所の終わり ---
    var lastFull = from;
    for (var i = to - 1; i > from; i--) {
      if (a[i] >= full && mean(i - pts(2000), i) >= full) {
        lastFull = i;
        break;
      }
    }
    var ending = EndingType.hard;
    var exit = lastFull;
    var tailEnd = to;
    final tailLen = (to - lastFull) * step;
    if (lastFull > half && tailLen >= minTailMs) {
      // フェードアウト: 残りを 3 つに割った平均が順に下がり、最後は消えかけ
      final third = (to - lastFull) ~/ 3;
      final m0 = mean(lastFull, lastFull + third),
          m1 = mean(lastFull + third, lastFull + third * 2),
          m2 = mean(lastFull + third * 2, to);
      final stepDown = body * rampStepRatio;
      final fading =
          m0 - m1 >= stepDown && m1 - m2 >= stepDown && m2 <= body * fadeEndRatio;
      ending = fading ? EndingType.fade : EndingType.outro;
    } else {
      // きっぱり終わる: 最後の音が減り始める所（細かい鳴りが一番急に下がる所）から余韻が消えるまで
      final lo = max(from, lastFull - pts(1500));
      exit = _steepest(fine, lo, min(to - 1, lastFull + pts(1500)), pts(300), rising: false);
      final silent = body * silentRatio;
      for (var i = exit; i < to; i++) {
        if (fine[i] < silent) {
          tailEnd = i;
          break;
        }
      }
    }
    return TrackShape(
      songStartMs: from * step.toDouble(),
      songEndMs: to * step.toDouble(),
      intro: intro,
      riseMs: rise * step.toDouble(),
      ending: ending,
      exitMs: exit * step.toDouble(),
      tailEndMs: tailEnd * step.toDouble(),
      bodyLevel: body,
    );
  }

  /// 曲の後ろのエンドクレジットの前の切れ目（[a] の添字）。無ければ null
  static int? _creditsBreak(Float64List a, int from, int to, double body,
      double Function(int lo, int hi) mean, int Function(num ms) pts) {
    final edge = body * creditsEdgeRatio;
    for (var i = max(from + pts(10000), to - pts(maxCreditsMs + minCreditsGapMs * 4)); i < to; i++) {
      if (a[i] >= edge) continue;
      var j = i;
      var lowest = a[i];
      while (j < to && a[j] < edge) {
        lowest = min(lowest, a[j]);
        j++;
      }
      final rest = to - j;
      if (j - i >= pts(minCreditsGapMs) &&
          lowest < body * creditsGapRatio &&
          rest >= pts(minCreditsMs) &&
          rest <= pts(maxCreditsMs) &&
          mean(i - pts(10000), i) >= body * creditsBeforeRatio &&
          mean(j, to) >= body * creditsLevelRatio) {
        return i;
      }
      i = j;
    }
    return null;
  }

  /// [from]〜[to] で、[span] 点先との差が一番大きく上がる（下がる）点
  static int _steepest(Float64List v, int from, int to, int span, {required bool rising}) {
    var best = from;
    var bestDelta = double.negativeInfinity;
    for (var i = from; i < to; i++) {
      final j = min(v.length - 1, i + span);
      final d = rising ? v[j] - v[i] : v[i] - v[j];
      if (d > bestDelta) {
        bestDelta = d;
        // 上がるときは上がり切る手前（本体の頭）、下がるときは下がり始め
        best = rising ? min(to, i + span ~/ 2) : i;
      }
    }
    return best;
  }

  @override
  String toString() => 'TrackShape(${intro.name} rise ${(riseMs / 1000).toStringAsFixed(1)}s, '
      '${ending.name} exit ${(exitMs / 1000).toStringAsFixed(1)}s '
      'tail ${(tailMs / 1000).toStringAsFixed(1)}s)';
}
