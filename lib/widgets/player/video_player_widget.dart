import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/video_fill.dart';
import '../../models/loop_item.dart';
import '../../providers/data_provider.dart';
import '../../providers/player_provider.dart';
import '../../services/playback/pip_bridge.dart';
import 'upright_video.dart';

class VideoPlayerWidget extends ConsumerStatefulWidget {
  final bool useAspectRatio;
  final VoidCallback? onFullscreen;

  /// 映っている曲。縦長の動画のとき、見せ方（全体 / 横幅に合わせる）を選べて、この曲に覚える。
  /// null なら全体を収めるだけ（全画面・PiP）
  final LoopItem? item;

  const VideoPlayerWidget({
    super.key,
    this.item,
    this.useAspectRatio = true,
    this.onFullscreen,
  });

  @override
  ConsumerState<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends ConsumerState<VideoPlayerWidget> {
  bool _showOverlay = false;
  Timer? _hideTimer;
  Rect? _reportedRect;

  /// 横幅に合わせるときの見せる位置。null なら全体
  double? _fillY;
  bool _waitingRoute = false;

  /// iOS: 動画の位置と大きさを PiP に伝える（小窓に入る・戻るときの動きの起点になる）。
  /// 変わったときだけ送る
  void _reportRect() {
    if (!mounted) return;
    // 画面が開く・閉じる途中（横へ滑っている間）の位置は送らない。
    // 閉じる途中の位置を送ると、PiP の絵の層が画面の端に取り残される
    final route = ModalRoute.of(context);
    final animation = route?.animation;
    if (animation != null && animation.status != AnimationStatus.completed) {
      // 開き終わったら送る（閉じる途中なら完了は来ないので送らない）
      if (!_waitingRoute) {
        _waitingRoute = true;
        void onStatus(AnimationStatus status) {
          if (status == AnimationStatus.forward) return;
          animation.removeStatusListener(onStatus);
          _waitingRoute = false;
          if (status == AnimationStatus.completed) _reportRect();
        }

        animation.addStatusListener(onStatus);
      }
      return;
    }
    if (route != null && !route.isCurrent) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect == _reportedRect) return;
    _reportedRect = rect;
    PipBridge.setSourceRect(rect);
  }

  @override
  void initState() {
    super.initState();
    _fillY = widget.item?.videoFillY;
  }

  @override
  void didUpdateWidget(VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item?.id != oldWidget.item?.id) _fillY = widget.item?.videoFillY;
  }

  void _saveFill() {
    final item = widget.item;
    if (item == null) return;
    // 画面の持つ曲が保存先と別の写しでも、あとの保存で元に戻さない
    item.videoFillY = _fillY;
    ref.read(loopItemsProvider.notifier).saveVideoFill(item.id, _fillY);
  }

  void _toggleFill() {
    setState(() => _fillY = _fillY == null ? VideoFill.center : null);
    _saveFill();
    // 続けて押せるよう、ボタンを出しておく時間を取り直す
    _showOverlay = false;
    _toggleOverlay();
  }

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
    _hideTimer?.cancel();
    if (_showOverlay) {
      _hideTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showOverlay = false);
      });
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reportRect());
    }
    final source = ref.watch(videoSourceProvider);
    final flipH = ref.watch(flipHorizontalProvider);
    final flipV = ref.watch(flipVerticalProvider);
    final aspect = source == null ? null : ref.watch(videoAspectProvider);
    final canFill = widget.item != null && aspect != null && aspect < 1;
    final fillY = canFill ? _fillY : null;

    Widget videoWidget;
    if (source == null) {
      videoWidget = Container(
        color: Colors.black,
        child: Center(
          child: Text(
            context.l10n.videoEmpty,
            style: Theme.of(context)
                .textTheme
                .bodyLarge!
                .copyWith(color: AppTheme.muted(context)),
          ),
        ),
      );
    } else if (source.isAudioOnly) {
      // 音楽ファイルは映像が無いので、黒い枠のままにせず音符を出す
      videoWidget = Container(
        color: Colors.black,
        child: Center(
          child: Icon(Icons.music_note_outlined,
              size: AppIconSizes.xxl, color: AppTheme.muted(context)),
        ),
      );
    } else {
      videoWidget = UprightVideo(fillY: fillY);
    }

    if (flipH || flipV) {
      videoWidget = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(
            flipH ? -1.0 : 1.0, flipV ? -1.0 : 1.0, 1.0),
        child: videoWidget,
      );
    }

    final content = GestureDetector(
      onTap: source != null ? _toggleOverlay : null,
      // 横幅に合わせている間は、上下に動かして見たい所に合わせる
      onVerticalDragUpdate: fillY == null
          ? null
          : (d) {
              final box = context.size;
              if (box == null) return;
              setState(() => _fillY = VideoFill.drag(
                    _fillY ?? VideoFill.center,
                    flipV ? -d.delta.dy : d.delta.dy,
                    box: box,
                    videoAspect: aspect!,
                  ));
            },
      onVerticalDragEnd: fillY == null ? null : (_) => _saveFill(),
      child: Stack(
        children: [
          Positioned.fill(child: videoWidget),
          if (source != null && _showOverlay) ...[
            // フリップボタン（右上）
            Positioned(
              right: 4,
              top: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (canFill) ...[
                    _FlipButton(
                      icon: Icons.fit_screen_outlined,
                      active: fillY != null,
                      tooltip: fillY != null
                          ? context.l10n.videoFitWhole
                          : context.l10n.videoFitWidth,
                      onTap: _toggleFill,
                    ),
                    const SizedBox(width: 2),
                  ],
                  _FlipButton(
                    icon: Icons.flip,
                    active: flipH,
                    tooltip: flipH ? context.l10n.flipHUndo : context.l10n.flipH,
                    onTap: () => ref
                        .read(flipHorizontalProvider.notifier)
                        .state = !flipH,
                  ),
                  const SizedBox(width: 2),
                  _FlipButton(
                    icon: Icons.flip,
                    active: flipV,
                    rotate: true,
                    tooltip: flipV ? context.l10n.flipVUndo : context.l10n.flipV,
                    onTap: () => ref
                        .read(flipVerticalProvider.notifier)
                        .state = !flipV,
                  ),
                ],
              ),
            ),
            // フルスクリーンボタン（右下）
            if (widget.onFullscreen != null)
              Positioned(
                right: 4,
                bottom: 4,
                child: _FlipButton(
                  icon: Icons.fullscreen,
                  active: false,
                  tooltip: context.l10n.fullscreen,
                  onTap: widget.onFullscreen!,
                ),
              ),
          ],
        ],
      ),
    );

    if (widget.useAspectRatio) {
      return AspectRatio(aspectRatio: 16 / 9, child: content);
    }
    return content;
  }
}

/// 動画の上に置く小さなボタン（反転・全画面）。
/// 見た目は 32px の角丸だが、押せる範囲は 40px 取る（以前は 28px の GestureDetector で押しにくかった）
class _FlipButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final bool rotate;
  final String tooltip;
  final VoidCallback onTap;

  const _FlipButton({
    required this.icon,
    required this.active,
    required this.tooltip,
    this.rotate = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderSm,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white.withValues(alpha: 0.25)
                      : Colors.black.withValues(alpha: 0.4),
                  borderRadius: AppRadius.borderSm,
                ),
                child: Transform.rotate(
                  angle: rotate ? pi / 2 : 0,
                  child: Icon(
                    icon,
                    size: AppIconSizes.sm,
                    color: active ? Colors.white : Colors.white70,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
