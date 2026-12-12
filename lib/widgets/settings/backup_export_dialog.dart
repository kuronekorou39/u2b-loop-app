import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialogs.dart';

/// バックアップを書き出す前に、ファイルに入るものと入らないものを見せる。
/// 低い画面（横向きの電話）では 2 列に並べ、見出しとボタンを 1 行にする
class BackupExportDialog extends StatelessWidget {
  const BackupExportDialog({super.key});

  /// ファイルに入るもの（BackupService の書き出す項目を変えたら合わせる）
  static List<String> get savedLabels => [
    L10n.current.backupSongs,
    L10n.current.playlists,
    L10n.current.tags,
    L10n.current.backupRegions,
    L10n.current.backupMemo,
    L10n.current.sortPlayCount,
    L10n.current.backupAnalysis,
  ];

  /// ファイルに入らないもの
  static List<String> get notSavedLabels => [
    L10n.current.backupMedia,
    L10n.current.backupThumbs,
    L10n.current.waveform,
    L10n.current.appSettings,
  ];

  /// 書き出すなら true
  static Future<bool> show(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => const BackupExportDialog(),
      ) ==
      true;

  @override
  Widget build(BuildContext context) {
    final saved =
        _ContentList(title: context.l10n.backupIncluded, labels: savedLabels, included: true);
    final notSaved =
        _ContentList(title: context.l10n.backupExcluded, labels: notSavedLabels, included: false);
    return AppFormDialog(
      title: context.l10n.backupContents,
      content: AppFormDialog.compactIn(context)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: saved),
                const SizedBox(width: AppSpacing.xxl),
                Expanded(child: notSaved),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                saved,
                const SizedBox(height: AppSpacing.xl),
                notSaved,
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.l10n.exportVerb),
        ),
      ],
    );
  }
}

/// 見出しと、印の付いた項目の縦の並び
class _ContentList extends StatelessWidget {
  const _ContentList({
    required this.title,
    required this.labels,
    required this.included,
  });

  final String title;
  final List<String> labels;

  /// ファイルに入るもの（緑の ✓）か、入らないもの（灰色の ✕）か
  final bool included;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.muted(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium!.copyWith(
            fontWeight: FontWeight.bold,
            color: included ? theme.colorScheme.primary : muted,
          ),
        ),
        for (final label in labels)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  included ? Icons.check : Icons.close,
                  size: AppIconSizes.s,
                  color: included ? AppTheme.accentGreen : muted,
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium!
                        .copyWith(color: included ? null : muted),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
