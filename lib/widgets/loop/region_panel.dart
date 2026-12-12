import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/loop/region_range.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import '../../models/loop_region.dart';
import '../glass_panel.dart';
import '../player/player_shell.dart';
import 'region_range_strip.dart';

/// 開閉できる AB 区間の一覧（動画の上に重ねるガラス板）。再生画面（単体）と AB 編集画面で共用。
///
/// 見出しに件数と「追加」。行は（[showAll] なら）「全体」と各区間。
/// 行のタップで切替、⋮ または長押しでリネーム・削除のメニュー。
class RegionPanel extends StatelessWidget {
  const RegionPanel({
    super.key,
    required this.regions,
    required this.selectedIndex,
    required this.onSelect,
    required this.onMenu,
    required this.onAdd,
    this.onClose,
    this.showAll = false,
    this.onSelectAll,
    this.chainOn = false,
    this.onToggleChain,
    this.onAddMenu,
    this.durationMs,
    this.waveform,
  });

  /// 曲の長さ。分かれば、各行に区間が曲のどこにあるかを出す
  final int? durationMs;

  /// 曲全体の波形（0〜1）。あれば行の場所の表示を波形にする（無ければ線）
  final List<double>? waveform;

  /// 追加のしかたが複数あるとき（チャプターの取り込み）。渡すと「追加」は [onAdd] の代わりに
  /// これを呼ぶ。[anchor] はピルの context（メニューをピルの脇に出す）
  final void Function(BuildContext anchor)? onAddMenu;

  final List<LoopRegion> regions;

  /// 選択中の区間。-1 は「全体」
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  /// 行の ⋮・長押し。[anchor] は行の context（メニューを行の脇に出す）
  final void Function(int index, BuildContext anchor) onMenu;

  /// null なら上限（追加できない）
  final VoidCallback? onAdd;

  /// 見出しの ▾。null なら出さない（開閉はコントローラーのピルで行う）
  final VoidCallback? onClose;

  /// 先頭に「全体」の行を出す（再生画面）
  final bool showAll;
  final VoidCallback? onSelectAll;

  /// 区間の連続再生中か
  final bool chainOn;

  /// 連続再生の切り替え。null なら押せない（使える区間が 2 つ未満）
  final VoidCallback? onToggleChain;

  static String timeText(LoopRegion r) {
    if (r.pointAMs == null && r.pointBMs == null) return L10n.current.notSet;
    final a = TimeUtils.formatShortMs(r.pointAMs);
    final b = TimeUtils.formatShortMs(r.pointBMs);
    if (r.pointAMs == null || r.pointBMs == null) return '$a - $b';
    final sec = (r.pointBMs! - r.pointAMs!).abs() / 1000;
    return '$a - $b (${sec.toStringAsFixed(1)}s)';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dim = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);
    return GlassPanel(
      margin: const EdgeInsets.fromLTRB(
          PlayerShell.margin, 0, PlayerShell.margin, AppSpacing.lg),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      // 動画の上に乗るので暗い地を敷き、ぼかしは使わない（動画の上は重い）
      blur: false,
      scrim: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.95),
      child: Column(
        children: [
          // 見出しはトラック一覧と同じ余白。「追加」は板の上のピル
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm,
                onClose != null ? AppSpacing.sm : AppSpacing.lg, AppSpacing.sm),
            child: Row(
              children: [
                Text(context.l10n.abRegionsTitle, style: textTheme.titleSmall),
                const SizedBox(width: AppSpacing.md),
                Text(context.l10n.itemsCount(regions.length), style: textTheme.labelSmall),
                const Spacer(),
                GlassPill(
                  onTap: onToggleChain,
                  active: chainOn,
                  tooltip: context.l10n.chainRegions,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md + 2, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.playlist_play,
                          size: AppIconSizes.s,
                          color: onToggleChain == null
                              ? dim
                              : chainOn
                                  ? AppTheme.accentGreen
                                  : null),
                      const SizedBox(width: AppSpacing.xs),
                      Text(context.l10n.chainShort,
                          style: textTheme.labelMedium?.copyWith(
                              color: onToggleChain == null
                                  ? dim
                                  : chainOn
                                      ? AppTheme.accentGreen
                                      : null)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Builder(
                  builder: (pill) => GlassPill(
                    onTap: onAdd != null && onAddMenu != null
                        ? () => onAddMenu!(pill)
                        : onAdd,
                    tooltip: onAdd != null ? context.l10n.regionAdd : context.l10n.regionLimit,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md + 2, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add,
                            size: AppIconSizes.s,
                            color: onAdd != null ? AppTheme.accentGreen : dim),
                        const SizedBox(width: AppSpacing.xs),
                        Text(onAdd != null ? context.l10n.add : context.l10n.limit,
                            style: textTheme.labelMedium?.copyWith(
                                color: onAdd != null ? null : dim)),
                      ],
                    ),
                  ),
                ),
                if (onClose != null)
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down),
                    onPressed: onClose,
                    tooltip: context.l10n.listClose,
                  ),
              ],
            ),
          ),
          Expanded(
            // 区間は 100 件まであるので、見えている行だけ作る
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              itemCount: regions.length + (showAll ? 1 : 0),
              itemBuilder: (_, index) {
                if (showAll && index == 0) {
                  return _RegionRow(
                    name: context.l10n.wholeSong,
                    time: '',
                    isCurrent: selectedIndex == -1,
                    icon: Icons.all_inclusive,
                    onTap: onSelectAll ?? () {},
                  );
                }
                final i = index - (showAll ? 1 : 0);
                return Builder(
                  builder: (row) => _RegionRow(
                    name: regions[i].name,
                    time: timeText(regions[i]),
                    isCurrent: i == selectedIndex,
                    icon: Icons.repeat,
                    range: RegionRange.fraction(
                        aMs: regions[i].pointAMs,
                        bMs: regions[i].pointBMs,
                        durationMs: durationMs),
                    waveform: waveform,
                    onTap: () => onSelect(i),
                    onMenu: () => onMenu(i, row),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RegionRow extends StatelessWidget {
  const _RegionRow({
    required this.name,
    required this.time,
    required this.isCurrent,
    required this.icon,
    required this.onTap,
    this.onMenu,
    this.range,
    this.waveform,
  });

  /// 曲の中での区間の範囲（割合）。null なら出さない
  final ({double start, double end})? range;
  final List<double>? waveform;

  final String name;
  final String time;
  final bool isCurrent;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final dim = onSurface.withValues(alpha: 0.5);
    return InkWell(
      onTap: onTap,
      onLongPress: onMenu,
      child: Container(
        decoration: BoxDecoration(
          color: isCurrent ? AppTheme.accentGreen.withValues(alpha: 0.12) : null,
          border: Border(
            top: BorderSide(color: onSurface.withValues(alpha: 0.06)),
          ),
        ),
        padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md + 2,
            onMenu == null ? AppSpacing.xl : AppSpacing.xs, AppSpacing.md + 2),
        child: Row(
          children: [
            Icon(icon,
                size: AppIconSizes.sm,
                color: isCurrent ? AppTheme.accentGreen : dim),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium!.copyWith(
                            fontSize: 14,
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.w500,
                            color: isCurrent ? AppTheme.accentGreen : null,
                          ),
                        ),
                      ),
                      Text(
                        time,
                        style: textTheme.labelSmall!.copyWith(
                            fontFeatures: const [FontFeature('tnum')]),
                      ),
                    ],
                  ),
                  // 曲全体の中で、この区間がどこからどこまでか
                  if (range != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: RegionRangeStrip(
                        fraction: range!,
                        waveform: waveform,
                        highlighted: isCurrent,
                      ),
                    ),
                ],
              ),
            ),
            if (onMenu != null)
              IconButton(
                icon: Icon(Icons.more_vert, size: AppIconSizes.sm, color: dim),
                onPressed: onMenu,
                tooltip: context.l10n.renameDelete,
                visualDensity: VisualDensity.compact,
              )
            else
              const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
