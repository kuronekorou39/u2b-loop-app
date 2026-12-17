import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheets.dart';
import '../../providers/loop_provider.dart';
import '../../providers/player_provider.dart';
import '../loop/loop_panel_parts.dart';
import 'more_tile.dart';
import 'player_more_sheet.dart';

/// 単体再生画面の「その他」シート。
/// 音量とループの間は上に 1 行ずつ、書き出し・動画の表示切替・オーディオ出力は
/// 四角いタイル。速度はピル、±N 秒の秒数は長押し。
class SingleMoreSheet extends ConsumerStatefulWidget {
  const SingleMoreSheet({
    super.key,
    this.onExport,
    required this.hideVideo,
    required this.onHideVideoChanged,
    this.showPractice = false,
    this.practicing = false,
    this.onTogglePractice,
  });

  /// 練習のタイルを出すか。練習はまだ作り込み中なので、デバッグモードの間だけ（ストア用には無い）
  final bool showPractice;

  /// 練習モードの入り切り。null なら押せない（A・B のそろった区間が無い）
  final bool practicing;
  final VoidCallback? onTogglePractice;

  /// 書き出し（区間があれば区間、無ければ全体）。null ならタイルを出さない（ストア用の YouTube の曲）
  final VoidCallback? onExport;
  final bool hideVideo;
  final ValueChanged<bool> onHideVideoChanged;

  static Future<void> show(BuildContext context, SingleMoreSheet sheet) {
    return AppSheets.popup<void>(context, builder: (_) => sheet);
  }

  @override
  ConsumerState<SingleMoreSheet> createState() => _SingleMoreSheetState();
}

class _SingleMoreSheetState extends ConsumerState<SingleMoreSheet> {
  late bool _hideVideo = widget.hideVideo;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasSource = ref.watch(videoSourceProvider) != null;
    final loop = ref.watch(loopProvider);
    final device = ref.watch(audioDeviceProvider);
    final (deviceIcon, deviceLabel) = switch (device) {
      'bluetooth' => (Icons.bluetooth_audio, 'Bluetooth'),
      'headphones' => (Icons.headphones, context.l10n.headphones),
      _ => (Icons.speaker, context.l10n.speaker),
    };
    final gapColor = loop.enabled ? null : AppTheme.muted(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomInset + AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VolumeSliderRow(),
            // ループの間: B で止まって A に戻るまでの待ち（ループ ON のときだけ動く）
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Icon(Icons.hourglass_bottom,
                        size: AppIconSizes.lg, color: gapColor),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(context.l10n.loopGap,
                      style: textTheme.bodyMedium?.copyWith(color: gapColor)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: LoopGapSlider(
                      gapSeconds: loop.gapSeconds,
                      onChanged: loop.enabled
                          ? ref.read(loopProvider.notifier).setGap
                          : (_) {},
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            MoreTileGrid(tiles: [
              if (widget.onExport case final export?)
                MoreTile(
                  icon: Icons.file_download_outlined,
                  label: loop.hasBothPoints ? context.l10n.exportRegion : context.l10n.exportWhole,
                  enabled: hasSource,
                  onTap: () {
                    Navigator.pop(context);
                    export();
                  },
                ),
              MoreTile(
                icon: _hideVideo
                    ? Icons.videocam_off_outlined
                    : Icons.videocam_outlined,
                label: context.l10n.video,
                active: !_hideVideo,
                onTap: () {
                  setState(() => _hideVideo = !_hideVideo);
                  widget.onHideVideoChanged(_hideVideo);
                },
              ),
              if (widget.showPractice)
                MoreTile(
                  icon: Icons.school_outlined,
                  label: context.l10n.practice,
                  active: widget.practicing,
                  enabled: widget.onTogglePractice != null,
                  onTap: () {
                    Navigator.pop(context);
                    widget.onTogglePractice?.call();
                  },
                ),
              MoreTile(icon: deviceIcon, label: context.l10n.audioOutput, value: deviceLabel),
            ]),
          ],
        ),
      ),
    );
  }
}
