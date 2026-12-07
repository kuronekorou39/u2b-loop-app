import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';

import '../core/audio/loudness.dart';
import '../core/practice/click_track.dart';
import '../providers/player_provider.dart';
import 'transition_sfx.dart';

final practiceClickProvider =
    Provider<PracticeClick>((ref) => PracticeClick(ref));

/// 練習の「見本なし」のクリック音を鳴らす。効果音用のプレイヤーを借りる
/// （練習は単体再生だけなので、曲の切り替えの効果音とは重ならない）
class PracticeClick {
  PracticeClick(this._ref);

  final Ref _ref;
  Timer? _timer;
  int _generation = 0;
  bool _opened = false;

  /// 最後に作ったクリック音（同じ条件なら作り直さない）
  String? _key;
  String? _path;

  /// 周の頭が [repStartsAt] に来るように、カウントインとクリックを鳴らす予約をする。
  /// 前の予約・鳴っている音は取り消す。
  /// カウントインは [repStartsAt] までに収まる拍数に減らす（周の間が短いとき）
  Future<void> schedule({
    required DateTime repStartsAt,
    required double? beatMs,
    required int countInBeats,
    required double repMs,
    required bool clicks,
    required double volume,
  }) async {
    cancel();
    final generation = _generation;
    final latency = TransitionSfx.startLatencyMs;
    final room =
        repStartsAt.difference(DateTime.now()).inMilliseconds - latency;
    final beats = beatMs == null || beatMs <= 0
        ? 0
        : (room / beatMs).floor().clamp(0, countInBeats);
    final track = ClickTrack.build(
        beatMs: beatMs, countInBeats: beats, repMs: repMs, clicks: clicks);
    if (track == null) return;

    try {
      final key = '$beatMs/$beats/$repMs/$clicks';
      if (key != _key || _path == null) {
        // 鳴っているファイルを書き換えないように、名前を交互に使う
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/practice_click_${generation % 2}.wav';
        await File(path).writeAsBytes(track.wav, flush: true);
        _key = key;
        _path = path;
      }
      if (generation != _generation) return;
      final player = _ref.read(sfxPlayerProvider);
      // 効果音の側が「開いてある」と思い込まないように捨てさせ、速度も 1 に戻す
      final sfx = _ref.read(transitionSfxProvider);
      await sfx.stop();
      await sfx.setRate(1);
      await player.setVolume(volume.clamp(0.0, Loudness.maxVolume));
      await player.open(Media(_path!), play: false);
      if (generation != _generation) return;
      _opened = true;
      final wait = repStartsAt.difference(DateTime.now()).inMilliseconds -
          track.leadMs -
          latency;
      _timer = Timer(Duration(milliseconds: wait < 0 ? 0 : wait.round()), () {
        if (generation == _generation) unawaited(player.play());
      });
    } catch (e) {
      debugPrint('[PracticeClick] クリック音を鳴らせない: $e');
    }
  }

  /// 予約を取り消し、鳴っていれば止める
  void cancel() {
    _generation++;
    _timer?.cancel();
    _timer = null;
    if (!_opened) return;
    _opened = false;
    try {
      unawaited(_ref.read(sfxPlayerProvider).pause());
    } catch (e) {
      debugPrint('[PracticeClick] クリック音を止められない: $e');
    }
  }
}
