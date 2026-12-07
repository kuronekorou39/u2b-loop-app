import '../../models/loop_region.dart';
import '../loop/region_sequence.dart';
import '../utils/id_generator.dart';
import 'chapter_parser.dart';

/// 区間を同じ長さに割る（練習の単位には長い区間を、拍子やビート解析に頼らず短くする）
class RegionSplitter {
  RegionSplitter._();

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
}
