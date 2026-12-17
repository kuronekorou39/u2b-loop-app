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

  /// [index] の区間と、その手前に続けて置いた区間（前の B が次の A のすぐ近く）。時刻順。
  /// 続きを分けるときの手本にする
  static List<LoopRegion> referenceChain(List<LoopRegion> regions, int index) {
    if (index < 0 ||
        index >= regions.length ||
        !RegionSequence.isPlayable(regions[index])) {
      return const [];
    }
    final chain = [regions[index]];
    while (true) {
      final head = chain.first;
      final len = head.pointBMs! - head.pointAMs!;
      LoopRegion? prev;
      for (final r in regions) {
        if (chain.contains(r) || !RegionSequence.isPlayable(r)) continue;
        // 前の区間の B が、この区間の A の前後（長さの 1/4 まで）にある = 続けて置いたもの
        final gap = (r.pointBMs! - head.pointAMs!).abs();
        if (r.pointAMs! < head.pointAMs! && gap <= len / 4) {
          if (prev == null || r.pointAMs! > prev.pointAMs!) prev = r;
        }
      }
      if (prev == null) return chain;
      chain.insert(0, prev);
    }
  }

  /// 手で決めた区間 [refs]（[referenceChain]）を手本に、その後ろから [endMs] までを
  /// 同じ長さずつに分けた区間。
  ///
  /// 1 つの長さは手本の A から次の A まで（手本が 1 つなら A〜B）。手本同士が重なっていれば
  /// その重なりもまねる。切れ目は、前の切れ目から 1 つ分進めたあたりで一番強い音の立ち上がり
  /// （[riseNear]、前後 [windowMs] まで）に寄せる。寄せた切れ目から次を数えるので、
  /// 手で弾いた曲のテンポの揺れにもついていく。立ち上がりが見つからなければそのまま。
  /// 終わりの余りが半分に満たなければ前の区間に含める。名前は [name]（足す順の 0 から）
  static List<LoopRegion> follow(
    List<LoopRegion> refs, {
    required int endMs,
    double windowMs = 150,
    double? Function(double ms, double windowMs)? riseNear,
    required String Function(int i) name,
  }) {
    if (refs.isEmpty || refs.any((r) => !RegionSequence.isPlayable(r))) {
      return const [];
    }
    final last = refs.last;
    final lastLen = (last.pointBMs! - last.pointAMs!).toDouble();
    final chunk = refs.length >= 2
        ? (last.pointAMs! - refs.first.pointAMs!) / (refs.length - 1)
        : lastLen;
    if (chunk < 1000) return const [];
    final overlap = (lastLen - chunk).clamp(0.0, chunk / 2);

    double snap(double t) => riseNear?.call(t, windowMs) ?? t;

    // 最初の頭: 手本が 1 つなら手で決めた B そのまま、続いていれば見込みから寄せる
    final starts = <double>[
      refs.length >= 2
          ? snap(last.pointAMs! + chunk)
          : last.pointBMs!.toDouble(),
    ];
    while (starts.last + chunk * 1.5 <= endMs) {
      starts.add(snap(starts.last + chunk));
    }
    if (endMs - starts.last < chunk / 2) return const [];
    return [
      for (var i = 0; i < starts.length; i++)
        LoopRegion(
          id: IdGenerator.next(),
          name: name(i),
          pointAMs: starts[i].round(),
          pointBMs: i == starts.length - 1
              ? endMs
              : (starts[i + 1] + overlap).round().clamp(0, endMs),
        ),
    ];
  }

  static String _barName(int first, int last) =>
      first == last
          ? L10n.current.barName(first)
          : L10n.current.barRangeName(first, last);
}
