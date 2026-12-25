import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialogs.dart';
import '../../core/ui/app_snack_bar.dart';
import '../../core/utils/add_input.dart';
import '../../providers/data_provider.dart';
import '../../providers/thumbnail_queue_provider.dart';
import '../../services/local_media_import.dart';
import '../../services/playlist_service.dart';
import '../../services/share_service.dart';
import '../../widgets/share_import_dialog.dart';
import 'playlist_import_dialog.dart';
import 'playlist_video_select_page.dart';

/// ホームの「追加」から始まる取り込みの流れ。
///
/// URL の判定（[AddInput]）→ 動画 1 本 / プレイリスト全体 / 共有 URL / ローカルファイル。
/// プレイリストは 1 枚のダイアログ（[showPlaylistImportDialog]）で決めて一括追加。
/// 画面の状態は持たないので、呼ぶたびに作って使い捨てる
class YouTubeImportFlow {
  YouTubeImportFlow({required this.context, required this.ref});

  final BuildContext context;
  final WidgetRef ref;

  bool get _mounted => context.mounted;

  void _snack(AppToastMessage bar) {
    if (_mounted) AppToast.instance.show(bar);
  }

  // --- 追加ダイアログ ---

  void showAddDialog() {
    final urlController = TextEditingController();

    Future<void> doAdd(BuildContext dialogCtx) async {
      final input = AddInput.parse(urlController.text);
      switch (input) {
        case AddInputEmpty():
          return;
        case AddInputShare(:final url):
          Navigator.pop(dialogCtx);
          final data = ShareService.decode(url);
          if (data != null && _mounted) {
            showShareImportDialog(context, ref, data);
          } else {
            _snack(AppSnackBar.info(context.l10n.invalidShareUrl));
          }
        case AddInputPlaylist(:final playlistId):
          Navigator.pop(dialogCtx);
          importPlaylist(playlistId);
        case AddInputVideoInPlaylist(:final videoId, :final playlistId, :final url):
          Navigator.pop(dialogCtx);
          importPlaylist(playlistId, videoId: videoId, videoUrl: url);
        case AddInputVideo(:final videoId, :final url):
          Navigator.pop(dialogCtx);
          _addVideo(videoId, url);
        case AddInputInvalid():
          _snack(AppSnackBar.info(context.l10n.invalidYoutubeUrl));
      }
    }

    showDialog(
      context: context,
      builder: (ctx) {
        // 低い画面（横向き）はキーボードの上に 1〜2 行ぶんしか残らないので、
        // URL 欄は 1 行から始めて、追加ボタンはその右、ローカルの選択はすぐ下
        final compact = AppFormDialog.compactIn(ctx);
        final urlField = TextField(
          controller: urlController,
          autofocus: true,
          maxLength: AppLimits.urlMaxLength,
          decoration: InputDecoration(
            hintText: context.l10n.urlHint,
            prefixIcon: Icon(Icons.link, size: AppIconSizes.sm),
            isDense: true,
            border: OutlineInputBorder(),
            counterText: '',
          ),
          style: Theme.of(ctx).textTheme.bodyMedium,
          maxLines: 3,
          minLines: compact ? 1 : 3,
          onSubmitted: (_) => doAdd(ctx),
        );
        final addButton = IconButton(
          onPressed: () => doAdd(ctx),
          icon: const Icon(Icons.play_circle_fill),
          iconSize: 40,
          color: Theme.of(ctx).colorScheme.primary,
          tooltip: context.l10n.add,
        );
        Widget localPick(IconData icon, String label, {bool fromPhotos = false}) =>
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                addLocalFile(fromPhotos: fromPhotos);
              },
              icon: Icon(icon, size: AppIconSizes.sm),
              label: Text(label),
            );
        // iOS は写真ライブラリと「ファイル」が別の画面なので入口を 2 つ出す
        Widget fill(Widget child) => compact ? child : Expanded(child: child);
        final Widget localButton = Platform.isIOS
            ? Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  fill(localPick(Icons.photo_library_outlined, context.l10n.photos,
                      fromPhotos: true)),
                  const SizedBox(width: AppSpacing.sm),
                  fill(localPick(Icons.folder_open, context.l10n.files)),
                ],
              )
            : localPick(Icons.folder_open, context.l10n.pickLocalFile);
        return AppFormDialog(
          title: context.l10n.add,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.cancel),
            ),
          ],
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: compact
                ? [
                    Row(
                      children: [
                        Expanded(child: urlField),
                        const SizedBox(width: AppSpacing.sm),
                        addButton,
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Align(alignment: Alignment.centerLeft, child: localButton),
                  ]
                : [
                    urlField,
                    const SizedBox(height: AppSpacing.md),
                    Align(alignment: Alignment.centerRight, child: addButton),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg),
                          child: Text(context.l10n.or,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                      color: AppTheme.muted(ctx, alpha: 0.4))),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(width: double.infinity, child: localButton),
                  ],
          ),
        );
      },
    ).then((_) {
      // ダイアログのアニメーション完了後にdispose
      Future.delayed(const Duration(milliseconds: 300), urlController.dispose);
    });
  }

  void _addVideo(String videoId, String url) {
    ref.read(loopItemsProvider.notifier).addYouTubeAndFetch(videoId, url);
    _snack(AppSnackBar.success(context.l10n.addedFetching));
  }

  // --- ローカルファイル ---

  /// [fromPhotos] は iOS の写真ライブラリから選ぶとき（それ以外は動画・音楽のファイル）
  Future<void> addLocalFile({bool fromPhotos = false}) async {
    // file_picker はAndroidで選択ファイルをキャッシュへコピーしてから返すため、
    // 大きい動画だとコピー完了まで待たされる。その間ローディングを表示する。
    var loadingShown = false;
    // 写真から何本も選んだときの「3 / 10」。1 本目が済むまでは空（場所は先に取っておく）
    final progress = ValueNotifier('');
    void showCopyLoading() {
      if (loadingShown || !_mounted) return;
      loadingShown = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: AppIconSizes.md,
                      height: AppIconSizes.md,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: AppSpacing.xl),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.l10n.loadingFile),
                        if (fromPhotos)
                          ValueListenableBuilder(
                            valueListenable: progress,
                            builder: (_, text, _) => Text(text),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    void hideCopyLoading() {
      if (loadingShown && _mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      loadingShown = false;
    }

    FilePickerResult? result;
    try {
      result = await LocalMediaImport.pick(
        fromPhotos: fromPhotos,
        onFileLoading: (status) {
          if (status == FilePickerStatus.picking) {
            showCopyLoading();
          } else {
            hideCopyLoading();
          }
        },
        onProgress: (done, total) => progress.value = '$done / $total',
      );
    } finally {
      hideCopyLoading();
    }
    if (result == null || result.files.isEmpty) return;

    // path（ファイルパス）またはidentifier（content:// URI）を使用
    final files = <({String path, String name})>[];
    for (final f in result.files) {
      final uri = f.path ?? f.identifier;
      if (uri == null || uri.isEmpty) continue;
      final path = await LocalMediaImport.persist(uri, f.name);
      files.add((path: path, name: await LocalMediaImport.titleFor(path, f.name)));
    }
    if (files.isEmpty) return;

    final count = ref.read(loopItemsProvider.notifier).addLocalFilesSync(files);
    if (count > 0) {
      _snack(AppSnackBar.success(L10n.current.addedThumbs(count)));
    }
  }

  // --- YouTubeプレイリストインポート ---

  /// プレイリストの取り込み。読み込み・重複・タグを 1 枚のダイアログで決める。
  /// URL が動画も指していれば（[videoId]）、その動画だけを足すこともそこで選べる
  Future<void> importPlaylist(String playlistId,
      {String? videoId, String? videoUrl}) async {
    if (!_mounted) return;
    final choice = await showPlaylistImportDialog(
      context,
      fetch: ({isCancelled, onProgress}) => PlaylistService()
          .fetch(playlistId, isCancelled: isCancelled, onProgress: onProgress),
      isMix: playlistId.startsWith('RD'),
      videoId: videoId,
      existingVideoIds: ref
          .read(loopItemsProvider)
          .map((i) => i.videoId)
          .whereType<String>()
          .toSet(),
      tags: ref.read(tagsProvider),
    );
    // lint が getter 越しの mounted を見ないので、ここは直接 context.mounted
    if (!context.mounted) return;
    switch (choice) {
      case null:
        return;
      case ImportSingleVideo():
        _addVideo(videoId!, videoUrl!);
      case ImportPlaylistVideos(select: true):
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PlaylistVideoSelectPage(
              videos: choice.allVideos,
              duplicateIds: choice.duplicateIds,
              playlistTitle: choice.title,
              onConfirm: (selected) =>
                  _addVideos(selected, choice.title, choice.tag),
            ),
          ),
        );
      case ImportPlaylistVideos():
        _addVideos(choice.videos, choice.title, choice.tag);
    }
  }

  Future<void> _addVideos(List<PlaylistVideoInfo> videos, String playlistTitle,
      ImportTag tag) async {
    if (videos.isEmpty) return;
    // タグを作るのは、追加が決まったここで
    final tagId = tag.existingId ??
        (tag.createName == null
            ? null
            : (await ref.read(tagsProvider.notifier).create(tag.createName!))
                .id);
    if (!_mounted) return;

    // 即座にHive保存（サムネイルDLなし）→ UIに即反映
    final notifier = ref.read(loopItemsProvider.notifier);
    final addedIds = await notifier.addYouTubeBatch(
      videos: videos
          .map((v) => (
                videoId: v.id,
                title: v.title,
                url: 'https://youtu.be/${v.id}',
                thumbnailUrl: v.thumbnailHighUrl,
                channel: v.channel,
              ))
          .toList(),
      tagId: tagId,
    );

    _snack(AppSnackBar.success(
        L10n.current.addedFrom(playlistTitle, addedIds.length)));

    // サムネイルは取得係の列へ（下の帯に進み具合。一時停止・再開もできる）
    if (addedIds.isNotEmpty) {
      ref.read(thumbnailQueueProvider.notifier).enqueue(addedIds);
    }
  }
}
