import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../core/video_fill.dart';
import '../../providers/player_provider.dart';

/// 鳴っているプレイヤーの映像を、正しい向きで出す。
/// 向きの直しが要るのは iOS だけ（[videoQuarterTurnsProvider]）
class UprightVideo extends ConsumerWidget {
  const UprightVideo({super.key, this.fillY});

  /// 枠いっぱいに広げ、はみ出す分はこの位置を見せる（[VideoFill]）。null なら全体を収める
  final double? fillY;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slot = ref.watch(activeSlotProvider);
    final turns = ref.watch(videoQuarterTurnsProvider(slot));
    final y = fillY;
    return RotatedBox(
      quarterTurns: turns,
      child: Video(
        key: ValueKey(slot),
        controller: ref.watch(videoControllerProvider),
        controls: NoVideoControls,
        fit: y == null ? BoxFit.contain : BoxFit.cover,
        alignment:
            y == null ? Alignment.center : VideoFill.alignmentFor(y, turns),
        // 既定ではアプリが裏に回ると一時停止する。このアプリは裏でも鳴らすので切る
        // （iOS で PiP に入るたびに一瞬止まっていた。止まってから 0.5 秒後の再開で戻っていた）
        pauseUponEnteringBackgroundMode: false,
      ),
    );
  }
}
