import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/item_groups.dart';
import '../../models/loop_item.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/item_thumbnail.dart';
import '../../widgets/selection_mark.dart';

/// 曲一覧をチャンネルごとにまとめたときの見出し。タップで開け閉め、長押しで中の曲を全部選ぶ。
/// サムネは丸（四角い曲の行と形で見分ける）
class ChannelGroupHeader extends StatelessWidget {
  const ChannelGroupHeader({
    super.key,
    required this.group,
    required this.card,
    required this.open,
    required this.selecting,
    required this.selectedCount,
    required this.onToggle,
    required this.onSelect,
    required this.onMenu,
    this.note,
  });

  final ItemGroup group;

  /// グリッド表示のとき（まわりに面が無いので、見出しごとに面を敷く）
  final bool card;
  final bool open;
  final bool selecting;
  final int selectedCount;
  final VoidCallback onToggle;
  final VoidCallback onSelect;
  final ValueChanged<BuildContext> onMenu;
  final String? note;

  static const _thumbSize = 40.0;

  /// 見出しに出す曲: サムネのある曲のうち一番よく聴く曲
  static LoopItem? thumbItemOf(ItemGroup group) {
    LoopItem? best;
    for (final item in group.items) {
      if (item.thumbnailPath == null) continue;
      if (best == null || item.playCount > best.playCount) best = item;
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final count = group.items.length;
    final allSelected = selectedCount == count;
    final thumb =
        group.kind == ItemGroupKind.channel ? thumbItemOf(group) : null;
    final row = Builder(
      builder: (rowContext) => ListTile(
        // リストでは曲の行の ⋮ と縦にそろえる
        contentPadding: EdgeInsetsDirectional.only(
            start: AppSpacing.xl, end: card ? AppSpacing.xl : AppSpacing.xxl),
        leading: SizedBox.square(
          dimension: _thumbSize,
          child: ClipOval(
            child: thumb != null
                ? ItemThumbnail(item: thumb)
                : ColoredBox(
                    color: ItemThumbnail.placeholderColor(context),
                    child: Icon(
                      switch (group.kind) {
                        ItemGroupKind.channel => Icons.person_outline,
                        ItemGroupKind.singles => Icons.people_outline,
                        ItemGroupKind.unknown => Icons.question_mark,
                      },
                      size: AppIconSizes.md,
                      color: AppTheme.muted(context),
                    ),
                  ),
          ),
        ),
        title: Text(
          switch (group.kind) {
            ItemGroupKind.channel => group.name!,
            ItemGroupKind.singles => context.l10n.channelSingles,
            ItemGroupKind.unknown => context.l10n.channelUnknown,
          },
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: note == null
            ? null
            : Text(note!,
                style: textTheme.labelSmall
                    ?.copyWith(color: AppTheme.muted(context))),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selecting && selectedCount > 0
                  ? context.l10n.channelSelectedOf(selectedCount, count)
                  : context.l10n.songCount(count),
              style: textTheme.bodySmall?.copyWith(
                  color: selecting && selectedCount > 0
                      ? AppTheme.accentGreen
                      : null),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(open ? Icons.expand_less : Icons.expand_more,
                size: AppIconSizes.md,
                color: AppTheme.muted(context),
                semanticLabel:
                    open ? context.l10n.groupClose : context.l10n.groupOpen),
            // 選択中は ⋮ の場所が選択の印。印を押すとまとまりごと選ぶ・外す
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: selecting ? onSelect : null,
              child: SelectionTrailing(
                selecting: selecting,
                selected: allSelected,
                child: group.kind == ItemGroupKind.channel
                    ? ItemInnerButtons(
                        child: IconButton(
                          icon: const Icon(Icons.more_vert,
                              size: AppIconSizes.md),
                          tooltip: context.l10n.menu,
                          onPressed: () => onMenu(rowContext),
                        ),
                      )
                    : const SizedBox.square(
                        dimension: kMinInteractiveDimension),
              ),
            ),
          ],
        ),
        onTap: onToggle,
        onLongPress: onSelect,
      ),
    );
    if (!card) return row;
    return GlassSurface(
      radius: 14,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: row),
    );
  }
}
