/// AB 区間が曲のどこにあるかを、一覧の行に描くための計算（純 Dart）
class RegionRange {
  RegionRange._();

  /// 区間の範囲を、曲の長さに対する割合（0〜1）で返す。A と B の順は問わない。
  /// どちらかが未設定、曲の長さが分からない（0 以下）ときは null。
  /// 曲の長さを超える位置は端に丸める
  static ({double start, double end})? fraction({
    required int? aMs,
    required int? bMs,
    required int? durationMs,
  }) {
    if (aMs == null || bMs == null || durationMs == null || durationMs <= 0) {
      return null;
    }
    final lo = aMs < bMs ? aMs : bMs;
    final hi = aMs < bMs ? bMs : aMs;
    return (
      start: (lo / durationMs).clamp(0.0, 1.0),
      end: (hi / durationMs).clamp(0.0, 1.0),
    );
  }

  /// 幅 [width] の上で、明るくする範囲（左端と右端の x）。
  /// 長い曲の短い区間でも見えるように、幅は [minWidth] を下回らせない（中心は保ち、
  /// 端からはみ出すぶんは内側へ寄せる）
  static ({double left, double right}) span(
    ({double start, double end}) fraction,
    double width, {
    required double minWidth,
  }) {
    if (width <= 0) return (left: 0, right: 0);
    var left = fraction.start * width;
    var right = fraction.end * width;
    final min = minWidth < width ? minWidth : width;
    if (right - left < min) {
      final center = (left + right) / 2;
      left = center - min / 2;
      right = center + min / 2;
      if (left < 0) {
        right -= left;
        left = 0;
      }
      if (right > width) {
        left -= right - width;
        right = width;
      }
    }
    return (left: left, right: right);
  }

  /// 波形を [bars] 本に間引く（各本はその範囲の最大値）。曲の長さに関係なく描く量を一定にする。
  /// 波形が空・[bars] が 0 以下なら空
  static List<double> thin(List<double> waveform, int bars) {
    if (waveform.isEmpty || bars <= 0) return const [];
    if (waveform.length <= bars) return waveform;
    final out = List<double>.filled(bars, 0);
    for (var i = 0; i < bars; i++) {
      final from = i * waveform.length ~/ bars;
      final to = (i + 1) * waveform.length ~/ bars;
      var peak = 0.0;
      for (var j = from; j < to; j++) {
        if (waveform[j] > peak) peak = waveform[j];
      }
      out[i] = peak;
    }
    return out;
  }
}
