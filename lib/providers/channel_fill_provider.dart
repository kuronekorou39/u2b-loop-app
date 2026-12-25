import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/request_pacing.dart';
import '../models/loop_item.dart';
import '../services/channel_service.dart';
import 'data_provider.dart';
import 'thumbnail_queue_provider.dart';

/// チャンネル名を裏で集めている間の進み具合
@immutable
class ChannelFillState {
  const ChannelFillState({required this.done, required this.total});

  final int done;
  final int total;
}

/// 1 曲ぶんの取得。持ち主が無ければ null、通信できなければ例外。テストで差し替える
typedef FetchChannelName = Future<String?> Function(String videoId);

/// YouTube の曲のチャンネル名を、無いものから裏で集める（null = 集めるものが無い）。
///
/// サムネイルと同じく **1 件ずつ、[RequestPacing] の間隔を空けて取る（並列にしない）**。
/// サムネイルや曲の情報を取っている間は待つ。続きは「名前の無い曲」を数え直すだけで分かるので、
/// 途中でアプリを閉じても次の起動で続く
final channelFillProvider =
    StateNotifierProvider<ChannelFillNotifier, ChannelFillState?>((ref) {
  final notifier = ChannelFillNotifier(ref);
  // 曲が増えたら続きを始める
  ref.listen(loopItemsProvider, (_, _) => notifier.start());
  return notifier;
});

class ChannelFillNotifier extends StateNotifier<ChannelFillState?> {
  ChannelFillNotifier(
    this._ref, {
    FetchChannelName? fetch,
    RequestPacing? pacing,
    Future<void> Function(Duration)? wait,
    DateTime Function()? now,
  })  : _fetch = fetch ?? ChannelService.fetchName,
        _pacing = pacing ?? LoopItemsNotifier.requestPacing,
        _wait = wait ?? Future<void>.delayed,
        _now = now ?? DateTime.now,
        super(null);

  /// 続けてこの件数取れなければ休む（制限中・圏外で叩き続けない）
  static const failStreakLimit = 5;
  static const restAfterFailing = Duration(minutes: 10);

  /// 持ち主の無い応答がこれだけ続いたら、曲ではなく取り方の方がおかしいとみて、
  /// 「取れない曲」として残さない
  static const noOwnerStreakLimit = 10;

  /// ほかの取得が終わるのを待つ間隔
  static const _busyWait = Duration(seconds: 2);

  /// 「取得中」の件数がこの回数続けて同じなら、動いていないとみなす（約 1 分）
  static const _stuckAfterWaits = 30;

  /// 一覧へ反映する間隔（1 件ごとに並べ直すと重い）
  static const _saveInterval = Duration(seconds: 5);

  final Ref _ref;
  final FetchChannelName _fetch;
  final RequestPacing _pacing;
  final Future<void> Function(Duration) _wait;
  final DateTime Function() _now;

  /// 取れたがまだ保存していない名前（曲の ID → 名前）
  final _unsaved = <String, String>{};

  /// この起動ではもう取りに行かない曲
  final _skip = <String>{};

  /// 持ち主が返ってこなかった曲。ほかの曲は取れていれば「取れない曲」として残す
  final _noOwner = <String>[];

  /// この起動で 1 曲でも名前が取れたか（取り方は合っている）
  bool _anyFound = false;
  bool _running = false;
  DateTime? _restUntil;
  DateTime? _savedAt;

  List<LoopItem> _targets() => [
        for (final i in _ref.read(loopItemsProvider))
          if (i.videoId != null &&
              i.channelName == null &&
              i.isReady &&
              !_unsaved.containsKey(i.id) &&
              !_skip.contains(i.id))
            i,
      ];

  int _fetchingCount = 0;
  int _sameCountWaits = 0;

  /// サムネイルか曲の情報を取っている最中か。
  /// アプリを途中で閉じて「取得中」のまま残った曲があると永久に待つことになるので、
  /// 件数がしばらく変わらなければ動いていないとみなす
  bool _waitsForOthers() {
    if (_ref.read(thumbnailQueueProvider)?.running ?? false) return true;
    final count = _ref.read(loopItemsProvider).where((i) => i.isFetching).length;
    if (count == 0) return false;
    _sameCountWaits = count == _fetchingCount ? _sameCountWaits + 1 : 0;
    _fetchingCount = count;
    return _sameCountWaits < _stuckAfterWaits;
  }

  /// 名前の無い曲があれば集め始める（動いていれば何もしない）
  Future<void> start() async {
    final rest = _restUntil;
    if (_running || (rest != null && _now().isBefore(rest))) return;
    _running = true;
    var done = 0;
    var failStreak = 0;
    try {
      // 一覧の更新の知らせの最中に状態を変えないよう、1 拍おく
      await Future<void>.value();
      while (mounted) {
        final targets = _targets();
        if (targets.isEmpty) {
          if (_anyFound) _keepNoOwner();
          break;
        }
        state = ChannelFillState(done: done, total: done + targets.length);
        if (_waitsForOthers()) {
          await _wait(_busyWait);
          continue;
        }
        final item = targets.first;
        try {
          final name = await _fetch(item.videoId!);
          if (!mounted) return;
          failStreak = 0;
          if (name == null) {
            _skip.add(item.id);
            _noOwner.add(item.id);
            if (_noOwner.length >= noOwnerStreakLimit) {
              _noOwner.clear();
              _rest();
              break;
            }
          } else {
            _unsaved[item.id] = name;
            _anyFound = true;
            _keepNoOwner();
          }
        } catch (e) {
          debugPrint('[ChannelFill] 取れない: $e');
          if (!mounted) return;
          _skip.add(item.id);
          if (++failStreak >= failStreakLimit) {
            // 曲のせいではないので、休んだあとで取り直す
            _skip.clear();
            _rest();
            break;
          }
        }
        done++;
        final savedAt = _savedAt ??= _now();
        if (_now().difference(savedAt) >= _saveInterval) await _save();
        await _wait(_pacing.next());
      }
    } finally {
      if (mounted) await _save();
      _running = false;
      if (mounted) state = null;
    }
  }

  /// 持ち主の無かった曲を「取れない曲」（空の名前）として残し、次から聞かない
  void _keepNoOwner() {
    for (final id in _noOwner) {
      _unsaved[id] = '';
    }
    _noOwner.clear();
  }

  void _rest() => _restUntil = _now().add(restAfterFailing);

  Future<void> _save() async {
    _savedAt = null;
    if (_unsaved.isEmpty) return;
    final batch = Map<String, String>.of(_unsaved);
    await _ref.read(loopItemsProvider.notifier).saveChannelNames(batch);
    batch.keys.forEach(_unsaved.remove);
  }
}
