import 'package:flutter/foundation.dart';

import '../../core/storage/app_boxes.dart';

/// 映像と音声がずれたときの記録。いつ起きるか分からないので、アプリを閉じても残す。
/// 「高音質のログ」の先頭に出る（HqAudioLogDialog）
class AvSyncLog {
  AvSyncLog._();

  static const _maxEvents = 8;
  static const _maxRecords = 20;

  /// ずれの直前に何があったか（位置の飛び・アプリの前面と裏の切り替え）
  static final List<String> _events = [];

  static String _time(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  static void note(String what) {
    _events.add('${_time(DateTime.now())} $what');
    if (_events.length > _maxEvents) _events.removeAt(0);
  }

  static List<String> get records {
    try {
      return (AppBoxes.settings.get(SettingsKeys.avSyncLog) as List?)
              ?.cast<String>() ??
          const [];
    } catch (_) {
      return const []; // box が開いていない（テスト・起動直後）
    }
  }

  static void record(String message) {
    debugPrint('[AvSync] $message');
    final now = DateTime.now();
    final line = '[ずれ] ${now.month}/${now.day} ${_time(now)} $message'
        '${_events.isEmpty ? '' : '\n  直前: ${_events.join(' / ')}'}';
    try {
      final all = [...records, line];
      AppBoxes.settings.put(SettingsKeys.avSyncLog,
          all.sublist(all.length > _maxRecords ? all.length - _maxRecords : 0));
    } catch (_) {}
  }
}
