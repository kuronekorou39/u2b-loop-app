import 'package:flutter/material.dart';

import '../../core/loop/region_range.dart';
import '../../core/theme/app_theme.dart';

/// AB 区間の行の下に出す、曲全体の中での区間の場所。
/// 波形があれば曲全体の小さな波形の上で区間だけ明るくし、無ければ（30 分を超える曲・
/// まだ作っていない曲）1 本の線の上で区間だけ色を付ける
class RegionRangeStrip extends StatelessWidget {
  const RegionRangeStrip({
    super.key,
    required this.fraction,
    required this.waveform,
    required this.highlighted,
  });

  final ({double start, double end}) fraction;

  /// 曲全体の波形（0〜1）。null・空なら線だけ
  final List<double>? waveform;

  /// 選んでいる区間（緑で出す）
  final bool highlighted;

  static const height = 14.0;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _RangePainter(
          fraction: fraction,
          waveform: waveform,
          lit: highlighted
              ? AppTheme.accentGreen
              : AppTheme.ink(brightness).withValues(alpha: 0.75),
          dim: AppTheme.ink(brightness).withValues(alpha: 0.18),
        ),
      ),
    );
  }
}

class _RangePainter extends CustomPainter {
  _RangePainter({
    required this.fraction,
    required this.waveform,
    required this.lit,
    required this.dim,
  });

  final ({double start, double end}) fraction;
  final List<double>? waveform;
  final Color lit;
  final Color dim;

  /// 棒 1 本ぶんの幅（棒 + 隙間）
  static const _barPitch = 3.0;
  static const _barWidth = 2.0;

  /// 明るい部分の幅の下限（長い曲の短い区間でも見える）
  static const _minLitWidth = 4.0;

  /// 波形が無いときの線の太さ
  static const _lineHeight = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final span =
        RegionRange.span(fraction, size.width, minWidth: _minLitWidth);
    final bars = RegionRange.thin(
        waveform ?? const [], (size.width / _barPitch).floor());
    final paint = Paint();
    if (bars.isEmpty) {
      final top = (size.height - _lineHeight) / 2;
      const radius = Radius.circular(_lineHeight / 2);
      canvas.drawRRect(
          RRect.fromLTRBR(0, top, size.width, top + _lineHeight, radius),
          paint..color = dim);
      canvas.drawRRect(
          RRect.fromLTRBR(
              span.left, top, span.right, top + _lineHeight, radius),
          paint..color = lit);
      return;
    }
    final pitch = size.width / bars.length;
    for (var i = 0; i < bars.length; i++) {
      final x = i * pitch;
      final center = x + _barWidth / 2;
      final h = (bars[i].clamp(0.0, 1.0) * size.height).clamp(1.5, size.height);
      paint.color = center >= span.left && center <= span.right ? lit : dim;
      canvas.drawRect(
          Rect.fromLTWH(x, (size.height - h) / 2, _barWidth, h), paint);
    }
  }

  @override
  bool shouldRepaint(_RangePainter old) =>
      old.fraction != fraction ||
      !identical(old.waveform, waveform) ||
      old.lit != lit ||
      old.dim != dim;
}
