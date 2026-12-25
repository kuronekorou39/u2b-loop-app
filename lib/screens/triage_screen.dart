import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/l10n.dart';
import '../core/theme/app_theme.dart';
import '../core/ui/app_dialogs.dart';
import '../models/loop_item.dart';
import '../models/tag.dart';
import '../providers/data_provider.dart';
import '../widgets/detail_split.dart';
import '../widgets/empty_hint.dart';
import '../widgets/glass_controls.dart';
import '../widgets/glass_panel.dart';
import '../widgets/glass_scaffold.dart';
import '../widgets/player/triage_stage.dart';

/// 未整理の曲（タグが無く「タグなしで OK」とも決めていない曲）を、流しながら 1 曲ずつ片付ける。
///
/// - タグをタップ = 付けて次の曲へ
/// - 2 つ以上付けたいときは最初のタグを長押し（付けて留まる）。1 つでも付いている間は、
///   タップは付け外しだけになり、「次」で進む（戻って直すときも同じ）
/// - 「次」だけ押した曲は未整理のまま残る
///
/// 曲の並びは開いたときに決める（片付けても番号がずれず、前の曲に戻れる）
class TriageScreen extends ConsumerStatefulWidget {
  const TriageScreen({super.key, this.stageBuilder});

  /// 映像と再生の操作。テストで差し替える（media_kit の Player を作らないため）
  final Widget Function(LoopItem item)? stageBuilder;

  @override
  ConsumerState<TriageScreen> createState() => _TriageScreenState();
}

class _TriageScreenState extends ConsumerState<TriageScreen> {
  late final List<String> _queue = [
    for (final i in ref.read(loopItemsProvider))
      if (i.isUnsorted) i.id,
  ];
  int _index = 0;

  /// 縦と横で置き場所が変わっても、再生を続けるため
  final _stageKey = GlobalKey();

  LoopItemsNotifier get _items => ref.read(loopItemsProvider.notifier);

  void _go(int step) =>
      setState(() => _index = (_index + step).clamp(0, _queue.length));

  Future<void> _tapTag(LoopItem item, Tag tag) async {
    if (item.tagIds.isEmpty) {
      await _items.addTagToItems([item.id], tag.id);
      if (mounted) _go(1);
    } else {
      await _toggleTag(item, tag);
    }
  }

  Future<void> _toggleTag(LoopItem item, Tag tag) =>
      item.tagIds.contains(tag.id)
          ? _items.removeTagFromItems([item.id], tag.id)
          : _items.addTagToItems([item.id], tag.id);

  Future<void> _createTag(LoopItem item) async {
    final name = await AppDialogs.prompt(context,
        title: context.l10n.newTag,
        hintText: context.l10n.tagName,
        confirmLabel: context.l10n.createAndAdd,
        maxLength: AppLimits.tagNameMaxLength);
    if (name == null || !mounted) return;
    final tag = await ref.read(tagsProvider.notifier).create(name);
    await _tapTag(item, tag);
  }

  Future<void> _untaggedOk(LoopItem item) async {
    await _items.markUntaggedOk(item.id);
    if (mounted) _go(1);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(loopItemsProvider);
    final textTheme = Theme.of(context).textTheme;
    final id = _index < _queue.length ? _queue[_index] : null;
    final item = id == null ? null : items.where((i) => i.id == id).firstOrNull;
    return GlassScaffold(
      title: Text(context.l10n.unsorted, style: textTheme.titleMedium),
      actions: [
        if (item != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xl),
            child: Center(
              child: Text('${_index + 1} / ${_queue.length}',
                  style: textTheme.bodyMedium),
            ),
          ),
      ],
      bodyBuilder: (bodyContext) {
        final padding = MediaQuery.paddingOf(bodyContext);
        final viewPadding = MediaQuery.viewPaddingOf(bodyContext);
        final insets = EdgeInsets.fromLTRB(
            AppSpacing.lg + viewPadding.left,
            padding.top + AppSpacing.xs,
            AppSpacing.lg + viewPadding.right,
            padding.bottom + AppSpacing.xl);
        if (item == null) {
          final left = items.where((i) => i.isUnsorted).length;
          return Padding(
            padding: insets,
            child: Column(
              children: [
                Expanded(
                  child: EmptyHint(
                    icon: Icons.check_circle_outline,
                    title: context.l10n.unsortedDone,
                    subtitle: context.l10n.unsortedLeft(left),
                  ),
                ),
                if (_queue.isNotEmpty) _buttons(null),
              ],
            ),
          );
        }
        final stage = KeyedSubtree(
          key: _stageKey,
          child: widget.stageBuilder?.call(item) ?? TriageStage(item: item),
        );
        if (DetailSplit.of(MediaQuery.sizeOf(context))) {
          return Padding(
            padding: insets,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        stage,
                        const SizedBox(height: AppSpacing.sm),
                        _names(item, textTheme),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                Expanded(child: _tagsAndButtons(item)),
              ],
            ),
          );
        }
        return Padding(
          padding: insets,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              stage,
              const SizedBox(height: AppSpacing.md),
              _names(item, textTheme),
              const SizedBox(height: AppSpacing.lg),
              Expanded(child: _tagsAndButtons(item)),
            ],
          ),
        );
      },
    );
  }

  /// 曲名とチャンネル名（曲が替わっても下のタグが動かないよう、2 行ぶんの高さで固定）
  Widget _names(LoopItem item, TextTheme textTheme) {
    final title = textTheme.titleMedium!;
    final channel =
        textTheme.bodySmall!.copyWith(color: AppTheme.muted(context));
    double lines(TextStyle s, int n) =>
        MediaQuery.textScalerOf(context).scale(s.fontSize!) *
        (s.height ?? 1.4) *
        n;
    return SizedBox(
      height: lines(title, 2) + lines(channel, 1) + AppSpacing.xs,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Text(item.title,
                maxLines: 2, overflow: TextOverflow.ellipsis, style: title),
          ),
          Text(item.channel ?? '',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: channel),
        ],
      ),
    );
  }

  Widget _tagsAndButtons(LoopItem item) {
    final tags = ref.watch(tagsProvider);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final tag in tags)
                    _TagButton(
                      tag: tag,
                      active: item.tagIds.contains(tag.id),
                      onTap: () => _tapTag(item, tag),
                      onLongPress: () => _toggleTag(item, tag),
                    ),
                  GlassPill(
                    padding: _TagButton.padding,
                    onTap: () => _createTag(item),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: AppIconSizes.sm),
                        const SizedBox(width: AppSpacing.sm),
                        Text(context.l10n.newTag),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _buttons(item),
      ],
    );
  }

  /// 前の曲・タグなしで OK・次の曲。[item] が null（最後まで見た後）なら戻るだけ
  Widget _buttons(LoopItem? item) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded),
          iconSize: AppIconSizes.xl,
          tooltip: context.l10n.prevSong,
          onPressed: _index > 0 ? () => _go(-1) : null,
        ),
        const SizedBox(width: AppSpacing.md),
        if (item != null) ...[
          Expanded(
            child: OutlinedButton(
              onPressed:
                  item.tagIds.isEmpty ? () => _untaggedOk(item) : null,
              child: Text(context.l10n.untaggedOk,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: GreenButton(
              icon: Icons.skip_next_rounded,
              label: context.l10n.next,
              onPressed: () => _go(1),
            ),
          ),
        ],
      ],
    );
  }
}

/// 押しやすい大きさのタグ。付いているものは緑
class _TagButton extends StatelessWidget {
  const _TagButton({
    required this.tag,
    required this.active,
    required this.onTap,
    required this.onLongPress,
  });

  final Tag tag;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  static const padding = EdgeInsets.symmetric(
      horizontal: AppSpacing.xl, vertical: AppSpacing.lg);

  @override
  Widget build(BuildContext context) => Semantics(
        selected: active,
        child: GlassPill(
          active: active,
          padding: padding,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? Icons.check : Icons.label,
                  size: AppIconSizes.s,
                  color: active ? AppTheme.accentGreen : tag.color),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(tag.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      );
}
