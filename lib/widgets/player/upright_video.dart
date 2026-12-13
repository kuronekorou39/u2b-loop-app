import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../providers/player_provider.dart';

/// 鳴っているプレイヤーの映像を、正しい向きで出す。
/// 向きの直しが要るのは iOS だけ（[videoQuarterTurnsProvider]）
class UprightVideo extends ConsumerWidget {
  const UprightVideo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slot = ref.watch(activeSlotProvider);
    return RotatedBox(
      quarterTurns: ref.watch(videoQuarterTurnsProvider(slot)),
      child: Video(
        key: ValueKey(slot),
        controller: ref.watch(videoControllerProvider),
        controls: NoVideoControls,
        // 既定ではアプリが裏に回ると一時停止する。このアプリは裏でも鳴らすので切る
        // （iOS で PiP に入るたびに一瞬止まっていた。止まってから 0.5 秒後の再開で戻っていた）
        pauseUponEnteringBackgroundMode: false,
      ),
    );
  }
}
