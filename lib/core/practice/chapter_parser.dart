import '../l10n.dart';
import '../constants.dart';

/// 動画のチャプター 1 つ。[endMs] は次のチャプターの頭（最後は動画の終わり。長さが分からなければ null）
typedef Chapter = ({String name, int startMs, int? endMs});

/// 動画の説明文にある時刻の行（`00:25 - Part 2` など）からチャプターを読む。
///
/// 時刻が行の頭にある形と、行の終わりにある形（`Part 2 0:25`）を読む。
/// 時刻が前の行より進んでいない行と、動画の長さを超える行は捨てる。
/// 時刻の行が 1 つだけなら、チャプターではなく文中の時刻とみなして空を返す
class ChapterParser {
  ChapterParser._();

  static const _time = r'(?:(\d{1,2}):)?(\d{1,2}):(\d{2})';
  static const _sep = r'[\s\-–—:|・]*';
  static final _leading =
      RegExp('^\\s*[\\[(（]?$_time[\\])）]?$_sep(.*?)\\s*\$');
  static final _trailing =
      RegExp('^\\s*(.*?)$_sep[\\[(（]?$_time[\\])）]?\\s*\$');

  static List<Chapter> parse(String description, {required int durationMs}) {
    final marks = <({String name, int startMs})>[];
    for (final line in description.split('\n')) {
      final mark = _parseLine(line);
      if (mark == null) continue;
      if (durationMs > 0 && mark.startMs >= durationMs) continue;
      if (marks.isNotEmpty && mark.startMs <= marks.last.startMs) continue;
      marks.add(mark);
    }
    if (marks.length < 2) return const [];

    final used = <String, int>{};
    return [
      for (var i = 0; i < marks.length; i++)
        (
          name: _uniqueName(
              marks[i].name.isEmpty ? L10n.current.chapterDefaultName(i + 1) : marks[i].name, used),
          startMs: marks[i].startMs,
          endMs: i + 1 < marks.length
              ? marks[i + 1].startMs
              : (durationMs > 0 ? durationMs : null),
        ),
    ];
  }

  static ({String name, int startMs})? _parseLine(String line) {
    var m = _leading.firstMatch(line);
    if (m != null) return (name: m.group(4)!.trim(), startMs: _ms(m, 1));
    m = _trailing.firstMatch(line);
    if (m != null) return (name: m.group(1)!.trim(), startMs: _ms(m, 2));
    return null;
  }

  /// [first] 番目のグループから 時:分:秒
  static int _ms(RegExpMatch m, int first) {
    final h = int.parse(m.group(first) ?? '0');
    final min = int.parse(m.group(first + 1)!);
    final s = int.parse(m.group(first + 2)!);
    return ((h * 60 + min) * 60 + s) * 1000;
  }

  /// 区間名の長さに収め、同じ名前の 2 つ目からは「Part 4 (2)」のように番号を付ける
  static String _uniqueName(String name, Map<String, int> used) {
    final count = used.update(name, (n) => n + 1, ifAbsent: () => 1);
    return fitName(name, count == 1 ? '' : ' ($count)');
  }

  /// [base] に [suffix] を付けて区間名の上限に収める（削るのは [base] の側）
  static String fitName(String base, String suffix) {
    final room = AppLimits.regionNameMaxLength - suffix.length;
    final head = base.length > room ? base.substring(0, room).trimRight() : base;
    return '$head$suffix';
  }
}
