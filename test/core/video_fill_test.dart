import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/video_fill.dart';

void main() {
  group('alignmentFor', () {
    // 回した後の画面で、上端（-1）がちゃんと上に来るか。実際に組んで確かめる
    for (final turns in [0, 1, 2, 3]) {
      testWidgets('$turns 回まわした映像でも、-1 は画面での上端', (tester) async {
        // 画面では 90×160。回す前の映像の中で、画面の上端に来る端に印を置く
        final sideways = turns.isOdd;
        const mark = Key('mark');
        final markAt = [
          Alignment.topCenter,
          Alignment.centerLeft,
          Alignment.bottomCenter,
          Alignment.centerRight,
        ][turns];
        await tester.pumpWidget(Center(
          child: SizedBox(
            width: 90,
            height: 50,
            child: RotatedBox(
              quarterTurns: turns,
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: VideoFill.alignmentFor(-1, turns),
                child: SizedBox(
                  width: sideways ? 160 : 90,
                  height: sideways ? 90 : 160,
                  child: Align(
                    alignment: markAt,
                    child: const SizedBox(key: mark, width: 10, height: 10),
                  ),
                ),
              ),
            ),
          ),
        ));
        final frame = tester.getRect(find.byType(RotatedBox));
        expect(tester.getRect(find.byKey(mark)).top, closeTo(frame.top, 0.01));
      });
    }
  });

  test('指に付いて動き、端で止まる', () {
    // 横 90 に合わせると縦 160。枠は 60 なので 100 隠れている
    double drag(double y, double dy) => VideoFill.drag(y, dy,
        box: const Size(90, 60), videoAspect: 9 / 16);
    expect(drag(0, 50), -1); // 下へ 50 引くと上端
    expect(drag(0, -25), 0.5);
    expect(drag(0, 500), -1);
    // はみ出していなければ動かない
    expect(
        VideoFill.drag(0, 10, box: const Size(90, 200), videoAspect: 9 / 16), 0);
  });
}
