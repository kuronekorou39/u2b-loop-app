import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import '../../models/loop_item.dart';
import '../../models/tag.dart';
import '../../widgets/now_playing_mark.dart';
import '../../widgets/selection_mark.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/item_thumbnail.dart';
import '../../widgets/tag_chip.dart';
import 'home_parts.dart';
import '../../core/utils/rate_label.dart';

/// 曲一覧の表示モード: リスト / 曲名（曲名を 3 行まで出すリスト）/ グリッド大 / グリッド小（列数は幅で決まる）。
/// 候補が 4 つなので、AppBar では押して回すのではなくプルダウンで選ぶ
enum ItemViewMode {
  /// 曲名を 3 行まで + 情報 + タグ（保存名は旧「曲名」のまま）
  titles(Icons.view_list),

  /// 曲名 1 行だけ（情報もタグも出さず、たくさん並べる）
  list(Icons.view_headline),
  grid2(Icons.grid_view),
  grid4(Icons.apps);

  const ItemViewMode(this.icon);

  /// AppBar のボタン・プルダウンに出すアイコン
  final IconData icon;
  String get label => switch (this) {
        titles => L10n.current.viewListLarge,
        list => L10n.current.viewListSmall,
        grid2 => L10n.current.viewGridLarge,
        grid4 => L10n.current.viewGridSmall,
      };

  /// 保存した名前から戻す（知らない値なら 2 列）
  static ItemViewMode fromName(String? name) =>
      values.where((m) => m.name == name).firstOrNull ?? grid2;
}

/// ホームの曲一覧（リスト / グリッド）。選択状態と操作はコールバックで親（ListScreen）へ
class ItemCollectionView extends StatelessWidget {
  const ItemCollectionView({
    super.key,
    required this.items,
    required this.tags,
    required this.viewMode,
    required this.selectedIds,
    required this.selecting,
    required this.onOpen,
    required this.onLongPress,
    required this.onToggleSelect,
    required this.onMenu,
  });

  final List<LoopItem> items;
  final List<Tag> tags;
  final ItemViewMode viewMode;
  final Set<String> selectedIds;

  /// 複数選択中（チェックの枠を出す）
  final bool selecting;

  /// タップ。[anchor] は行・カードの context（取得に失敗した曲はそこにメニューを出す）
  final void Function(LoopItem item, BuildContext anchor) onOpen;
  final ValueChanged<LoopItem> onLongPress;
  final ValueChanged<LoopItem> onToggleSelect;

  /// 行の ⋮。[anchor] は行の context（メニューを行の脇に出す）
  final void Function(LoopItem item, BuildContext anchor) onMenu;

  @override
  Widget build(BuildContext context) {
    return switch (viewMode) {
      // 同じサウンドトラックの曲などサムネで見分けにくいときに、曲名を長く出す
      ItemViewMode.titles => _buildList(context, titleLines: 3, detailed: true),
      ItemViewMode.list => _buildList(context, titleLines: 1, detailed: false),
      // サムネ + 曲名 + 情報 + タグが収まる高さ（ガラス面の余白ぶん縦長）
      ItemViewMode.grid2 =>
        _buildGrid(context, maxExtent: 220, ratio: 16 / 15.5, compact: false),
      ItemViewMode.grid4 =>
        _buildGrid(context, maxExtent: 120, ratio: 16 / 11, compact: true),
    };
  }

  // === Grid ===

  Widget _buildGrid(BuildContext context,
      {required double maxExtent, required double ratio, required bool compact}) {
    final bottomPad = MediaQuery.of(context).viewPadding.bottom;
    // 幅に応じて列数を自動算出（横画面・タブレットで列が増える）
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, 80 + bottomPad),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: maxExtent,
        childAspectRatio: ratio,
        crossAxisSpacing: compact ? AppSpacing.sm : AppSpacing.md + 2,
        mainAxisSpacing: compact ? AppSpacing.sm : AppSpacing.md + 2,
      ),
      itemCount: items.length,
      // メニューをカードの脇に出すので、カードの context を取る
      itemBuilder: (context, i) => SelectionDim(
        selecting: selecting,
        selected: selectedIds.contains(items[i].id),
        child: Builder(
            builder: (card) => _buildCard(card, items[i], compact: compact)),
      ),
    );
  }

  /// グリッドのカード（ガラス面）。サムネ・曲名・区間/メモ・タグ。
  /// 選択中は緑の薄い面 + チェック
  Widget _buildCard(BuildContext context, LoopItem item,
      {required bool compact}) {
    final selected = selectedIds.contains(item.id);
    final pad = compact ? 3.0 : AppSpacing.md;
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 6 : 10),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ItemThumbnail(
                item: item,
                heroTag: 'thumb_${item.id}',
                iconSize: compact ? AppIconSizes.s : null),
            NowPlayingMark(itemId: item.id, size: compact ? 14 : 20),
            // 再生できない曲（年齢制限など）
            if (item.isUnplayable)
              Positioned(
                top: 3,
                right: 3,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: Icon(Icons.block,
                      size: compact ? 12 : 16, color: Colors.orange),
                ),
              ),
            // 字幕バッジ
            if (item.hasSubtitles == true)
              Positioned(
                left: 4,
                bottom: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: AppRadius.borderXs,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.subtitles, size: 12, color: Colors.white70),
                      SizedBox(width: 2),
                      Text('CC',
                          style: TextStyle(fontSize: 11, color: Colors.white70)),
                    ],
                  ),
                ),
              ),
            // オフライン保存バッジ
            if (item.isCached)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.9),
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: const Icon(Icons.offline_pin,
                      size: 11, color: AppTheme.darkBackground),
                ),
              ),
            if (item.isFetching || item.hasError) _StatusOverlay(item: item),
            if (selected)
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: const Icon(Icons.check,
                      size: AppIconSizes.xs, color: AppTheme.darkBackground),
                ),
              ),
            if (selecting && !selected)
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 2),
                  ),
                  width: 20,
                  height: 20,
                ),
              ),
          ],
        ),
      ),
    );

    return GlassSurface(
      radius: compact ? 10 : 16,
      padding: EdgeInsets.all(pad),
      tint: selected ? AppTheme.accentGreen.withValues(alpha: 0.15) : null,
      onTap: () => onOpen(item, context),
      onLongPress: () => onLongPress(item),
      child: compact
          ? thumb
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                thumb,
                const SizedBox(height: AppSpacing.sm),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (item.isReady)
                  if (cardInfoText(item) case final info?)
                    Text(
                      info,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                if (item.tagIds.isNotEmpty) ...[
                  const Spacer(),
                  _tagChips(item, tiny: true),
                ],
              ],
            ),
    );
  }

  /// カードの 2 行目: BPM・キー・区間数（無ければメモ）
  static String? cardInfoText(LoopItem item) {
    final withPoints = item.effectiveRegions.where((r) => r.hasPoints).length;
    final parts = <String>[
      ...item.musicInfoParts,
      if (withPoints > 0) L10n.current.regionsCount(withPoints),
    ];
    if (parts.isNotEmpty) return parts.join('  ·  ');
    if (item.memo != null && item.memo!.isNotEmpty) return item.memo;
    return null;
  }

  Widget _tagChips(LoopItem item, {bool tiny = false}) {
    final itemTags = tags.where((t) => item.tagIds.contains(t.id)).toList();
    if (itemTags.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: 2,
      children: [for (final t in itemTags) TagChip(tag: t, small: tiny)],
    );
  }

  // === List ===

  /// [detailed] が false なら曲名だけ（取得中・失敗・再生できないの知らせは出す）
  Widget _buildList(BuildContext context,
      {required int titleLines, required bool detailed}) {
    return HomeListSurface(
      child: ListView.builder(
        padding: HomeListSurface.listPadding,
        itemCount: items.length,
        // メニューを行の脇に出すので、行の context を取る
        itemBuilder: (context, i) => SelectionDim(
          selecting: selecting,
          selected: selectedIds.contains(items[i].id),
          child: Builder(
              builder: (row) => _buildTile(row, items[i],
                  titleLines: titleLines, detailed: detailed)),
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, LoopItem item,
      {required int titleLines, required bool detailed}) {
    final textTheme = Theme.of(context).textTheme;
    final selected = selectedIds.contains(item.id);
    return ListTile(
      selected: selected,
      leading: ClipRRect(
            borderRadius: AppRadius.borderXs,
            child: SizedBox(
              width: 64,
              height: 36,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ItemThumbnail(item: item, heroTag: 'thumb_${item.id}'),
                  NowPlayingMark(itemId: item.id, size: 14),
                  if (item.isFetching)
                    Container(
                      color: Colors.black54,
                      child: const Center(
                        child: SizedBox(
                          width: AppIconSizes.s,
                          height: AppIconSizes.s,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        ),
                      ),
                    ),
                  if (item.hasError)
                    Container(
                      color: Colors.black54,
                      child: const Icon(Icons.error_outline,
                          size: AppIconSizes.sm, color: Colors.orange),
                    ),
                  if (item.hasSubtitles == true)
                    const Positioned(
                      left: 2,
                      bottom: 2,
                      child: Icon(Icons.subtitles,
                          size: 10, color: Colors.white70),
                    ),
                  if (item.isCached)
                    const Positioned(
                      right: 2,
                      bottom: 2,
                      child: Icon(Icons.offline_pin,
                          size: 11, color: AppTheme.accentGreen),
                    ),
                ],
              ),
            ),
          ),
      title: Text(
        item.isFetching ? context.l10n.fetchingData : item.title,
        maxLines: titleLines,
        overflow: TextOverflow.ellipsis,
        style: item.isFetching
            ? textTheme.bodyLarge?.copyWith(color: AppTheme.muted(context))
            : textTheme.bodyLarge,
      ),
      subtitle: _buildSubtitle(context, item, detailed: detailed),
      // 選択の印は右端のメニューの場所に（メニューは隠すだけで場所は残す）
      trailing: SelectionTrailing(
        selecting: selecting,
        selected: selected,
        // ⋮ の上を長押ししても行の選択になるように
        child: ItemInnerButtons(
          child: IconButton(
            icon: const Icon(Icons.more_vert, size: AppIconSizes.md),
            tooltip: context.l10n.menu,
            onPressed: () => onMenu(item, context),
          ),
        ),
      ),
      onTap: () => onOpen(item, context),
      onLongPress: () => onLongPress(item),
    );
  }

  /// リストの 2 行目: 先頭区間の A–B・速度・再生回数・BPM/キー・メモ
  static String? regionInfoText(LoopItem item) {
    final regions = item.effectiveRegions;
    final first = regions.firstOrNull;
    if (first == null || !first.hasPoints) return null;

    final parts = <String>[];
    if (!first.isDefaultFirstName && regions.length > 1) parts.add(first.name);
    parts.add(
        'A ${TimeUtils.formatShortMs(first.pointAMs)} - B ${TimeUtils.formatShortMs(first.pointBMs)}');
    if (regions.length > 1) parts.add(L10n.current.othersCount(regions.length - 1));
    return parts.join('  ');
  }

  Widget? _buildSubtitle(BuildContext context, LoopItem item,
      {required bool detailed}) {
    final textTheme = Theme.of(context).textTheme;
    if (item.isFetching) {
      return Text(context.l10n.fetchingInfo,
          style: textTheme.labelSmall?.copyWith(color: AppTheme.muted(context)));
    }
    if (item.hasError) {
      return Text(context.l10n.fetchFailedTap,
          style: textTheme.labelSmall?.copyWith(color: Colors.orange.shade300));
    }
    if (item.isUnplayable) {
      return Text(context.l10n.unplayableWith(item.unplayableReason!),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(color: Colors.orange.shade300));
    }
    if (!detailed) return null;

    final info = <String>[
      ?regionInfoText(item),
      if (item.speed != 1.0) rateLabel(item.speed),
      if (item.playCount > 0) context.l10n.playCountShort(item.playCount),
      ...item.musicInfoParts,
      if (item.memo != null && item.memo!.isNotEmpty) item.memo!,
    ];
    final parts = <Widget>[
      if (info.isNotEmpty)
        Text(info.join('  |  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                textTheme.labelSmall?.copyWith(color: AppTheme.muted(context))),
      if (item.tagIds.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: _tagChips(item),
        ),
    ];
    if (parts.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: parts,
    );
  }
}

/// サムネの上に被せる「取得中」「取得失敗」
class _StatusOverlay extends StatelessWidget {
  const _StatusOverlay({required this.item});

  final LoopItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      color: Colors.black.withValues(alpha: 0.5),
      child: Center(
        child: item.isFetching
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: AppIconSizes.lg,
                    height: AppIconSizes.lg,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(context.l10n.fetching,
                      style: textTheme.labelSmall?.copyWith(color: Colors.white)),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.orange, size: AppIconSizes.xl),
                  const SizedBox(height: AppSpacing.xs),
                  Text(context.l10n.fetchFailed,
                      style: textTheme.labelSmall
                          ?.copyWith(color: Colors.orange.shade300)),
                ],
              ),
      ),
    );
  }
}
