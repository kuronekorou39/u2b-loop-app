import 'package:flutter/widgets.dart';

/// 縦長の動画を枠の横幅に合わせて出すときの、見えている位置の計算。
/// 位置は −1（動画の上端が見える）〜 1（下端が見える）
class VideoFill {
  VideoFill._();

  /// 切り替えたときの最初の位置（真ん中）
  static const center = 0.0;

  /// 画面の上下の位置 [y] を、[quarterTurns] 回 90 度回す前の映像の中での位置に直す。
  /// iOS は横向きのままの映像を画面で回している（videoQuarterTurnsProvider）
  static Alignment alignmentFor(double y, int quarterTurns) =>
      switch (quarterTurns % 4) {
        1 => Alignment(y, 0),
        2 => Alignment(0, -y),
        3 => Alignment(-y, 0),
        _ => Alignment(0, y),
      };

  /// 指を [dy] 動かしたあとの位置。映像が指に付いてくる（下へ引くと上の方が見える）。
  /// [videoAspect] は画面での向きの横 / 縦
  static double drag(double y, double dy,
      {required Size box, required double videoAspect}) {
    final hidden = box.width / videoAspect - box.height;
    if (hidden <= 0) return y;
    return (y - dy * 2 / hidden).clamp(-1.0, 1.0);
  }
}
