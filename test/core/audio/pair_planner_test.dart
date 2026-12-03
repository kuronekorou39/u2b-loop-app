import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/audio/beat_grid.dart';
import 'package:u2b_loop_app/core/audio/pair_planner.dart';
import 'package:u2b_loop_app/core/audio/track_shape.dart';

TrackShape shape({
  double start = 0,
  double end = 180000,
  IntroType intro = IntroType.cold,
  double? rise,
  EndingType ending = EndingType.hard,
  double exit = 178000,
  double? tailEnd,
}) =>
    TrackShape(
      songStartMs: start,
      songEndMs: end,
      intro: intro,
      riseMs: rise ?? start,
      ending: ending,
      exitMs: exit,
      tailEndMs: tailEnd ?? end,
      bodyLevel: 0.8,
    );

/// 格子なし（拍の揺れる曲）
PairSide side(TrackShape s, {BeatGrid? grid}) => PairSide(
      shape: s,
      gridAt: (_) => grid,
      barAnchorAt: (_) => 0,
      beatStartMs: s.songStartMs,
      beatEndMs: s.songEndMs,
    );

void main() {
  test('きっぱり終わる曲は、終わりまで聴かせてから次の曲を 100% で', () {
    final m = PairPlanner.plan(
      side(shape(exit: 178000, tailEnd: 180000)),
      side(shape()),
    );
    expect(m.kind, PairKind.afterEnding);
    expect(m.startMs, 178000);
    expect(m.cutMs, 180000);
    expect(m.inStartMs, 0);
    expect(m.inFull, isTrue);
    expect(m.inRate, 1);
  });

  test('余韻が長くても重ねるのは 3 秒まで、短くても 1 秒。余韻は直線で下げる', () {
    final long = PairPlanner.plan(
        side(shape(exit: 170000, tailEnd: 180000)), side(shape()));
    expect(long.fadeMs, PairPlanner.maxRingMs);
    final short = PairPlanner.plan(
        side(shape(exit: 179900, tailEnd: 180000)), side(shape()));
    expect(short.fadeMs, PairPlanner.minRingMs);
    expect(long.levels(0.8).out, closeTo(0.2, 1e-9));
  });

  test('きっぱり終わった後、イントロは長くても頭から', () {
    final out = side(shape());
    final shortIntro = PairPlanner.plan(
        out, side(shape(intro: IntroType.soft, rise: 10000)));
    expect(shortIntro.inStartMs, 0);
    final longIntro = PairPlanner.plan(
        out, side(shape(start: 2000, intro: IntroType.soft, rise: 42000)));
    expect(longIntro.inStartMs, 2000);
    expect(longIntro.inAtMs, 42000);
  });

  test('きっぱり終わる曲 → だんだん大きくなる曲: 前の曲の終わりより前には重ねず、坂を頭から', () {
    final m = PairPlanner.plan(
      side(shape(exit: 178000, tailEnd: 180000)),
      side(shape(intro: IntroType.ramp, rise: 5000)),
    );
    expect(m.kind, PairKind.afterEnding);
    expect(m.startMs, 178000);
    expect(m.inStartMs, 0);
    expect(m.cutMs, 180000);
    expect(m.levels(0).out, 1);
    expect(m.levels(0).in_, 1);
    expect(m.levels(1).out, closeTo(0, 1e-9));
  });

  test('アウトロにイントロを重ねる: 本体の終わりから始め、次の曲の本体の頭が切替点に来る', () {
    final m = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 150000)),
      side(shape(intro: IntroType.soft, rise: 9000)),
    );
    expect(m.kind, PairKind.blend);
    expect(m.startMs, 150000);
    expect(m.fadeMs, 9000);
    expect(m.inStartMs, 0);
    expect(m.inAtMs, 9000);
    expect(m.inFull, isFalse);
  });

  test('重ねる長さはイントロ・アウトロ・上限の一番短いもの', () {
    final shortTail = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 174000)),
      side(shape(intro: IntroType.soft, rise: 12000)),
    );
    expect(shortTail.fadeMs, 6000);
    expect(shortTail.inStartMs, 6000);
    final capped = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 140000)),
      side(shape(intro: IntroType.soft, rise: 30000)),
    );
    expect(capped.fadeMs, PairPlanner.maxBlendMs);
    expect(capped.inStartMs, 30000 - PairPlanner.maxBlendMs);
    final fade = PairPlanner.plan(
      side(shape(ending: EndingType.fade, exit: 140000)),
      side(shape(intro: IntroType.soft, rise: 30000)),
    );
    expect(fade.fadeMs, PairPlanner.maxFadeBlendMs);
  });

  test('だんだん大きくなる曲は、頭から鳴らすときだけ最初から 100%', () {
    final head = PairPlanner.plan(
      side(shape(ending: EndingType.fade, exit: 160000)),
      side(shape(intro: IntroType.ramp, rise: 6000)),
    );
    expect(head.kind, PairKind.blend);
    expect(head.inStartMs, 0);
    expect(head.inFull, isTrue);
    expect(head.levels(0).in_, 1);
    // 坂の途中から入るなら曲線で上げる
    final mid = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 160000)),
      side(shape(intro: IntroType.ramp, rise: 15000)),
    );
    expect(mid.inStartMs, greaterThan(0));
    expect(mid.inFull, isFalse);
    expect(mid.levels(0).in_, 0);
  });

  test('頭から全開の曲へは、アウトロを少し聴かせてから短く入れ替える', () {
    final m = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 160000)),
      side(shape()),
    );
    expect(m.kind, PairKind.dropIn);
    expect(m.startMs, 160000 + PairPlanner.dropHoldMs);
    expect(m.fadeMs, PairPlanner.dropFadeMs);
    expect(m.inStartMs, 0);
    expect(m.inFull, isTrue);
  });

  test('テンポが近く拍がはっきりした組は、小節で重ねてテンポを合わせる', () {
    const grid = BeatGrid(bpm: 120, offsetMs: 0, confidence: 1);
    const faster = BeatGrid(bpm: 126, offsetMs: 0, confidence: 1);
    final m = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 150100), grid: grid),
      side(shape(intro: IntroType.soft, rise: 12000), grid: faster),
    );
    expect(m.kind, PairKind.blend);
    expect(m.startMs, 150000); // 小節頭（2 秒ごと）へ寄せる
    expect(m.fadeMs % 2000, 0);
    expect(m.inRate, closeTo(120 / 126, 1e-9));
    expect(m.bassSwap, isTrue);
  });

  test('テンポが離れた組は合わせない', () {
    const grid = BeatGrid(bpm: 120, offsetMs: 0, confidence: 1);
    const far = BeatGrid(bpm: 150, offsetMs: 0, confidence: 1);
    final m = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 150000), grid: grid),
      side(shape(intro: IntroType.soft, rise: 12000), grid: far),
    );
    expect(m.inRate, 1);
    expect(m.bassSwap, isFalse);
    // どちらも拍がはっきりしているのにテンポが違うので、重ねは短く
    expect(m.fadeMs, lessThanOrEqualTo(PairPlanner.clashBlendMs));
  });

  test('拍の揺れる曲とは、テンポが違っても長く重ねてよい', () {
    const grid = BeatGrid(bpm: 120, offsetMs: 0, confidence: 1);
    final m = PairPlanner.plan(
      side(shape(ending: EndingType.outro, exit: 150000), grid: grid),
      side(shape(intro: IntroType.soft, rise: 12000)),
    );
    expect(m.kind, PairKind.blend);
    expect(m.fadeMs, greaterThan(PairPlanner.clashBlendMs));
  });
}
