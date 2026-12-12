import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/storage/app_boxes.dart';
import '../core/ui/app_snack_bar.dart';
import '../models/loop_item.dart';
import '../services/audio_analysis_service.dart';
import '../services/waveform_service.dart';
import 'data_provider.dart';
import 'player_provider.dart';

/// 曲の大きさ（音量正規化用）をまとめて測っている間の進み具合。null = 動いていない
@immutable
class LoudnessScanState {
  const LoudnessScanState({required this.total, required this.done});

  /// 測る曲数と、終わった曲数（測れなかった曲も含む）
  final int total;
  final int done;
}

/// 音量正規化のために、まだ大きさを測っていない曲を裏で 1 曲ずつ測る。
///
/// 大きさは音声をデコードしたときにしか分からないので、開いたことのない曲・保存した
/// 波形しか無い曲は測れていない。測っていない曲は補正なしで鳴り、プレイリストの中で
/// 揃う曲と揃わない曲が混ざる。正規化をオンにしたとき・オンのままプレイリストを開いた
/// ときにここで残りを測る。YouTube へは並べて取りに行かず、間を空ける
final loudnessScanProvider =
    StateNotifierProvider<LoudnessScanNotifier, LoudnessScanState?>(
        (ref) => LoudnessScanNotifier(ref));

/// 1 曲を測って保存する。テストで差し替える
typedef MeasureLoudness = Future<void> Function(LoopItem item);

class LoudnessScanNotifier extends StateNotifier<LoudnessScanState?> {
  LoudnessScanNotifier(this._ref,
      {MeasureLoudness? measure, this.pause = const Duration(seconds: 2)})
      : _measureOverride = measure,
        super(null);

  final Ref _ref;
  final MeasureLoudness? _measureOverride;

  /// ネットから取る曲のあとに空ける間
  final Duration pause;

  final _queue = <String>[];
  bool _stopping = false;

  /// この起動中に測れなかった曲（開けない動画など）。開くたびに取りに行かない
  final _failed = <String>{};

  /// 測れる曲か: 波形を作らない長さの曲（30 分超）は測れない
  static bool measurable(LoopItem item) =>
      !WaveformService.tooLongForWaveform(durationMs: item.durationMs);

  /// [items] のうち、測れる曲の数と測ってある曲の数（タイルの「12 / 20 曲」）
  static ({int measured, int total}) coverage(Iterable<LoopItem> items) {
    var measured = 0, total = 0;
    final seen = <String>{};
    for (final item in items) {
      if (!seen.add(item.id) || !measurable(item)) continue;
      total++;
      if (item.loudnessDb != null) measured++;
    }
    return (measured: measured, total: total);
  }

  Future<void> _measure(LoopItem item) {
    final override = _measureOverride;
    if (override != null) return override(item);
    final items = _ref.read(loopItemsProvider.notifier);
    return WaveformService().generateForVideoSource(
      AudioAnalysisService.sourceFor(item),
      _ref.read(youtubeServiceProvider),
      // 未解析ならテンポ/キーの解析もこのデコードに相乗りさせる
      onPcm: AudioAnalysisService.sinkFor(items, item),
      onLoudness: (db) => items.saveLoudness(item.id, db),
      needLoudness: true,
      cacheKey: item.id,
      force: true,
    );
  }

  /// [items] のうち、まだ測っていない曲を測り始める（動いていれば列に足す）
  void start(Iterable<LoopItem> items) {
    final running = state != null;
    var added = 0;
    for (final item in items) {
      if (item.loudnessDb != null ||
          !measurable(item) ||
          _failed.contains(item.id) ||
          _queue.contains(item.id)) {
        continue;
      }
      _queue.add(item.id);
      added++;
    }
    if (added == 0) return;
    _stopping = false;
    final s = state;
    state = LoudnessScanState(
        total: (s?.total ?? 0) + added, done: s?.done ?? 0);
    if (!running) _run();
  }

  /// やめる（いまの曲が終わったら止まる）
  void stop() {
    if (state == null) return;
    _stopping = true;
    _queue.clear();
  }

  Future<void> _run() async {
    var measured = 0, failed = 0;
    while (_queue.isNotEmpty && !_stopping) {
      final id = _queue.removeAt(0);
      // 待っている間に再生側が測っていることがあるので取り直す
      final item = AppBoxes.loopItems.get(id);
      var network = false;
      if (item != null && item.loudnessDb == null) {
        network = item.isYouTube && !item.isCached;
        try {
          await _measure(item);
        } catch (e) {
          // 再生側が別の波形を頼むと中止される（WaveformCancelled）。測れなかった曲として残す
          debugPrint('[LoudnessScan] ${item.id}: $e');
        }
        if (!mounted) return;
        if (AppBoxes.loopItems.get(id)?.loudnessDb != null) {
          measured++;
        } else {
          _failed.add(id);
          failed++;
        }
      }
      final s = state;
      if (s != null) {
        state = LoudnessScanState(total: s.total, done: s.done + 1);
      }
      if (network && _queue.isNotEmpty && !_stopping) {
        await Future<void>.delayed(pause);
        if (!mounted) return;
      }
    }
    final stopped = _stopping;
    _stopping = false;
    state = null;
    if (stopped || measured + failed == 0) return;
    AppToast.instance.show(AppSnackBar.success(
      failed > 0
          ? L10n.current.withNote(L10n.current.loudnessDone(measured),
              L10n.current.loudnessFailed(failed))
          : L10n.current.loudnessDone(measured),
    ));
  }
}
