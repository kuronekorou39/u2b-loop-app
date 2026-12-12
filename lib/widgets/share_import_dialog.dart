import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/theme/app_theme.dart';
import '../models/playlist.dart';
import '../models/tag.dart';
import '../providers/data_provider.dart';
import '../providers/thumbnail_queue_provider.dart';
import '../services/share_service.dart';
import '../core/ui/app_snack_bar.dart';
import '../core/storage/app_boxes.dart';
import '../core/utils/id_generator.dart';

Future<void> showShareImportDialog(
    BuildContext context, WidgetRef ref, ShareData data) {
  return showDialog(
    context: context,
    builder: (ctx) => _ShareImportDialog(data: data, ref: ref),
  );
}

class _ShareImportDialog extends StatelessWidget {
  final ShareData data;
  final WidgetRef ref;

  const _ShareImportDialog({required this.data, required this.ref});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final youtubeCount =
        data.items.where((i) => i.videoId.isNotEmpty).length;
    final regionCount =
        data.items.fold<int>(0, (sum, i) => sum + i.regions.length);
    final tagNames =
        data.items.expand((i) => i.tags).toSet();

    return AlertDialog(
      // タグが多いと低い画面（横向き）に入らない
      scrollable: true,
      title: Text(context.l10n.shareReceived),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.name, style: textTheme.displaySmall),
          SizedBox(height: AppSpacing.lg),
          Text(context.l10n.songCount(youtubeCount), style: textTheme.bodyMedium),
          if (regionCount > 0)
            Text(context.l10n.abCount(regionCount),
                style: textTheme.bodyMedium!
                    .copyWith(color: textTheme.bodySmall!.color)),
          if (tagNames.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.xs,
                children: tagNames
                    .map((t) => Chip(
                          label: Text(t, style: textTheme.labelSmall),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            _import();
          },
          child: Text(context.l10n.import),
        ),
      ],
    );
  }

  void _import() async {
    final tagBox = AppBoxes.tags;
    final existingTags = tagBox.values.toList();

    // タグの名前→ID変換テーブルを作成
    final tagNameToId = <String, String>{};
    for (final name in data.items.expand((i) => i.tags).toSet()) {
      final existing =
          existingTags.where((t) => t.name == name).firstOrNull;
      if (existing != null) {
        tagNameToId[name] = existing.id;
      } else {
        final id = IdGenerator.next();
        final tag = Tag(id: id, name: name);
        await tagBox.put(id, tag);
        tagNameToId[name] = id;
      }
    }

    // Notifier経由で枠を一括追加
    final notifier = ref.read(loopItemsProvider.notifier);
    final itemIds = await notifier.importSharedItems(data.items, tagNameToId);

    // プレイリスト作成
    final plId = IdGenerator.next();
    final playlist = Playlist(
      id: plId,
      name: data.name,
      itemIds: itemIds,
    );
    await AppBoxes.playlists.put(plId, playlist);

    // UIを更新して完了通知
    ref.invalidate(playlistsProvider);
    ref.invalidate(tagsProvider);

    // このダイアログはもう閉じているので context は見ない（曲が多いと通知が出なくなる）
    AppToast.instance.show(
      AppSnackBar.success(
          L10n.current.imported(data.name, itemIds.length)),
    );

    // バックグラウンドで各アイテムのYouTube情報を順次取得し、サムネイルは取得係の列へ
    if (itemIds.isNotEmpty) {
      final queue = ref.read(thumbnailQueueProvider.notifier);
      notifier.fetchItemsInBackground(itemIds).then((_) => queue.enqueue(itemIds));
    }
  }
}
