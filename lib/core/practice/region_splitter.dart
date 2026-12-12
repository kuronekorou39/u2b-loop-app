import '../l10n.dart';
import '../../models/loop_region.dart';
import '../loop/region_sequence.dart';
import '../utils/id_generator.dart';
import 'chapter_parser.dart';

/// 区間を練習の単位に割る。同じ長さに割る（拍子やビート解析に頼らない）か、小節で割る
class RegionSplitter {
  RegionSplitter._();

  /// 小節で割るときの拍子（1 小節の拍数）の候補
  static const meters = [3, 4];

  /// 小節で割るときの、1 つの区間の小節数の候補
  static const barCounts = [1, 2, 4];

  /// 割れる数の候補
  static const counts = [2, 3, 4];

  /// [region] の A〜B を [count] 等分した区間。名前は「Part 2 (1/4)」の形。
  /// A・B がそろっていない区間や、割ると 1 つが 1 秒に満たない区間は空を返す
  static List<LoopRegion> equal(LoopRegion region, int count) {
    if (count < 2 || !RegionSequence.isPlayable(region)) return const [];
    final a = region.pointAMs!, b = region.pointBMs!;
    if ((b - a) ~/ count < 1000) return const [];
    return [
      for (var i = 0; i < count; i++)
        LoopRegion(
          id: IdGenerator.next(),
          name: ChapterParser.fitName(region.name, ' (${i + 1}/$count)'),
          pointAMs: a + (b - a) * i ~/ count,
          // 最後は端数を残さず元の B に合わせる
          pointBMs: i == count - 1 ? b : a + (b - a) * (i + 1) ~/ count,
        ),
    ];
  }

  /// [region] の A〜B を、A から数えて [barsPerChunk] 小節ごとに割った区間。
  /// 名前は「3-4小節」の形（A から数えた小節の番号）。
  ///
  /// 小節の頭は解析に頼らず A とする（A を弾き始めに合わせて使う）。[beatOffsetMs]（拍の格子の
  /// 最初の拍）があれば、切れ目を A に一番近い拍の頭から数えて拍に乗せる。
  /// つなぎ目でつまずきやすいので、各区間の B は次の区間の最初の 1 拍まで含める。
  /// 終わりの余りが 1 小節に満たなければ、前の区間に含める。
  /// 割っても 1 つにしかならない区間は空を返す
  static List<LoopRegion> bars(
    LoopRegion region, {
    required double periodMs,
    double? beatOffsetMs,
    required int beatsPerBar,
    required int barsPerChunk,
  }) {
    if (periodMs <= 0 ||
        beatsPerBar < 1 ||
        barsPerChunk < 1 ||
        !RegionSequence.isPlayable(region)) {
      return const [];
    }
    final a = region.pointAMs!, b = region.pointBMs!;
    final barMs = periodMs * beatsPerBar;
    final chunkMs = barMs * barsPerChunk;
    final origin = beatOffsetMs == null
        ? a.toDouble()
        : beatOffsetMs + ((a - beatOffsetMs) / periodMs).round() * periodMs;

    // 切れ目（2 つ目以降の区間の頭）。後ろに 1 小節も残らない切れ目は置かない
    final cuts = <double>[
      for (var t = origin + chunkMs; t + barMs <= b; t += chunkMs) t,
    ];
    if (cuts.isEmpty) return const [];

    final totalBars = ((b - origin) / barMs).ceil();
    final starts = [a.toDouble(), ...cuts];
    return [
      for (var i = 0; i < starts.length; i++)
        LoopRegion(
          id: IdGenerator.next(),
          name: _barName(i * barsPerChunk + 1,
              i == starts.length - 1 ? totalBars : (i + 1) * barsPerChunk),
          pointAMs: starts[i].round(),
          pointBMs: i == starts.length - 1
              ? b
              : (starts[i + 1] + periodMs).round().clamp(0, b),
        ),
    ];
  }

  static String _barName(int first, int last) =>
      first == last
          ? L10n.current.barName(first)
          : L10n.current.barRangeName(first, last);
}
