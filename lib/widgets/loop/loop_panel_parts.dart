import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import 'region_range_strip.dart';

/// AB区間リストの1行。名前と「A - B (長さ)」を表示し、選択中は強調する。
class RegionTile extends StatelessWidget {
  const RegionTile({
    super.key,
    required this.name,
    required this.isActive,
    required this.onTap,
    this.pointAMs,
    this.pointBMs,
    this.onLongPress,
    this.onMenu,
    this.range,
    this.waveform,
  });

  /// 曲全体の中での区間の場所（0〜1）。null なら出さない
  final ({double start, double end})? range;

  /// 曲全体の波形（[range] の下敷き。無ければ線だけ）
  final List<double>? waveform;

  final String name;
  final bool isActive;
  final VoidCallback onTap;
  final int? pointAMs;
  final int? pointBMs;
  final VoidCallback? onLongPress;

  /// 右端の ⋮（長押しと同じメニュー。入口が見えるように）
  final VoidCallback? onMenu;

  bool get _hasAnyPoint => pointAMs != null || pointBMs != null;

  String get _timeText {
    if (!_hasAnyPoint) return L10n.current.notSet;
    final a = TimeUtils.formatShortNullable(
        pointAMs != null ? Duration(milliseconds: pointAMs!) : null);
    final b = TimeUtils.formatShortNullable(
        pointBMs != null ? Duration(milliseconds: pointBMs!) : null);
    if (pointAMs == null || pointBMs == null) return '$a - $b';
    final durationSec = (pointBMs! - pointAMs!).abs() / 1000;
    return '$a - $b (${durationSec.toStringAsFixed(1)}s)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: AppRadius.borderSm,
      child: Container(
        padding:
            const EdgeInsets.symmetric(vertical: 5, horizontal: AppSpacing.xs),
        decoration: BoxDecoration(
          color:
              isActive ? theme.colorScheme.primary.withValues(alpha: 0.15) : null,
          borderRadius: AppRadius.borderSm,
          border: Border.all(
            color: isActive
                ? theme.colorScheme.primary.withValues(alpha: 0.5)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: textTheme.labelMedium!.copyWith(
                      fontWeight:
                          isActive ? FontWeight.bold : FontWeight.normal,
                      color: isActive ? theme.colorScheme.primary : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _timeText,
                    style: textTheme.labelSmall!.copyWith(
                      color: _hasAnyPoint
                          ? null
                          : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                  if (range != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: RegionRangeStrip(
                        fraction: range!,
                        waveform: waveform,
                        highlighted: isActive,
                      ),
                    ),
                ],
              ),
            ),
            if (onMenu != null)
              IconButton(
                icon: Icon(Icons.more_vert,
                    size: AppIconSizes.sm,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                tooltip: context.l10n.menu,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                onPressed: onMenu,
              ),
          ],
        ),
      ),
    );
  }
}

/// ループのGap（B点到達後にA点へ戻るまでの待ち時間）スライダー。0〜10秒。
class LoopGapSlider extends StatelessWidget {
  const LoopGapSlider({
    super.key,
    required this.gapSeconds,
    required this.onChanged,
  });

  final double gapSeconds;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Text('Gap:', style: textTheme.labelSmall),
          Expanded(
            child: SliderTheme(
              data: const SliderThemeData(
                trackHeight: 2,
                thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                value: gapSeconds,
                min: 0,
                max: 10,
                divisions: 20,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 30,
            child: Text('${gapSeconds.toStringAsFixed(1)}s',
                style: textTheme.labelSmall),
          ),
        ],
      ),
    );
  }
}

/// A点/B点の時刻表示。設定済みならタップでその位置へシークできる。
class LoopPointDisplay extends StatelessWidget {
  const LoopPointDisplay({
    super.key,
    required this.label,
    required this.color,
    required this.time,
    required this.onSeek,
  });

  final String label;
  final Color color;
  final Duration? time;

  /// 時刻タップ時のシーク処理（[time] が null のときは呼ばれない）
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final t = time;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            border: Border.all(color: color),
            borderRadius: AppRadius.borderSm,
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: textTheme.bodyMedium!
                  .copyWith(fontWeight: FontWeight.bold, color: color)),
        ),
        const SizedBox(width: AppSpacing.md),
        GestureDetector(
          onTap: t != null ? () => onSeek(t) : null,
          child: Text(
            TimeUtils.formatNullable(t),
            style: textTheme.bodyMedium!.copyWith(
              fontFamily: 'monospace',
              decoration: t != null ? TextDecoration.underline : null,
              decorationColor: color.withValues(alpha: 0.5),
            ),
          ),
        ),
      ],
    );
  }
}
