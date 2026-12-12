import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/storage/app_boxes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/loop_item.dart';

/// 登録データの統計（設定 > デバッグ）
class StatsDialog {
  StatsDialog._();

  static Future<void> show(BuildContext context) {
    final items = AppBoxes.loopItems.values.toList();
    final totalPlayCount = items.fold<int>(0, (sum, i) => sum + i.playCount);
    final totalRegions = items.fold<int>(0, (sum, i) => sum + i.regions.length);
    final youtubeCount = items.where((i) => i.isYouTube).length;
    final localCount = items.where((i) => i.isLocal).length;

    LoopItem? mostPlayed;
    LoopItem? oldest;
    if (items.isNotEmpty) {
      mostPlayed = items.reduce((a, b) => a.playCount >= b.playCount ? a : b);
      oldest = items.reduce((a, b) => a.createdAt.isBefore(b.createdAt) ? a : b);
    }

    // 総再生時間の推定（再生カウント × 平均3分）
    final estimatedMinutes = totalPlayCount * 3;

    return showDialog<void>(
      context: context,
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        Widget line(String label, String value) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.labelSmall),
                  Text(value, style: textTheme.bodyMedium),
                ],
              ),
            );
        return AlertDialog(
          title: Text(context.l10n.stats, style: textTheme.titleMedium),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(context.l10n.statsSongs,
                    context.l10n.statsSongsValue(items.length, youtubeCount, localCount)),
                line(context.l10n.playlists, context.l10n.countUnit(AppBoxes.playlists.length)),
                line(context.l10n.tags, context.l10n.countUnit(AppBoxes.tags.length)),
                line(context.l10n.abRegions, context.l10n.countUnit(totalRegions)),
                line(context.l10n.statsPlays, context.l10n.timesUnit(totalPlayCount)),
                line(context.l10n.statsTime,
                    context.l10n.etaHours(estimatedMinutes ~/ 60, estimatedMinutes % 60)),
                if (mostPlayed != null && mostPlayed.playCount > 0)
                  line(context.l10n.statsMost,
                      context.l10n.statsMostValue(mostPlayed.title, mostPlayed.playCount)),
                if (oldest != null)
                  line(context.l10n.statsOldest,
                      '${oldest.createdAt.year}/${oldest.createdAt.month}/${oldest.createdAt.day}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.close),
            ),
          ],
        );
      },
    );
  }
}
