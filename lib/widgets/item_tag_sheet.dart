import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/constants.dart';
import '../core/theme/app_theme.dart';
import '../models/loop_item.dart';
import '../models/tag.dart';
import '../providers/data_provider.dart';
import '../core/ui/app_dialogs.dart';
import '../core/ui/app_sheets.dart';

/// 個別アイテムのタグ編集シート（共有ウィジェット）。
/// 詳細・再生画面からは [show] で開く（タグの付け外しと新規作成の配線を 1 か所に）
class ItemTagSheet extends StatefulWidget {
  final List<Tag> tags;
  final LoopItem item;
  final void Function(String tagId, bool add) onToggle;
  final Future<Tag> Function(String name) onCreateAndAdd;

  const ItemTagSheet({
    super.key,
    required this.tags,
    required this.item,
    required this.onToggle,
    required this.onCreateAndAdd,
  });

  /// [item] のタグを編集するシートを開く。変更はその場で保存される
  static Future<void> show(BuildContext context, WidgetRef ref, LoopItem item) {
    final items = ref.read(loopItemsProvider.notifier);
    return AppSheets.show<void>(
      context,
      builder: (_) => ItemTagSheet(
        tags: ref.read(tagsProvider),
        item: item,
        onToggle: (tagId, add) => add
            ? items.addTagToItems([item.id], tagId)
            : items.removeTagFromItems([item.id], tagId),
        onCreateAndAdd: (name) async {
          final tag = await ref.read(tagsProvider.notifier).create(name);
          await items.addTagToItems([item.id], tag.id);
          return tag;
        },
      ),
    );
  }

  @override
  State<ItemTagSheet> createState() => _ItemTagSheetState();
}

class _ItemTagSheetState extends State<ItemTagSheet> {
  late Set<String> _activeTagIds;
  late List<Tag> _tags;

  @override
  void initState() {
    super.initState();
    _activeTagIds = Set.from(widget.item.tagIds);
    _tags = List.from(widget.tags);
  }

  void _toggle(String tagId) {
    setState(() {
      if (_activeTagIds.contains(tagId)) {
        _activeTagIds.remove(tagId);
        widget.onToggle(tagId, false);
      } else {
        _activeTagIds.add(tagId);
        widget.onToggle(tagId, true);
      }
    });
  }

  void _createNew() async {
    final name = await AppDialogs.prompt(context,
        title: context.l10n.newTag,
        hintText: context.l10n.tagName,
        confirmLabel: context.l10n.createAndAdd,
        maxLength: AppLimits.tagNameMaxLength);
    if (name != null) {
      final tag = await widget.onCreateAndAdd(name);
      setState(() {
        _tags.add(tag);
        _activeTagIds.add(tag.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl, vertical: AppSpacing.md),
              child: Text(context.l10n.selectTags, style: textTheme.titleMedium),
            ),
            const Divider(height: 1),
            if (_tags.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(context.l10n.tagsEmpty, style: textTheme.bodyMedium!
                    .copyWith(color: textTheme.bodySmall!.color)),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final tag in _tags)
                    CheckboxListTile(
                      title: Text(tag.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyLarge),
                      value: _activeTagIds.contains(tag.id),
                      onChanged: (_) => _toggle(tag.id),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl, vertical: AppSpacing.xs),
              child: OutlinedButton.icon(
                onPressed: _createNew,
                icon: const Icon(Icons.add, size: AppIconSizes.sm),
                label: Text(context.l10n.newTagAdd),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
