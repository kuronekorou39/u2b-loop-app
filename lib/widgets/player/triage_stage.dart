import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/audio/loudness.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_errors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/loop_item.dart';
import '../../providers/loop_provider.dart';
import '../../providers/mini_player_provider.dart';
import '../../providers/player_provider.dart';
import '../../services/playback/media_opener.dart';
import '../../services/playback/pip_bridge.dart';
import '../../services/playback/player_loader.dart';
import '../../services/playback/playlist_engine.dart';
import '../item_thumbnail.dart';
import 'upright_video.dart';

/// 未整理の曲を片付ける画面の、映像と再生の操作（再生・一時停止と位置のつまみだけ）。
///
/// [item] が替わるたびに開いて鳴らす。画面の間だけ鳴らし、閉じたら止める
/// （ミニプレイヤーや裏での再生には続けない）
class TriageStage extends ConsumerStatefulWidget {
  const TriageStage({super.key, required this.item});

  final LoopItem item;

  @override
  ConsumerState<TriageStage> createState() => _TriageStageState();
}

class _TriageStageState extends ConsumerState<TriageStage>
    with WidgetsBindingObserver {
  /// 続けて送っている間は開かない（通り過ぎる曲の分まで YouTube に取りに行かないように）
  static const _openDelay = Duration(milliseconds: 400);

  /// dispose の中では ref が使えない（例外になる）ので、後片付けはこちらから読む。
  /// deactivate は向きを変えて置き場所が替わるときにも呼ばれるので使わない
  late final ProviderContainer _container;

  /// 開いている途中で曲が替わったら、前の分は捨てる
  int _generation = 0;
  Timer? _openTimer;
  bool _loading = true;
  String? _error;

  /// つまみを動かしている間の位置（ミリ秒）
  double? _dragging;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _takeOver();
      _open();
    });
  }

  @override
  void didUpdateWidget(TriageStage old) {
    super.didUpdateWidget(old);
    if (old.item.id == widget.item.id) return;
    _loading = true;
    _error = null;
    _dragging = null;
    // 組み立ての最中は provider を書き換えられないので、次の番に回す
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      ref.read(playerProvider).pause();
    }
  }

  @override
  void dispose() {
    _generation++;
    _openTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    // 鳴らしているのは playerProvider の 1 台だけ（ほかは _takeOver で止めてある）
    _container.read(loopProvider.notifier).setCurrentItem(null);
    _container.read(playerProvider).stop();
    WakelockPlus.disable();
    super.dispose();
  }

  /// ミニプレイヤーで鳴っていた曲・プレイリストを終わらせて、プレイヤーを使う
  void _takeOver() {
    ref.read(miniPlayerProvider.notifier).deactivate();
    stopAllPlayers(_container);
    ref.read(playlistEngineProvider).endPlaylist();
    resetPlayerSlots(ref);
    PipBridge.setAutoPiP(enabled: false);
    PipBridge.stopPlaybackService();
    // イヤホンが抜けたら止める。閉じた後に届いても、止まっているので何も起きない
    PipBridge.listen(PipHandlers(
      onAudioDeviceChanged: (device) =>
          _container.read(audioDeviceProvider.notifier).state = device,
      onAudioNoisy: () async {
        final player = _container.read(playerProvider);
        if (player.state.playing) await player.pause();
      },
    ));
    WakelockPlus.enable();
  }

  void _open() {
    final generation = ++_generation;
    _openTimer?.cancel();
    ref.read(loopProvider.notifier)
      ..setCurrentItem(null)
      ..reset();
    ref.read(playerProvider).stop();
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    _openTimer = Timer(_openDelay, () => _start(widget.item, generation));
  }

  Future<void> _start(LoopItem item, int generation) async {
    bool stale() => !mounted || generation != _generation;
    try {
      final player = ref.read(playerProvider);
      final opened = await MediaOpener(ref.read,
              isCancelled: stale, logTag: '未整理')
          .open(
        player,
        item,
        startAt: () => Duration.zero,
        metadataWait: PlayerLoader.metadataWait,
        hqAudioWait: PlayerLoader.hqAudioWait,
        streamOpenTimeout: PlayerLoader.openTimeout,
      );
      if (opened == null || stale()) return;
      final volume = ref.read(userVolumeProvider);
      await player.setVolume(ref.read(volumeNormProvider)
          ? Loudness.volumeFor(item.loudnessDb, base: volume)
          : volume);
      if (stale()) return;
      ref.read(loopProvider.notifier).setCurrentItem(item.id);
      await player.play();
      if (!stale()) setState(() => _loading = false);
    } catch (e) {
      if (stale()) return;
      setState(() {
        _loading = false;
        _error = AppErrors.describe(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: AppRadius.borderXl,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _loading || error != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      ItemThumbnail(item: widget.item),
                      const ColoredBox(color: Colors.black54),
                      Center(
                        child: error == null
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Padding(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(error,
                                        textAlign: TextAlign.center,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white)),
                                    TextButton(
                                      onPressed: _open,
                                      child: Text(context.l10n.retry),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ],
                  )
                : const ColoredBox(color: Colors.black, child: UprightVideo()),
          ),
        ),
        _controls(context, enabled: !_loading && error == null),
      ],
    );
  }

  Widget _controls(BuildContext context, {required bool enabled}) {
    final playing = ref.watch(playingProvider).valueOrNull ?? false;
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;
    final max = duration.inMilliseconds.toDouble();
    final usable = enabled && max > 0;
    final value = !usable
        ? 0.0
        : (_dragging ?? position.inMilliseconds.toDouble()).clamp(0.0, max);
    return Row(
      children: [
        IconButton(
          icon: Icon(playing && enabled
              ? Icons.pause_rounded
              : Icons.play_arrow_rounded),
          iconSize: AppIconSizes.xl,
          tooltip:
              playing && enabled ? context.l10n.pause : context.l10n.play,
          onPressed:
              enabled ? () => ref.read(playerProvider).playOrPause() : null,
        ),
        Expanded(
          child: Slider(
            value: value,
            max: usable ? max : 1,
            onChanged: usable ? (v) => setState(() => _dragging = v) : null,
            onChangeEnd: (v) {
              ref.read(playerProvider).seek(Duration(milliseconds: v.round()));
              setState(() => _dragging = null);
            },
          ),
        ),
        Text(
          TimeUtils.formatShort(Duration(milliseconds: value.round())),
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(width: AppSpacing.md),
      ],
    );
  }
}
