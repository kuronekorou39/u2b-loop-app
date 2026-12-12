import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_errors.dart';
import '../../models/tag.dart';
import '../../services/playlist_service.dart';
import '../../widgets/item_thumbnail.dart';

/// 取り込む曲に付けるタグ。[existingId] = 今あるタグ、[createName] = この名前で作る、
/// どちらも null = 付けない（作るのは追加が決まってから。キャンセルでタグだけ残らないように）
typedef ImportTag = ({String? existingId, String? createName});

/// [showPlaylistImportDialog] で決まったこと
sealed class PlaylistImportChoice {
  const PlaylistImportChoice();
}

/// URL の動画 1 本だけを追加する
class ImportSingleVideo extends PlaylistImportChoice {
  const ImportSingleVideo();
}

/// プレイリストの曲を追加する
class ImportPlaylistVideos extends PlaylistImportChoice {
  const ImportPlaylistVideos({
    required this.title,
    required this.videos,
    required this.allVideos,
    required this.duplicateIds,
    required this.tag,
    required this.select,
  });

  final String title;

  /// 追加する曲（[select] のときは使わない）
  final List<PlaylistVideoInfo> videos;
  final List<PlaylistVideoInfo> allVideos;
  final Set<String> duplicateIds;
  final ImportTag tag;

  /// 追加する曲を、このあと 1 曲ずつ選ぶ
  final bool select;
}

/// プレイリストを読み込む関数（テストで差し替える）
typedef PlaylistFetcher = Future<PlaylistData> Function({
  bool Function()? isCancelled,
  void Function(int count)? onProgress,
});

/// YouTube のプレイリストの取り込みを 1 枚で決める。
///
/// 開くとすぐ読み込みを始め、名前・曲数・登録済みの数を出す。決めるのは
/// 追加する曲（新規のみ / すべて / 選ぶ）と付けるタグ。URL が動画も指していれば
/// （[videoId]）、「この動画だけ」も同じ場所で選べる（サムネと曲名を並べて見せる）。
/// 以前は「どちらを追加しますか」→ 進捗 → 重複の確認 → タグ、と 4 枚に分かれていた
Future<PlaylistImportChoice?> showPlaylistImportDialog(
  BuildContext context, {
  required PlaylistFetcher fetch,
  required bool isMix,
  String? videoId,
  required Set<String> existingVideoIds,
  required List<Tag> tags,
}) =>
    showDialog<PlaylistImportChoice>(
      context: context,
      builder: (_) => _PlaylistImportDialog(
        fetch: fetch,
        isMix: isMix,
        videoId: videoId,
        existingVideoIds: existingVideoIds,
        tags: tags,
      ),
    );

enum _Target { playlist, video }

enum _Range { newOnly, all, select }

enum _TagMode { named, picked, none }

class _PlaylistImportDialog extends StatefulWidget {
  const _PlaylistImportDialog({
    required this.fetch,
    required this.isMix,
    required this.videoId,
    required this.existingVideoIds,
    required this.tags,
  });

  final PlaylistFetcher fetch;
  final bool isMix;
  final String? videoId;
  final Set<String> existingVideoIds;
  final List<Tag> tags;

  @override
  State<_PlaylistImportDialog> createState() => _PlaylistImportDialogState();
}

class _PlaylistImportDialogState extends State<_PlaylistImportDialog> {
  bool _closed = false;
  int _loadedCount = 0;
  PlaylistData? _data;
  String? _error;

  /// 動画も指す URL では、どちらを足すかを選ぶまで決めない
  late _Target? _target = widget.videoId == null ? _Target.playlist : null;
  _Range? _range;
  _TagMode _tagMode = _TagMode.named;
  Tag? _pickedTag;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await widget.fetch(
        isCancelled: () => _closed,
        onProgress: (count) {
          if (mounted) setState(() => _loadedCount = count);
        },
      );
      if (!mounted) return;
      setState(() {
        if (data.videos.isEmpty) {
          _error = widget.isMix
              ? context.l10n.importMixFailed
              : context.l10n.importEmpty;
        } else {
          _data = data;
          _range = _newVideos.isNotEmpty ? _Range.newOnly : null;
          if (_duplicates.isEmpty) _range = _Range.all;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = context.l10n.importFailed(AppErrors.describe(e)));
      }
    }
  }

  List<PlaylistVideoInfo> get _videos => _data?.videos ?? const [];
  List<PlaylistVideoInfo> get _duplicates => _videos
      .where((v) => widget.existingVideoIds.contains(v.id))
      .toList();
  List<PlaylistVideoInfo> get _newVideos => _videos
      .where((v) => !widget.existingVideoIds.contains(v.id))
      .toList();

  String get _title =>
      (_data?.title.isNotEmpty ?? false) ? _data!.title : L10n.current.playlist;

  /// プレイリスト名のタグ（タグ名の上限より長い名前は切る）
  String get _tagName => AppLimits.clip(_title, AppLimits.tagNameMaxLength);
  Tag? get _sameNameTag =>
      widget.tags.where((t) => t.name == _tagName).firstOrNull;

  ImportTag get _tag => switch (_tagMode) {
        _TagMode.none => (existingId: null, createName: null),
        _TagMode.picked => (existingId: _pickedTag?.id, createName: null),
        _TagMode.named => _sameNameTag != null
            ? (existingId: _sameNameTag!.id, createName: null)
            : (existingId: null, createName: _tagName),
      };

  Future<void> _pickTag() async {
    final picked = await _showTagPicker(context, widget.tags);
    if (picked == null || !mounted) return;
    setState(() {
      _pickedTag = picked;
      _tagMode = _TagMode.picked;
    });
  }

  void _submit() {
    if (_target == _Target.video) {
      Navigator.pop(context, const ImportSingleVideo());
      return;
    }
    final range = _range;
    if (_data == null || range == null) return;
    Navigator.pop(
      context,
      ImportPlaylistVideos(
        title: _title,
        videos: range == _Range.newOnly ? _newVideos : _videos,
        allVideos: _videos,
        duplicateIds: _duplicates.map((v) => v.id).toSet(),
        tag: _tag,
        select: range == _Range.select,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = AppTheme.muted(context);
    final videoId = widget.videoId;
    final onPlaylist = _target == _Target.playlist;
    final ready = _data != null;

    final String? submitLabel = switch (_target) {
      null => null,
      _Target.video => context.l10n.add,
      _Target.playlist => !ready || _range == null
          ? null
          : switch (_range!) {
              _Range.select => context.l10n.pickSongs,
              _Range.newOnly => context.l10n.addSongs(_newVideos.length),
              _Range.all => context.l10n.addSongs(_videos.length),
            },
    };

    // プレイリストの曲数の行
    final Widget countLine;
    if (_error != null) {
      countLine = Text(_error!,
          style: text.bodySmall?.copyWith(color: AppTheme.accentRed));
    } else if (!ready) {
      countLine = Row(
        children: [
          const SizedBox(
            width: AppIconSizes.xs,
            height: AppIconSizes.xs,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(_loadedCount > 0 ? context.l10n.loadingCount(_loadedCount) : context.l10n.loading,
              style: text.bodySmall?.copyWith(color: muted)),
        ],
      );
    } else {
      countLine = Text(
        _duplicates.isEmpty
            ? context.l10n.songCount(_videos.length)
            : context.l10n.songCountDup(_videos.length, _duplicates.length),
        style: text.bodySmall?.copyWith(color: muted),
      );
    }

    // URL の動画の曲名は、プレイリストの中身から分かる（読み込みが済んでから）
    final videoTitle =
        _videos.where((v) => v.id == videoId).firstOrNull?.title ?? '';

    return AlertDialog(
      title: Text(videoId == null ? context.l10n.importPlaylist : context.l10n.importWhat),
      scrollable: true,
      contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TargetCard(
              key: const ValueKey('importTargetPlaylist'),
              // 動画を指さない URL では選ぶものが無いので、印を出さない
              selected: videoId == null ? null : onPlaylist,
              onTap: videoId == null
                  ? null
                  : () => setState(() => _target = _Target.playlist),
              thumbVideoId: _videos.firstOrNull?.id,
              icon: Icons.playlist_play,
              caption: videoId == null ? null : context.l10n.importWhole,
              title: ready ? _title : null,
              below: countLine,
            ),
            if (videoId != null) ...[
              const SizedBox(height: AppSpacing.md),
              _TargetCard(
                key: const ValueKey('importTargetVideo'),
                selected: _target == _Target.video,
                onTap: () => setState(() => _target = _Target.video),
                thumbVideoId: videoId,
                icon: Icons.play_circle_outline,
                caption: context.l10n.importVideoOnly,
                title: videoTitle.isEmpty ? null : videoTitle,
              ),
            ],
            if (onPlaylist && ready) ...[
              const SizedBox(height: AppSpacing.xl),
              _Label(context.l10n.importSongs),
              Wrap(
                spacing: AppSpacing.md,
                children: [
                  if (_duplicates.isNotEmpty && _newVideos.isNotEmpty)
                    _Choice(
                      label: context.l10n.importNewOnly(_newVideos.length),
                      selected: _range == _Range.newOnly,
                      onTap: () => setState(() => _range = _Range.newOnly),
                    ),
                  _Choice(
                    label: context.l10n.importAll(_videos.length),
                    selected: _range == _Range.all,
                    onTap: () => setState(() => _range = _Range.all),
                  ),
                  _Choice(
                    label: context.l10n.pickEllipsis,
                    selected: _range == _Range.select,
                    onTap: () => setState(() => _range = _Range.select),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _Label(context.l10n.tag),
              Wrap(
                spacing: AppSpacing.md,
                children: [
                  _Choice(
                    icon: _sameNameTag == null
                        ? Icons.new_label_outlined
                        : Icons.label,
                    label: _tagName,
                    selected: _tagMode == _TagMode.named,
                    onTap: () => setState(() => _tagMode = _TagMode.named),
                  ),
                  if (widget.tags.isNotEmpty)
                    _Choice(
                      key: const ValueKey('importTagPick'),
                      icon: _tagMode == _TagMode.picked ? Icons.label : null,
                      label: _tagMode == _TagMode.picked
                          ? _pickedTag!.name
                          : context.l10n.otherTag,
                      selected: _tagMode == _TagMode.picked,
                      onTap: _pickTag,
                    ),
                  _Choice(
                    label: context.l10n.noTag,
                    selected: _tagMode == _TagMode.none,
                    onTap: () => setState(() => _tagMode = _TagMode.none),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('importSubmit'),
          onPressed: submitLabel == null ? null : _submit,
          child: Text(submitLabel ?? context.l10n.add),
        ),
      ],
    );
  }
}

/// 小見出し（選択肢の群の上）
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: AppTheme.muted(context))),
      );
}

/// 追加するもの 1 つぶんの札: サムネ + 種類（小さく）+ 名前（大きく）。
/// [selected] が null なら選ぶ印を出さない（選択肢が 1 つだけのとき）
class _TargetCard extends StatelessWidget {
  const _TargetCard({
    super.key,
    required this.selected,
    required this.onTap,
    required this.thumbVideoId,
    required this.icon,
    required this.caption,
    required this.title,
    this.below,
  });

  final bool? selected;
  final VoidCallback? onTap;
  final String? thumbVideoId;
  final IconData icon;
  final String? caption;
  final String? title;
  final Widget? below;

  static const _thumbWidth = 96.0;
  static const _thumbHeight = 54.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final on = selected ?? false;
    final placeholder = Container(
      color: ItemThumbnail.placeholderColor(context),
      child: Icon(icon, color: AppTheme.muted(context), size: AppIconSizes.lg),
    );
    final body = Padding(
      padding: EdgeInsets.all(selected == null ? 0 : AppSpacing.md),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.borderSm,
            child: SizedBox(
              width: _thumbWidth,
              height: _thumbHeight,
              child: thumbVideoId == null
                  ? placeholder
                  : Image.network(
                      'https://i.ytimg.com/vi/$thumbVideoId/mqdefault.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (caption != null)
                  Text(caption!,
                      style: text.labelSmall?.copyWith(
                          color: on
                              ? AppTheme.accentGreen
                              : AppTheme.muted(context),
                          fontWeight: FontWeight.w700)),
                if (title != null)
                  Text(title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                if (below != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: below!,
                  ),
              ],
            ),
          ),
          if (selected != null) ...[
            const SizedBox(width: AppSpacing.md),
            Icon(
              on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: AppIconSizes.md,
              color: on ? AppTheme.accentGreen : AppTheme.muted(context),
            ),
          ],
        ],
      ),
    );
    if (selected == null) return body;
    return Material(
      type: MaterialType.transparency,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.borderLg,
        side: BorderSide(
          color: on
              ? AppTheme.accentGreen
              : AppTheme.muted(context, alpha: 0.25),
          width: on ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: body),
    );
  }
}

/// 小さな選択肢（曲名やプレイリスト名より小さい字で）
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// 長いプレイリスト名のタグで行を押し広げない
  static const _maxLabelWidth = 180.0;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.accentGreen : AppTheme.muted(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Material(
        type: MaterialType.transparency,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected
                ? AppTheme.accentGreen
                : AppTheme.muted(context, alpha: 0.25),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppIconSizes.xs, color: color),
                  const SizedBox(width: AppSpacing.xs),
                ],
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxLabelWidth),
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: color,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 今あるタグから 1 つ選ぶ（縦に送れる一覧）
Future<Tag?> _showTagPicker(BuildContext context, List<Tag> tags) {
  return showDialog<Tag>(
    context: context,
    builder: (ctx) {
      final textTheme = Theme.of(ctx).textTheme;
      return AlertDialog(
        title: Text(context.l10n.pickTag),
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: tags.length,
            itemBuilder: (_, i) {
              final tag = tags[i];
              return ListTile(
                dense: true,
                leading: Icon(Icons.label,
                    color: tag.color, size: AppIconSizes.sm),
                title: Text(tag.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium),
                onTap: () => Navigator.pop(ctx, tag),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.back),
          ),
        ],
      );
    },
  );
}
