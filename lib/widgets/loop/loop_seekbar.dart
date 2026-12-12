import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n.dart';
import '../../core/audio/beat_map.dart';
import '../../core/audio/loudness.dart';
import '../../core/audio/wave_bands.dart';
import '../../core/theme/app_theme.dart';
import '../../models/loop_item.dart';
import '../../models/loop_state.dart';
import '../../core/utils/time_utils.dart';
import '../../providers/loop_provider.dart';
import '../../providers/player_provider.dart';
import '../../services/waveform_cache.dart';
import '../glass_panel.dart';
import 'band_bars.dart';
import 'beat_lines.dart';

enum _DragTarget { position, pointA, pointB }

/// シークバーに塗る交差の範囲（その曲の時計）
typedef MixRange = ({Duration start, Duration end});

class LoopSeekbar extends ConsumerStatefulWidget {
  final bool compact;

  /// 波形つきの1段表示（ズーム・ミニマップ・時間行なし）。
  /// 再生画面の下部コントローラー用。compact が true ならそちらが優先
  final bool bar;

  /// bar モードの波形の高さ（compact のときは使わない）
  final double barHeight;
  final VoidCallback? onToggleCompact;
  final bool allowMarkerDrag;
  final VoidCallback? onRetryWaveform;

  /// プレイリストの交差の範囲（この曲の時計、bar モード）。紫で塗る。
  /// 曲の頭側（前の曲との交差）と終わり側（次の曲との交差）の 2 つまで。
  /// 以前は重ね表示の窓の端を線で印していたが、A/B の線と並んで線だらけになった
  final List<MixRange> mixRanges;

  /// バーの上に重ねて置くもの（プレイリストの重ね表示の帯、bar モード）。
  /// 細いバーと時刻行はそのままの位置に残り、その上に足す
  final Widget? above;

  /// 時刻行の左の枠に出すもの（プレイリストのデッキの開閉ボタン、bar モード）。
  /// 重ね表示の時刻行と同じ場所に出て、どちらの表示でも同じ所で押せる
  final Widget? timeRowLeading;

  /// 時刻行の右の枠に出すもの（プレイリストのデッキの開閉ボタン、bar モード）
  final Widget? timeRowTrailing;

  /// 波形の倍率を外で持つとき（プレイリスト: 重ね表示に切り替わって戻っても保つ）。
  /// bar モードでも渡せば拡大でき、時刻行の左の枠に −/＋ が出る（単体再生と同じ）
  final double? zoomLevel;
  final ValueChanged<double>? onZoomChanged;

  /// 拍の線とテンポ・キーの変わり目を描く曲。帯域の波形（色の濃淡）もこの曲のものを使う
  /// （単体再生の波形は拡大して見る。
  /// bar モード〔プレイリスト〕は拡大できないので、詰まれば 4 小節・8 小節ごとに間引く）
  final LoopItem? beatItem;

  const LoopSeekbar({
    super.key,
    this.compact = false,
    this.bar = false,
    this.barHeight = 72,
    this.onToggleCompact,
    this.allowMarkerDrag = true,
    this.onRetryWaveform,
    this.mixRanges = const [],
    this.above,
    this.timeRowLeading,
    this.timeRowTrailing,
    this.beatItem,
    this.zoomLevel,
    this.onZoomChanged,
  });

  @override
  ConsumerState<LoopSeekbar> createState() => _LoopSeekbarState();
}

class _LoopSeekbarState extends ConsumerState<LoopSeekbar> {
  _DragTarget? _activeDrag;

  // Waveform retry
  bool _retrying = false;
  Timer? _retryTimer;
  String? _lastError;
  int _retryCount = 0;
  static const _maxRetries = 3;
  String? _lastSourceUri; // トラック切替検知用（リトライ回数のリセット）

  // 音量正規化の補正（dB、0 以下。0 = 補正なし）と、補正をかけた波形（作り直しを省く）
  double _normGainDb = 0;
  List<double>? _scaledSource;
  double _scaledGain = 1;
  List<double>? _scaled;

  /// これより小さい補正は波形にも札にも出さない（見分けがつかない）
  static const _minShownCutDb = 0.5;

  List<double>? _scaledWaveform(List<double>? source, double gain) {
    if (source == null || _normGainDb > -_minShownCutDb) return source;
    if (!identical(source, _scaledSource) || gain != _scaledGain) {
      _scaledSource = source;
      _scaledGain = gain;
      _scaled = [for (final v in source) v * gain];
    }
    return _scaled;
  }

  // Zoom / pan（倍率は外で持つこともある: [LoopSeekbar.zoomLevel]）
  double _ownZoom = 1.0;
  double get _zoomLevel => widget.zoomLevel ?? _ownZoom;
  set _zoomLevel(double v) {
    final onZoom = widget.onZoomChanged;
    if (onZoom != null) {
      onZoom(v);
    } else {
      _ownZoom = v;
    }
  }
  double _panOffset = 0.5;
  bool _autoFollow = true;
  double _lastDragX = 0;

  // Relative drag for AB markers (offset between finger and marker)
  double _dragOffset = 0;
  // Smooth position drag (accumulate deltas ourselves)
  double _dragStartPositionMs = 0;
  double _dragAccumulatedDeltaMs = 0;

  double get _vpWidth => 1.0 / _zoomLevel;

  void _clampPan() {
    final vw = _vpWidth;
    final half = vw / 2;
    _panOffset = _panOffset.clamp(half, max(half, 1.0 - half));
  }

  void _zoomIn() {
    setState(() {
      _zoomLevel = (_zoomLevel * 2).clamp(1.0, 128.0);
      _clampPan();
    });
  }

  void _zoomOut() {
    setState(() {
      _zoomLevel = (_zoomLevel / 2).clamp(1.0, 128.0);
      if (_zoomLevel < 1.05) {
        _zoomLevel = 1.0;
        _autoFollow = true;
      }
      _clampPan();
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  void _scheduleRetry(String error) {
    // リトライ手段がなければスケジュールしない（「再取得中」表示の固着防止）
    if (widget.onRetryWaveform == null) return;
    if (_retrying || _lastError == error || _retryCount >= _maxRetries) return;
    _lastError = error;
    _retryTimer?.cancel();
    // リトライ間隔: 3秒, 6秒, 12秒（バックオフ）
    final delaySec = 3 * (1 << _retryCount);
    _retryTimer = Timer(Duration(seconds: delaySec), () {
      if (!mounted) return;
      _retryCount++;
      setState(() => _retrying = true);
      widget.onRetryWaveform?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    var position =
        ref.watch(positionProvider).valueOrNull ?? player.state.position;
    // durationProvider はプレーヤースワップ後に旧値をキャッシュするため
    // player.state.duration を優先（ストリームは rebuild トリガーとして使用）
    final durationStream = ref.watch(durationProvider).valueOrNull;
    var duration = player.state.duration;
    if (duration == Duration.zero) {
      duration = durationStream ?? Duration.zero;
    }
    final loop = ref.watch(loopProvider);
    final source = ref.watch(videoSourceProvider);
    final hasSource = source != null;
    // 音量正規化で下げている曲は、下げた割合だけ波形を低く描く（波形は曲ごとのピークに
    // 合わせてあるので、そのままだと大きい曲も小さい曲も同じ高さに見える）
    final normItem = widget.beatItem;
    _normGainDb = normItem != null && ref.watch(volumeNormProvider)
        ? Loudness.gainDb(normItem.loudnessDb)
        : 0;
    final waveform = _scaledWaveform(
        ref.watch(waveformDataProvider), Loudness.gain(normItem?.loudnessDb));
    final waveformLoading = ref.watch(waveformLoadingProvider);
    final waveformError = ref.watch(waveformErrorProvider);

    // トラックが変わったらリトライ回数も含めて完全リセット
    if (source?.uri != _lastSourceUri) {
      _lastSourceUri = source?.uri;
      _retryTimer?.cancel();
      _retrying = false;
      _lastError = null;
      _retryCount = 0;
    }
    if (waveform != null && (_retrying || _lastError != null || _retryCount > 0)) {
      // 波形取得成功: リトライ状態を完全リセット
      _retryTimer?.cancel();
      _retrying = false;
      _lastError = null;
      _retryCount = 0;
    } else if (waveformError == null && (_retrying || _lastError != null)) {
      // エラークリア＝リトライによる再取得開始。表示状態のみ解除し、
      // _retryCount は維持して再失敗時のバックオフ・上限を効かせる
      _retryTimer?.cancel();
      _retrying = false;
      _lastError = null;
    }

    // Auto-follow: keep position near 30% from left edge of viewport
    ref.listen(positionProvider, (_, next) {
      if (!_autoFollow || _zoomLevel <= 1.0) return;
      final pos = next.valueOrNull;
      final dur = ref.read(durationProvider).valueOrNull;
      if (pos == null || dur == null || dur.inMilliseconds == 0) return;

      final posNorm = pos.inMilliseconds / dur.inMilliseconds;
      final vpW = 1.0 / _zoomLevel;
      final half = vpW / 2;
      // Target: position at 30% from left edge
      final targetPan =
          (posNorm + vpW * 0.2).clamp(half, max(half, 1.0 - half)).toDouble();
      // Only update if position drifts outside 10%~80% of viewport
      final vs = (_panOffset - half).clamp(0.0, max(0.0, 1.0 - vpW)).toDouble();
      final relPos = (posNorm - vs) / vpW;
      if (relPos < 0.10 || relPos > 0.80) {
        setState(() {
          _panOffset = targetPan;
        });
      }
    });

    final vpWidth = 1.0 / _zoomLevel;
    final double viewStart =
        (_panOffset - vpWidth / 2).clamp(0.0, max(0.0, 1.0 - vpWidth)).toDouble();
    final double viewEnd = (viewStart + vpWidth).clamp(0.0, 1.0).toDouble();
    final isZoomed = _zoomLevel > 1.05;

    // 開閉ボタンの無い compact（横画面の 1 行）だけ時刻を左右に置く。
    // 開閉できる compact は、開いたときと同じく時刻を下の行に出す（左右に置くと
    // バーが短くなる）
    // 拍の線と変わり目（設定がオンのとき。曲が変わったら描き直す）。
    // bar モード（プレイリスト）は別の設定（拡大できないので間引いて出す）
    final beatItem = widget.beatItem;
    final barLike = widget.bar || widget.compact;
    final showBeats = beatItem != null &&
        ref.watch(barLike ? playlistBeatLinesProvider : showBeatLinesProvider);
    final beats = showBeats ? BeatMap.segmentsOf(beatItem) : const <BeatSegment>[];
    final markers = beatItem == null ? const <SectionMarker>[] : BeatMap.markersOf(beatItem);
    // 帯域の波形（色の濃淡）。まだ無い曲は 1 色のまま
    final bands =
        beatItem == null ? null : ref.watch(waveBandsProvider(beatItem.id)).valueOrNull;

    if (widget.compact && widget.onToggleCompact == null) {
      return _buildCompactMode(context, position, duration, loop, hasSource);
    }
    if (widget.bar || widget.compact) {
      return _buildBarMode(context, position, duration, loop, hasSource,
          waveform, waveformLoading, waveformError,
          beats: beats,
          markers: showBeats ? markers : const [],
          viewStart: viewStart,
          viewEnd: viewEnd,
          isZoomed: isZoomed,
          bands: bands);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          // --- Main waveform ---
          SizedBox(
              height: 80,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;

                  double screenXToNorm(double x) =>
                      viewStart + (x / width) * vpWidth;

                  double normToScreenX(double n) =>
                      ((n - viewStart) / vpWidth) * width;

                  Duration normToDuration(double n) => Duration(
                      milliseconds:
                          (n.clamp(0.0, 1.0) * duration.inMilliseconds)
                              .round());

                  _DragTarget hitTest(double screenX) {
                    if (duration.inMilliseconds == 0 ||
                        !widget.allowMarkerDrag) {
                      return _DragTarget.position;
                    }
                    const hitRadius = 24.0;
                    final totalMs = duration.inMilliseconds.toDouble();

                    if (loop.hasB) {
                      final bSX =
                          normToScreenX(loop.pointB!.inMilliseconds / totalMs);
                      if ((screenX - bSX).abs() < hitRadius) {
                        return _DragTarget.pointB;
                      }
                    }
                    if (loop.hasA) {
                      final aSX =
                          normToScreenX(loop.pointA!.inMilliseconds / totalMs);
                      if ((screenX - aSX).abs() < hitRadius) {
                        return _DragTarget.pointA;
                      }
                    }
                    return _DragTarget.position;
                  }

                  return GestureDetector(
                    onHorizontalDragStart: hasSource
                        ? (details) {
                            _activeDrag =
                                hitTest(details.localPosition.dx);
                            _lastDragX = details.localPosition.dx;

                            final totalMs =
                                duration.inMilliseconds.toDouble();
                            if (_activeDrag == _DragTarget.pointA &&
                                loop.hasA &&
                                totalMs > 0) {
                              // Record offset so marker doesn't jump to finger
                              final aSX = normToScreenX(
                                  loop.pointA!.inMilliseconds / totalMs);
                              _dragOffset =
                                  aSX - details.localPosition.dx;
                            } else if (_activeDrag == _DragTarget.pointB &&
                                loop.hasB &&
                                totalMs > 0) {
                              final bSX = normToScreenX(
                                  loop.pointB!.inMilliseconds / totalMs);
                              _dragOffset =
                                  bSX - details.localPosition.dx;
                            } else {
                              _dragOffset = 0;
                              // Snapshot current position; accumulate deltas ourselves
                              _dragStartPositionMs = ref
                                  .read(playerProvider)
                                  .state
                                  .position
                                  .inMilliseconds
                                  .toDouble();
                              _dragAccumulatedDeltaMs = 0;
                            }
                          }
                        : null,
                    onHorizontalDragUpdate: hasSource
                        ? (details) {
                            if (_activeDrag == _DragTarget.pointA) {
                              // Relative drag: apply offset so marker stays under original grab point
                              ref.read(loopProvider.notifier).setPointA(
                                  normToDuration(screenXToNorm(
                                      details.localPosition.dx +
                                          _dragOffset)));
                            } else if (_activeDrag == _DragTarget.pointB) {
                              ref.read(loopProvider.notifier).setPointB(
                                  normToDuration(screenXToNorm(
                                      details.localPosition.dx +
                                          _dragOffset)));
                            } else {
                              // Smooth position drag: 1:1 mapping, accumulated deltas
                              final dx =
                                  details.localPosition.dx - _lastDragX;
                              final totalMs =
                                  duration.inMilliseconds.toDouble();
                              if (totalMs > 0) {
                                // Convert screen px delta to ms delta
                                final deltaNorm =
                                    (dx / width) * vpWidth;
                                _dragAccumulatedDeltaMs +=
                                    deltaNorm * totalMs;
                                final newMs = (_dragStartPositionMs +
                                        _dragAccumulatedDeltaMs)
                                    .round()
                                    .clamp(0, duration.inMilliseconds);
                                ref.read(playerProvider).seek(
                                    Duration(milliseconds: newMs));
                              }
                            }
                            _lastDragX = details.localPosition.dx;
                          }
                        : null,
                    onHorizontalDragEnd: (_) => _activeDrag = null,
                    onTapUp: hasSource
                        ? (details) {
                            final d = normToDuration(
                                screenXToNorm(details.localPosition.dx));
                            ref.read(playerProvider).seek(d);
                          }
                        : null,
                    child: Stack(
                      children: [
                        CustomPaint(
                          size: Size(width, 80),
                          painter: _WaveformSeekbarPainter(
                            position: position,
                            duration: duration,
                            pointA: loop.pointA,
                            pointB: loop.pointB,
                            loopEnabled: loop.enabled,
                            waveform: waveform,
                            brightness: Theme.of(context).brightness,
                            viewStart: viewStart,
                            viewEnd: viewEnd,
                            beats: beats,
                            markers: markers,
                            bands: bands,
                          ),
                        ),
                        ..._waveformStatusOverlays(
                            waveform, waveformLoading, waveformError),
                      ],
                    ),
                  );
                },
              ),
            ),

          // --- Mini-map ---
          if (hasSource)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: SizedBox(
                  height: 24,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final mw = constraints.maxWidth;
                      return GestureDetector(
                        onTapDown: hasSource
                            ? (details) {
                                final norm = details.localPosition.dx / mw;
                                final half = _vpWidth / 2;
                                setState(() {
                                  _panOffset = norm.clamp(
                                      half, max(half, 1.0 - half));
                                  _autoFollow = false;
                                });
                              }
                            : null,
                        onHorizontalDragUpdate: hasSource
                            ? (details) {
                                final norm = details.localPosition.dx / mw;
                                final half = _vpWidth / 2;
                                setState(() {
                                  _panOffset = norm.clamp(
                                      half, max(half, 1.0 - half));
                                  _autoFollow = false;
                                });
                              }
                            : null,
                        child: CustomPaint(
                          size: Size(mw, 24),
                          painter: _MinimapPainter(
                            waveform: waveform,
                            viewStart: viewStart,
                            viewEnd: viewEnd,
                            position: position,
                            duration: duration,
                            pointA: loop.pointA,
                            pointB: loop.pointB,
                            loopEnabled: loop.enabled,
                            brightness: Theme.of(context).brightness,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

          // --- 時刻（左右）+ 倍率・開閉・追従（中央）の行 ---
          // 開閉ボタンは左右同じ幅の枠に挟んで真ん中に（以前は倍率の分だけ右にずれていた）。
          // 倍率は左の枠、追従は右の枠（プレイリストの時刻行と同じ作り）
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: SeekTimeRow(
              position: position,
              duration: duration,
              onToggleCompact: widget.onToggleCompact,
              leading: hasSource ? _buildZoomControls(context, isZoomed) : null,
              trailing: hasSource && isZoomed && !_autoFollow
                  ? _followButton(context)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  /// 波形の開閉ボタン。見た目は小さいが押せる範囲は 36px（以前は 24〜28px）
  /// 「−」「＋」2 つぶんの幅（1 つ = アイコン 16 + 余白 6×2）

  Widget _toggleButton(IconData icon, String tooltip) => IconButton(
        icon: Icon(icon, size: AppIconSizes.sm),
        onPressed: widget.onToggleCompact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        visualDensity: VisualDensity.compact,
        tooltip: tooltip,
      );

  /// ズームの − / 倍率 / ＋（時刻行の左の枠。枠で囲まず、桁が変わっても幅は同じ）
  Widget _buildZoomControls(BuildContext context, bool isZoomed) => ZoomStepper(
        label: ZoomStepper.labelOf(_zoomLevel),
        highlight: isZoomed,
        onMinus: isZoomed ? _zoomOut : null,
        onPlus: _zoomLevel < 128.0 ? _zoomIn : null,
        minusTooltip: context.l10n.zoomOut,
        plusTooltip: context.l10n.zoomIn,
      );

  /// ズーム中に追従を切ったら「追従」（時刻行の右の枠）
  Widget _followButton(BuildContext context) => GlassPill(
        onTap: () => setState(() => _autoFollow = true),
        active: true,
        tooltip: context.l10n.followPosition,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(context.l10n.follow,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppTheme.accentGreen)),
      );

  /// 波形の「読込中」「エラー + リトライ」の帯（波形の下端に重ねる）
  List<Widget> _waveformStatusOverlays(
      List<double>? waveform, bool waveformLoading, String? waveformError) {
    Widget badge(List<Widget> children) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: AppRadius.borderXs,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        );
    const spinner = SizedBox(
      width: 10,
      height: 10,
      child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white70),
    );
    const textStyle = TextStyle(fontSize: 11, color: Colors.white70);

    return [
      // 音量正規化で下げている量（波形の右上）
      if (waveform != null && _normGainDb <= -_minShownCutDb)
        Positioned(
          right: 2,
          top: 2,
          child: IgnorePointer(
            child: badge([
              Text(context.l10n.volumeReduced((-_normGainDb).round()), style: textStyle),
            ]),
          ),
        ),
      if (waveformLoading && waveform == null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 2,
          child: Center(
            child: badge([
              spinner,
              SizedBox(width: AppSpacing.xs),
              Text(context.l10n.waveformLoading, style: textStyle),
            ]),
          ),
        ),
      if (waveformError != null && waveform == null && !waveformLoading)
        Builder(builder: (_) {
          _scheduleRetry(waveformError);
          return Positioned(
            left: 0,
            right: 0,
            bottom: 2,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 例外の生文字列は長押し（tooltip）で見られるようにし、表示は短く
                  Tooltip(
                    message: waveformError,
                    child: badge([
                      Text(context.l10n.waveformFailed, style: textStyle),
                    ]),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  if (_retrying)
                    badge([
                      spinner,
                      SizedBox(width: AppSpacing.xs),
                      Text(context.l10n.refetching, style: textStyle),
                    ])
                  else if (widget.onRetryWaveform != null)
                    Material(
                      color: AppTheme.accentGreen.withValues(alpha: 0.85),
                      borderRadius: AppRadius.borderSm,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: widget.onRetryWaveform,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                          child: Text(context.l10n.retry2,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
    ];
  }

  /// bar モードのシークバー: 細いバーと、その上に曲全体の波形（閉じていれば無し）か
  /// 重ね表示の帯。その下に時刻と波形切替。
  /// タップ/ドラッグでシーク
  Widget _buildBarMode(
    BuildContext context,
    Duration position,
    Duration duration,
    LoopState loop,
    bool hasSource,
    List<double>? waveform,
    bool waveformLoading,
    String? waveformError, {
    List<BeatSegment> beats = const [],
    List<SectionMarker> markers = const [],
    double viewStart = 0,
    double viewEnd = 1,
    bool isZoomed = false,
    WaveBands? bands,
  }) {
    final compact = widget.compact;
    final brightness = Theme.of(context).brightness;
    // 波形の倍率を外で持っているとき（プレイリスト）だけ拡大する。細いバーはいつも曲全体
    final zoomable = widget.onZoomChanged != null;

    /// タップ・横ドラッグでシークできる面。[waveformPainter] なら波形、でなければ細いバー
    Widget seekSurface({required bool waveformPainter, required double height}) =>
        SizedBox(
          height: height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              // 拡大した波形は見えている範囲、細いバーは曲全体
              final vs = waveformPainter && zoomable ? viewStart : 0.0;
              final ve = waveformPainter && zoomable ? viewEnd : 1.0;
              void seekTo(double x) {
                if (duration.inMilliseconds == 0) return;
                final norm = (vs + (x / width) * (ve - vs)).clamp(0.0, 1.0);
                ref.read(playerProvider).seek(Duration(
                    milliseconds: (norm * duration.inMilliseconds).round()));
              }

              return GestureDetector(
                onTapUp: hasSource ? (d) => seekTo(d.localPosition.dx) : null,
                onHorizontalDragUpdate:
                    hasSource ? (d) => seekTo(d.localPosition.dx) : null,
                child: Stack(
                  children: [
                    CustomPaint(
                      size: Size(width, height),
                      painter: waveformPainter
                          ? _WaveformSeekbarPainter(
                              position: position,
                              duration: duration,
                              pointA: loop.pointA,
                              pointB: loop.pointB,
                              loopEnabled: loop.enabled,
                              waveform: waveform,
                              brightness: brightness,
                              viewStart: vs,
                              viewEnd: ve,
                              mixRanges: widget.mixRanges,
                              beats: beats,
                              markers: markers,
                              thinOutBeats: true,
                              bands: bands,
                            )
                          : _CompactSeekbarPainter(
                              position: position,
                              duration: duration,
                              pointA: loop.pointA,
                              pointB: loop.pointB,
                              loopEnabled: loop.enabled,
                              brightness: brightness,
                              mixRanges: widget.mixRanges,
                            ),
                    ),
                    if (waveformPainter)
                      ..._waveformStatusOverlays(
                          waveform, waveformLoading, waveformError),
                  ],
                ),
              );
            },
          ),
        );

    // 細いバーは常に出す。上には重ね表示の帯か、開いていれば曲全体の波形を置く
    // （重ね表示と単体で形を揃え、切り替わったときに表示が大きく動かないように）
    final above = widget.above ??
        (compact
            ? null
            : seekSurface(waveformPainter: true, height: widget.barHeight));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          if (above != null) ...[
            above,
            const SizedBox(height: AppSpacing.xs),
          ],
          seekSurface(waveformPainter: false, height: 28),
          SeekTimeRow(
            position: position,
            duration: duration,
            compact: compact,
            onToggleCompact: widget.onToggleCompact,
            // 倍率を外で持っていれば左の枠に −/＋（波形を閉じている間は押せない）
            leading: widget.timeRowLeading ??
                (zoomable
                    ? ZoomStepper(
                        label: ZoomStepper.labelOf(_zoomLevel),
                        highlight: isZoomed,
                        onMinus: !compact && isZoomed ? _zoomOut : null,
                        onPlus: !compact && _zoomLevel < 128.0 ? _zoomIn : null,
                        minusTooltip: context.l10n.zoomOut,
                        plusTooltip: context.l10n.zoomIn,
                      )
                    : null),
            trailing: widget.timeRowTrailing,
          ),
        ],
      ),
    );
  }

  Widget _buildCompactMode(BuildContext context, Duration position,
      Duration duration, LoopState loop, bool hasSource) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Row(
        children: [
          Text(
            TimeUtils.format(position),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontFeatures: const [FontFeature('tnum')],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: SizedBox(
              height: 32,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return GestureDetector(
                    onTapUp: hasSource
                        ? (details) {
                            final norm = details.localPosition.dx / width;
                            final ms =
                                (norm.clamp(0.0, 1.0) *
                                        duration.inMilliseconds)
                                    .round();
                            ref
                                .read(playerProvider)
                                .seek(Duration(milliseconds: ms));
                          }
                        : null,
                    onHorizontalDragUpdate: hasSource
                        ? (details) {
                            final norm = details.localPosition.dx / width;
                            final ms =
                                (norm.clamp(0.0, 1.0) *
                                        duration.inMilliseconds)
                                    .round();
                            ref
                                .read(playerProvider)
                                .seek(Duration(milliseconds: ms));
                          }
                        : null,
                    child: CustomPaint(
                      size: Size(width, 32),
                      painter: _CompactSeekbarPainter(
                        position: position,
                        duration: duration,
                        pointA: loop.pointA,
                        pointB: loop.pointB,
                        loopEnabled: loop.enabled,
                        brightness: Theme.of(context).brightness,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            TimeUtils.format(duration),
            style: Theme.of(context).textTheme.labelSmall,
          ),
          if (widget.onToggleCompact != null) ...[
            const SizedBox(width: AppSpacing.xs),
            _toggleButton(Icons.unfold_more, context.l10n.waveformView),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// Compact seekbar painter
// =============================================================================

class _CompactSeekbarPainter extends CustomPainter {
  final Duration position;
  final Duration duration;
  final Duration? pointA;
  final Duration? pointB;
  final bool loopEnabled;
  final Brightness brightness;
  final List<MixRange> mixRanges;
  final bool advancing;

  _CompactSeekbarPainter({
    required this.position,
    required this.duration,
    this.pointA,
    this.pointB,
    required this.loopEnabled,
    required this.brightness,
    this.mixRanges = const [],
    this.advancing = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final totalMs = duration.inMilliseconds;
    final cy = size.height / 2;
    const barH = 4.0;
    const r = Radius.circular(2);

    // Background
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(0, cy - barH / 2, size.width, cy + barH / 2,
          topLeft: r, topRight: r, bottomLeft: r, bottomRight: r),
      Paint()
        ..color = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFD0D0D0),
    );

    if (totalMs <= 0) return;

    double toX(Duration d) =>
        (d.inMilliseconds / totalMs).clamp(0.0, 1.0) * size.width;

    // AB region
    if (loopEnabled && pointA != null && pointB != null) {
      final aX = toX(pointA!);
      final bX = toX(pointB!);
      canvas.drawRect(
        Rect.fromLTRB(aX, cy - barH / 2, bX, cy + barH / 2),
        Paint()..color = AppTheme.pointBColor.withValues(alpha: 0.3),
      );
    }

    // Progress
    final posX = toX(position);
    if (posX > 0) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(0, cy - barH / 2, posX, cy + barH / 2,
            topLeft: r, bottomLeft: r),
        Paint()..color = AppTheme.accentGreen,
      );
    }

    // 交差の範囲（バーより少し太く塗る）
    for (final r in mixRanges) {
      final x0 = toX(r.start);
      final x1 = toX(r.end);
      if (x1 <= x0) continue;
      canvas.drawRRect(
        RRect.fromLTRBR(x0, cy - 4, x1, cy + 4, const Radius.circular(2)),
        Paint()..color = AppTheme.mixLineColor.withValues(alpha: 0.6),
      );
    }

    // A / B marker
    if (pointA != null) {
      final aX = toX(pointA!);
      drawPointLine(
          canvas, Offset(aX, cy - 6), Offset(aX, cy + 6), AppTheme.pointAColor);
    }
    if (pointB != null) {
      final bX = toX(pointB!);
      drawPointLine(
          canvas, Offset(bX, cy - 6), Offset(bX, cy + 6), AppTheme.pointBColor);
    }

    // 進んでいる曲は白丸に緑の光（ぼかした輪と細い縁）
    if (advancing) {
      canvas.drawCircle(
        Offset(posX, cy),
        10,
        Paint()
          ..color = AppTheme.accentGreen.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        Offset(posX, cy),
        7.5,
        Paint()
          ..color = AppTheme.accentGreen
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Position dot（ライトは明るい棒の上で白丸が埋もれるので、薄い縁を付ける）
    if (!isDark) {
      canvas.drawCircle(Offset(posX, cy), 6,
          Paint()..color = AppTheme.ink(brightness).withValues(alpha: 0.3));
    }
    canvas.drawCircle(Offset(posX, cy), 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _CompactSeekbarPainter old) =>
      brightness != old.brightness ||
      advancing != old.advancing ||
      position != old.position ||
      duration != old.duration ||
      pointA != old.pointA ||
      pointB != old.pointB ||
      loopEnabled != old.loopEnabled ||
      !listEquals(mixRanges, old.mixRanges);
}

// =============================================================================
// Main waveform painter (viewport-aware)
// =============================================================================

class _WaveformSeekbarPainter extends CustomPainter {
  final Duration position;
  final Duration duration;
  final Duration? pointA;
  final Duration? pointB;
  final bool loopEnabled;
  final List<double>? waveform;
  final Brightness brightness;
  final double viewStart;
  final double viewEnd;
  final List<MixRange> mixRanges;
  final List<BeatSegment> beats;
  final List<SectionMarker> markers;

  _WaveformSeekbarPainter({
    required this.position,
    required this.duration,
    required this.pointA,
    required this.pointB,
    required this.loopEnabled,
    required this.waveform,
    required this.brightness,
    required this.viewStart,
    required this.viewEnd,
    this.mixRanges = const [],
    this.beats = const [],
    this.markers = const [],
    this.thinOutBeats = false,
    this.bands,
  });

  /// 帯域の波形（色の濃淡で描く）。無ければ 1 色
  final WaveBands? bands;

  /// 拡大できない波形: 詰まれば 4 小節・8 小節ごとに間引いて線を出す
  final bool thinOutBeats;

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final totalMs = duration.inMilliseconds;
    final vpWidth = viewEnd - viewStart;

    // Background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..color = isDark ? const Color(0xFF0D0D1A) : const Color(0xFFE0E0E0),
    );

    if (totalMs == 0 || vpWidth <= 0) {
      _drawMinimalTrack(canvas, size, 0, isDark);
      return;
    }

    double toX(Duration d) {
      final norm = (d.inMilliseconds / totalMs).clamp(0.0, 1.0);
      return ((norm - viewStart) / vpWidth) * size.width;
    }

    final posX = toX(position);
    final hasA = pointA != null;
    final hasB = pointB != null;
    final hasBoth = hasA && hasB;
    final aX = hasA ? toX(pointA!) : 0.0;
    final bX = hasB ? toX(pointB!) : 0.0;

    // Waveform or minimal track
    if (waveform != null && waveform!.isNotEmpty) {
      if (bands != null) {
        _drawBands(canvas, size, posX, isDark, totalMs);
      } else {
        _drawWaveform(canvas, size, posX, isDark);
      }
    } else {
      _drawMinimalTrack(canvas, size, posX, isDark);
    }

    // AB region highlight
    if (hasBoth) {
      final clipAX = aX.clamp(0.0, size.width);
      final clipBX = bX.clamp(0.0, size.width);
      if (clipBX > clipAX) {
        // Fill
        canvas.drawRect(
          Rect.fromLTRB(clipAX, 0, clipBX, size.height),
          Paint()..color = AppTheme.pointBColor.withValues(alpha: 0.15),
        );
        // Top/bottom border lines
        final borderPaint = Paint()
          ..color = AppTheme.pointBColor.withValues(alpha: 0.35)
          ..strokeWidth = 1;
        canvas.drawLine(
            Offset(clipAX, 0), Offset(clipBX, 0), borderPaint);
        canvas.drawLine(Offset(clipAX, size.height),
            Offset(clipBX, size.height), borderPaint);
      }
    }

    // 拍の線（区切りごとの格子。見えている範囲だけ）
    if (beats.isNotEmpty) {
      final viewStartMs = viewStart * totalMs, viewEndMs = viewEnd * totalMs;
      double msToX(double ms) => ((ms / totalMs) - viewStart) / vpWidth * size.width;
      for (final seg in beats) {
        final from = max(seg.fromMs, viewStartMs);
        final to = min(seg.toMs, viewEndMs);
        if (to <= from) continue;
        BeatLines.paint(
          canvas,
          grid: seg.grid,
          anchorMs: seg.anchorMs,
          startMs: from,
          endMs: to,
          toX: msToX,
          top: 0,
          bottom: size.height,
          color: isDark ? Colors.white : Colors.black,
          strong: true,
          thinOut: thinOutBeats,
        );
      }
    }

    // テンポ・キーの変わり目: 点線と下端の札（テンポは緑、キーは紫。近ければ上下に並べる）
    for (final m in markers) {
      final x = ((m.ms / totalMs) - viewStart) / vpWidth * size.width;
      if (x < -40 || x > size.width + 40) continue;
      _drawSectionMarker(canvas, size, x, m);
    }

    // 交差の範囲（薄く塗る。線は引かない）
    for (final r in mixRanges) {
      final x0 = toX(r.start).clamp(0.0, size.width);
      final x1 = toX(r.end).clamp(0.0, size.width);
      if (x1 <= x0) continue;
      canvas.drawRect(
        Rect.fromLTRB(x0, 0, x1, size.height),
        Paint()..color = AppTheme.mixLineColor.withValues(alpha: 0.22),
      );
    }

    // Position line
    if (posX >= 0 && posX <= size.width) {
      canvas.drawLine(
        Offset(posX, 0),
        Offset(posX, size.height),
        Paint()
          ..color = AppTheme.ink(brightness)
          ..strokeWidth = 2,
      );
    }

    // Determine if A and B overlap (same position)
    final abOverlap = hasBoth && (aX - bX).abs() < 2.0;

    // A marker
    if (hasA) {
      final mx = toX(pointA!);
      if (mx >= -20 && mx <= size.width + 20) {
        _drawMarkerLine(canvas, size, mx, 'A', AppTheme.pointAColor,
            labelAtBottom: abOverlap);
      }
    }

    // B marker
    if (hasB) {
      final mx = toX(pointB!);
      if (mx >= -20 && mx <= size.width + 20) {
        _drawMarkerLine(canvas, size, mx, 'B', AppTheme.pointBColor);
      }
    }

  }

  /// 帯域の棒の間隔（px）。サンプルと同じ粗さで、描く数も抑える（1 本で 3 色）
  static const _bandStep = 3.0;

  /// 帯域の波形: 3px ごとの棒を色の濃淡で（濃い = 低音、明るい = 中音、白に近い = 高音）。
  /// 求めていない部分（打ち切られた長い曲の後半）は 1 色の棒。まだ鳴っていない側は暗く
  void _drawBands(Canvas canvas, Size size, double posX, bool isDark, int totalMs) {
    final b = bands!;
    final data = waveform!;
    final vpWidth = viewEnd - viewStart;
    final midY = size.height / 2;
    final maxBarH = size.height * 0.42;
    double msAt(double x) => (viewStart + x / size.width * vpWidth) * totalMs;
    for (var x = 0.0; x < size.width; x += _bandStep) {
      final t0 = msAt(x), t1 = msAt(x + _bandStep);
      final v = b.maxIn(t0, t1);
      final cx = x + _bandStep / 2;
      if (v != null) {
        BandBars.paint(canvas,
            centerX: cx,
            width: _bandStep * 0.8,
            midY: midY,
            maxHalfHeight: maxBarH,
            bands: v,
            palette: BandPalette.green,
            opacity: 0.9,
            dim: cx > posX,
            light: !isDark);
      } else {
        final i = (t0 / totalMs * data.length).floor().clamp(0, data.length - 1);
        canvas.drawRect(
          Rect.fromCenter(
              center: Offset(cx, midY),
              width: _bandStep * 0.8,
              height: max(data[i] * maxBarH, 1.0) * 2),
          Paint()..color = AppTheme.accentGreen.withValues(alpha: 0.5),
        );
      }
    }
  }

  void _drawWaveform(
    Canvas canvas,
    Size size,
    double posX,
    bool isDark,
  ) {
    final data = waveform!;
    final barCount = data.length;
    final vpWidth = viewEnd - viewStart;
    final midY = size.height / 2;
    final maxBarH = size.height * 0.42;

    final startIdx = max(0, (viewStart * barCount).floor() - 1);
    final endIdx = min(barCount, (viewEnd * barCount).ceil() + 1);

    // Waveform uses accent green color (not B color)
    const waveColorDark = AppTheme.accentGreen;
    const waveColorLight = Color(0xFF00A86B);

    for (var i = startIdx; i < endIdx; i++) {
      final normPos = i / barCount;
      final normEnd = (i + 1) / barCount;

      final x = ((normPos - viewStart) / vpWidth) * size.width;
      final xEnd = ((normEnd - viewStart) / vpWidth) * size.width;
      final barW = xEnd - x;

      if (x + barW < 0 || x > size.width) continue;

      final h = max(data[i] * maxBarH, 1.0);

      // Alpha based on position only: before = 0.5, after = 0.25
      final alpha = x <= posX ? 0.5 : 0.25;
      final color = isDark
          ? waveColorDark.withValues(alpha: alpha)
          : waveColorLight.withValues(alpha: alpha);

      final gapW = barW * 0.8;
      final gapX = x + barW * 0.1;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(gapX + gapW / 2, midY),
            width: max(gapW, 1.0),
            height: h * 2,
          ),
          Radius.circular(max(gapW / 2, 0.5)),
        ),
        Paint()..color = color,
      );
    }
  }

  void _drawMinimalTrack(
    Canvas canvas,
    Size size,
    double posX,
    bool isDark,
  ) {
    final midY = size.height / 2;
    const trackH = 6.0;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(0, midY - trackH / 2, size.width, midY + trackH / 2),
        const Radius.circular(3),
      ),
      Paint()
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.grey.shade400,
    );

    if (posX > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
              0, midY - trackH / 2, posX.clamp(0, size.width), midY + trackH / 2),
          const Radius.circular(3),
        ),
        Paint()
          ..color = isDark
              ? AppTheme.accentGreen.withValues(alpha: 0.5)
              : const Color(0xFF00A86B).withValues(alpha: 0.5),
      );
    }
  }

  void _drawSectionMarker(Canvas canvas, Size size, double x, SectionMarker m) {
    final color = m.isKey ? AppTheme.mixLineColor : AppTheme.accentGreen;
    final dash = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = 1.5;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, min(size.height, y + 3)), dash);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: m.label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width + 8, h = tp.height + 2;
    // テンポは下端、キーはその上の段（同じ位置で両方変わっても重ならない）
    final y = size.height - h - 2 - (m.isKey ? h + 2 : 0);
    final left = (x + 2).clamp(0.0, max(0.0, size.width - w));
    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left.toDouble(), y, w, h), const Radius.circular(5));
    canvas.drawRRect(rect, Paint()..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    tp.paint(canvas, Offset(left.toDouble() + 4, y + 1));
  }

  void _drawMarkerLine(
    Canvas canvas,
    Size size,
    double x,
    String label,
    Color color, {
    bool labelAtBottom = false,
  }) {
    drawPointLine(canvas, Offset(x, 0), Offset(x, size.height), color);

    // 札: AB 編集の行と同じ作り（色を薄く敷いて、文字は色そのもの）。
    // 波形の上でも読めるよう、下に暗い地を敷いて細い縁取りを付ける
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final labelW = tp.width + 10;
    final labelH = tp.height + 4;
    final labelX = (x - labelW / 2).clamp(0.0, size.width - labelW);
    final labelY = labelAtBottom ? size.height - labelH - 2 : 2.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(labelX, labelY, labelW, labelH),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.black.withValues(alpha: 0.35));
    canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    tp.paint(canvas, Offset(labelX + 5, labelY + 2));
  }

  @override
  bool shouldRepaint(covariant _WaveformSeekbarPainter old) =>
      old.brightness != brightness ||
      old.position != position ||
      old.duration != duration ||
      old.pointA != pointA ||
      old.pointB != pointB ||
      old.loopEnabled != loopEnabled ||
      old.waveform != waveform ||
      old.viewStart != viewStart ||
      old.viewEnd != viewEnd ||
      !listEquals(old.mixRanges, mixRanges) ||
      !listEquals(old.beats, beats) ||
      !listEquals(old.markers, markers) ||
      old.bands != bands;
}

// =============================================================================
// Mini-map painter (full overview)
// =============================================================================

class _MinimapPainter extends CustomPainter {
  final List<double>? waveform;
  final double viewStart;
  final double viewEnd;
  final Duration position;
  final Duration duration;
  final Duration? pointA;
  final Duration? pointB;
  final bool loopEnabled;
  final Brightness brightness;

  _MinimapPainter({
    required this.waveform,
    required this.viewStart,
    required this.viewEnd,
    required this.position,
    required this.duration,
    required this.pointA,
    required this.pointB,
    required this.loopEnabled,
    required this.brightness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final totalMs = duration.inMilliseconds;

    // Background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..color = isDark ? const Color(0xFF0A0A14) : const Color(0xFFD0D0D0),
    );

    if (totalMs == 0) return;

    double toX(Duration d) =>
        (d.inMilliseconds / totalMs).clamp(0.0, 1.0) * size.width;

    // Minimap waveform (accent green)
    if (waveform != null && waveform!.isNotEmpty) {
      final data = waveform!;
      final midY = size.height / 2;
      final maxH = size.height * 0.4;
      final targetBars = (size.width / 2).ceil();
      final step = max(1, (data.length / targetBars).ceil());

      for (var i = 0; i < data.length; i += step) {
        var maxVal = 0.0;
        final end = min(i + step, data.length);
        for (var j = i; j < end; j++) {
          if (data[j] > maxVal) maxVal = data[j];
        }
        final x = (i / data.length) * size.width;
        final w = (step / data.length) * size.width;
        final h = max(maxVal * maxH, 0.5);

        canvas.drawRect(
          Rect.fromCenter(
              center: Offset(x + w / 2, midY),
              width: max(w, 1),
              height: h * 2),
          Paint()
            ..color = isDark
                ? AppTheme.accentGreen.withValues(alpha: 0.4)
                : const Color(0xFF00A86B).withValues(alpha: 0.4),
        );
      }
    }

    // AB region highlight (show when both are set, regardless of loopEnabled)
    if (pointA != null && pointB != null) {
      canvas.drawRect(
        Rect.fromLTRB(toX(pointA!), 0, toX(pointB!), size.height),
        Paint()..color = AppTheme.pointBColor.withValues(alpha: 0.15),
      );
    }

    // A / B marker line (show when set)
    if (pointA != null) {
      final aX = toX(pointA!);
      drawPointLine(
          canvas, Offset(aX, 0), Offset(aX, size.height), AppTheme.pointAColor);
    }
    if (pointB != null) {
      final bX = toX(pointB!);
      drawPointLine(
          canvas, Offset(bX, 0), Offset(bX, size.height), AppTheme.pointBColor);
    }

    // Position line
    final ink = AppTheme.ink(brightness);
    final posX = toX(position);
    canvas.drawLine(
      Offset(posX, 0),
      Offset(posX, size.height),
      Paint()
        ..color = ink
        ..strokeWidth = 1,
    );

    // Viewport indicator
    final vpLeft = viewStart * size.width;
    final vpRight = viewEnd * size.width;
    canvas.drawRect(
      Rect.fromLTRB(vpLeft, 0, vpRight, size.height),
      Paint()..color = ink.withValues(alpha: isDark ? 0.12 : 0.06),
    );
    canvas.drawRect(
      Rect.fromLTRB(vpLeft, 0, vpRight, size.height),
      Paint()
        ..color = ink.withValues(alpha: isDark ? 0.5 : 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter old) =>
      old.brightness != brightness ||
      old.viewStart != viewStart ||
      old.viewEnd != viewEnd ||
      old.position != position ||
      old.duration != duration ||
      old.pointA != pointA ||
      old.pointB != pointB ||
      old.loopEnabled != loopEnabled ||
      old.waveform != waveform;
}

/// A/B 点の線。ガラス風に合わせて、細い芯の周りにほんのり同じ色を滲ませる
/// （以前は 1.5〜2.5px の不透明な 1 本線で、板の上で硬く見えた）
void drawPointLine(Canvas canvas, Offset top, Offset bottom, Color color) {
  canvas.drawLine(
    top,
    bottom,
    Paint()
      ..color = color.withValues(alpha: 0.22)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    top,
    bottom,
    Paint()
      ..color = color.withValues(alpha: 0.95)
      ..strokeWidth = 1.5,
  );
}

// =============================================================================
// 再利用する部品（プレイリストの重ね表示が、前曲用・次曲用の棒と時刻行を組むのに使う）
// =============================================================================

/// 細い棒のシークバー 1 本（4px の棒、進んだ分は緑、交差の範囲は紫、白い点が位置）。
/// どのプレイヤーにも縛られない: 位置・長さ・シーク先の処理は呼ぶ側が渡す。
/// [onSeek] が null なら見るだけ
class ThinSeekbar extends StatelessWidget {
  const ThinSeekbar({
    super.key,
    required this.position,
    required this.duration,
    this.mixRanges = const [],
    this.onSeek,
    this.height = defaultHeight,
    this.pointA,
    this.pointB,
    this.loopEnabled = false,
    this.advancing = false,
  });

  final Duration position;
  final Duration duration;
  final List<MixRange> mixRanges;

  /// この曲が今進んでいる（重ね表示の 2 本のどちらが鳴っているか見分けるため、
  /// 白丸に緑の光を付ける。交差中は両方）
  final bool advancing;
  final ValueChanged<Duration>? onSeek;
  final double height;

  /// 高さの既定（次曲の棒はこれ。前曲の棒は細く）
  static const defaultHeight = 28.0;
  final Duration? pointA;
  final Duration? pointB;
  final bool loopEnabled;

  @override
  Widget build(BuildContext context) {
    final onSeek = this.onSeek;
    final brightness = Theme.of(context).brightness;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          void seekTo(double x) {
            if (onSeek == null || duration.inMilliseconds == 0 || width <= 0) {
              return;
            }
            final norm = (x / width).clamp(0.0, 1.0);
            onSeek(Duration(
                milliseconds: (norm * duration.inMilliseconds).round()));
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onSeek == null ? null : (d) => seekTo(d.localPosition.dx),
            onHorizontalDragUpdate:
                onSeek == null ? null : (d) => seekTo(d.localPosition.dx),
            child: CustomPaint(
              size: Size(width, height),
              painter: _CompactSeekbarPainter(
                position: position,
                duration: duration,
                pointA: pointA,
                pointB: pointB,
                loopEnabled: loopEnabled,
                brightness: brightness,
                mixRanges: mixRanges,
                advancing: advancing,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 時刻行: 時刻は両端、開閉ボタンは真ん中（開くときも閉じるときも、重ね表示でも同じ場所）。
/// [leading]（倍率）は左の時刻のすぐ右、[trailing]（DJ・追従）は右の時刻のすぐ左に寄せる
/// （以前は開閉ボタンの両脇に寄せていた。2026-11-08 ユーザーの希望で端へ）
class SeekTimeRow extends StatelessWidget {
  const SeekTimeRow({
    super.key,
    required this.position,
    required this.duration,
    this.compact = false,
    this.onToggleCompact,
    this.leading,
    this.trailing,
  });

  final Duration position;
  final Duration duration;
  final bool compact;
  final VoidCallback? onToggleCompact;

  /// 左の時刻のすぐ右（倍率の −/＋）
  final Widget? leading;

  /// 右の時刻のすぐ左（プレイリストのデッキ、単体再生の「追従」）
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          fontFeatures: const [FontFeature('tnum')],
        );
    final leading = this.leading;
    final trailing = this.trailing;
    return SizedBox(
      height: 32,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              Text(TimeUtils.format(position), style: labelStyle),
              if (leading != null) ...[
                const SizedBox(width: AppSpacing.sm),
                leading,
              ],
              const Spacer(),
              if (trailing != null) ...[
                trailing,
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(TimeUtils.format(duration), style: labelStyle),
            ],
          ),
          if (onToggleCompact != null)
            IconButton(
              icon: Icon(compact ? Icons.unfold_more : Icons.unfold_less,
                  size: AppIconSizes.sm),
              onPressed: onToggleCompact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              visualDensity: VisualDensity.compact,
              tooltip: compact ? context.l10n.waveformView : context.l10n.compactView,
            ),
        ],
      ),
    );
  }
}

/// 倍率の「−」「数字」「＋」。枠で囲まず、数字の欄は幅を決めてあるので桁が変わっても
/// 全体の幅は変わらない（単体再生のズームとプレイリストの重ね表示の範囲で同じ見た目）
class ZoomStepper extends StatelessWidget {
  const ZoomStepper({
    super.key,
    required this.label,
    required this.onMinus,
    required this.onPlus,
    this.highlight = false,
    this.minusTooltip,
    this.plusTooltip,
  });

  /// 倍率の表示（「1.0x」「16x」など）
  final String label;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  /// 拡大しているとき（数字を緑に）
  final bool highlight;
  final String? minusTooltip;
  final String? plusTooltip;

  static const _buttonWidth = 26.0;
  static const _labelWidth = 36.0;
  static const width = _buttonWidth * 2 + _labelWidth;

  /// 倍率の表示（「1.0x」「16x」）
  static String labelOf(double zoom) => '${zoom.toStringAsFixed(zoom >= 10 ? 0 : 1)}x';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // IconButton は Material 3 の最小サイズ（40px）が効いて枠からはみ出すので、大きさを決めて置く
    Widget button(IconData icon, String? tooltip, VoidCallback? onTap) => SizedBox(
          width: _buttonWidth,
          height: 36,
          child: IconButton(
            icon: Icon(icon, size: AppIconSizes.s),
            tooltip: tooltip,
            onPressed: onTap,
            style: IconButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(_buttonWidth, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        );
    return SizedBox(
      width: width,
      child: Row(
        children: [
          button(Icons.remove, minusTooltip, onMinus),
          SizedBox(
            width: _labelWidth,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: textTheme.labelSmall?.copyWith(
                color: highlight ? AppTheme.accentGreen : null,
                fontFeatures: const [FontFeature('tnum')],
              ),
            ),
          ),
          button(Icons.add, plusTooltip, onPlus),
        ],
      ),
    );
  }
}
