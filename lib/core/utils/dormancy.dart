import '../../models/loop_item.dart';

/// 長く聴いていない曲か（一覧で薄く出す。場所は変えない）
class Dormancy {
  Dormancy._();

  /// これだけ聴いていなければ薄くする
  static const after = Duration(days: 90);

  /// [trackingSince] は、聴いた日を記録し始めた日。それより前に聴いた曲は
  /// いつ聴いたか分からないので、その日に聴いたものとして数える
  /// （入れてすぐ、よく聴く曲まで薄くならないように）。一度も聴いていない曲は追加した日から
  static bool isDormant(LoopItem item,
      {required DateTime now, required DateTime trackingSince}) {
    final playedMs = item.lastPlayedAt;
    final neverPlayed = item.playCount == 0 && item.accumulatedPlayMs == 0;
    var last = playedMs != null
        ? DateTime.fromMillisecondsSinceEpoch(playedMs)
        : neverPlayed
            ? item.createdAt
            : trackingSince;
    if (item.createdAt.isAfter(last)) last = item.createdAt;
    return now.difference(last) > after;
  }
}
