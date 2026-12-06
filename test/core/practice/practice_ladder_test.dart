import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/practice/practice_ladder.dart';

void main() {
  const p = LadderParams();

  /// [results] を順に当てはめる（true = ミス）。最後の状態と、起きたことの列を返す
  ({LadderState state, List<LadderEvent> events}) run(
    LadderState from,
    List<bool> results, {
    LadderParams params = p,
  }) {
    var s = from;
    final events = <LadderEvent>[];
    for (final miss in results) {
      final step = PracticeLadder.apply(s, miss: miss, p: params);
      s = step.state;
      events.add(step.event);
    }
    return (state: s, events: events);
  }

  const clean3 = [false, false, false];

  group('覚えるフェーズ', () {
    test('最初は見本あり・開始速度', () {
      final s = LadderState.initial(p);
      expect(s.stage, PracticeStage.withModel);
      expect(s.phase, PracticePhase.learn);
      expect(s.rate, 0.6);
      expect(s.stage.number, 1);
    });

    test('連続 3 回成功で見本を 1 つ外す', () {
      final r = run(LadderState.initial(p), clean3);
      expect(r.events, [LadderEvent.none, LadderEvent.none, LadderEvent.stageUp]);
      expect(r.state.stage, PracticeStage.audioOnly);
      expect(r.state.cleanStreak, 0);
      expect(r.state.rate, 0.6);
    });

    test('ミスを挟むと連続成功は数え直し', () {
      final r = run(LadderState.initial(p), [false, false, true, false, false]);
      expect(r.state.stage, PracticeStage.withModel);
      expect(r.state.cleanStreak, 2);
      expect(r.state.missStreak, 0);
    });

    test('見本なしで 3 回成功すると速くするフェーズへ', () {
      final r = run(LadderState.initial(p), [...clean3, ...clean3, ...clean3]);
      expect(r.events.last, LadderEvent.enterSpeedPhase);
      expect(r.state.stage, PracticeStage.solo);
      expect(r.state.phase, PracticePhase.speed);
      expect(r.state.rate, 0.6);
    });

    test('ミスが続いても速度は下げない', () {
      final r = run(LadderState.initial(p), [true, true, true]);
      expect(r.state.rate, 0.6);
      expect(r.events, everyElement(LadderEvent.none));
    });

    test('見本ありではミスが 4 回続いても戻る先が無い', () {
      final r = run(LadderState.initial(p), [true, true, true, true]);
      expect(r.state.stage, PracticeStage.withModel);
      expect(r.state.missStreak, 4);
    });

    test('連続 4 回ミスで見本を 1 つ戻す', () {
      final r = run(
          LadderState.initial(p), [...clean3, ...clean3, true, true, true, true]);
      expect(r.events.last, LadderEvent.stageDown);
      expect(r.state.stage, PracticeStage.audioOnly);
      expect(r.state.phase, PracticePhase.learn);
      expect(r.state.missStreak, 0);
    });
  });

  group('速くするフェーズ', () {
    final solo = LadderState.soloAt(0.6);

    test('連続 3 回成功で速度を 1 段上げる', () {
      final r = run(solo, clean3);
      expect(r.events.last, LadderEvent.rateUp);
      expect(r.state.rate, 0.65);
      expect(r.state.cleanStreak, 0);
    });

    test('何段上げても誤差がたまらず、目標速度で止まる', () {
      final r = run(solo, [for (var i = 0; i < 8; i++) ...clean3]);
      expect(r.state.rate, 1.0);
      expect(r.state.mastered, isFalse);
    });

    test('目標速度で連続 3 回成功すると習得', () {
      final r = run(LadderState.soloAt(1.0), clean3);
      expect(r.events.last, LadderEvent.mastered);
      expect(r.state.mastered, isTrue);
    });

    test('習得したあとは何も変わらない', () {
      final done = run(LadderState.soloAt(1.0), clean3).state;
      final r = run(done, [true, true, true, true, false]);
      expect(r.state, done);
      expect(r.events, everyElement(LadderEvent.none));
    });

    test('連続 2 回ミスで速度を 1 段下げる', () {
      final r = run(LadderState.soloAt(0.8), [true, true]);
      expect(r.events, [LadderEvent.none, LadderEvent.rateDown]);
      expect(r.state.rate, 0.75);
      expect(r.state.stage, PracticeStage.solo);
    });

    test('最低速度より下げない', () {
      final r = run(LadderState.soloAt(0.25), [true, true]);
      expect(r.state.rate, 0.25);
      expect(r.events, everyElement(LadderEvent.none));
    });

    test('速度を下げてもミスが続けば、連続 4 回で映像なしに戻す', () {
      final r = run(LadderState.soloAt(0.8), [true, true, true, true]);
      expect(r.events, [
        LadderEvent.none,
        LadderEvent.rateDown,
        LadderEvent.none,
        LadderEvent.stageDown,
      ]);
      expect(r.state.stage, PracticeStage.audioOnly);
      expect(r.state.phase, PracticePhase.speed);
      expect(r.state.rate, 0.75);
      expect(r.state.missStreak, 0);
    });

    test('途中で成功すると連続ミスは数え直し', () {
      final r = run(LadderState.soloAt(0.8), [true, true, false, true, true]);
      expect(r.state.stage, PracticeStage.solo);
      expect(r.state.rate, 0.7);
    });

    test('戻った映像なしで 3 回成功すると、その速度のまま見本なしへ', () {
      final back = run(LadderState.soloAt(0.8), [true, true, true, true]).state;
      final r = run(back, clean3);
      expect(r.events.last, LadderEvent.stageUp);
      expect(r.state.stage, PracticeStage.solo);
      expect(r.state.phase, PracticePhase.speed);
      expect(r.state.rate, 0.75);
    });

    test('戻った映像なしでは、それ以上見本を戻さず速度だけ下げる', () {
      final back = run(LadderState.soloAt(0.8), [true, true, true, true]).state;
      final r = run(back, [true, true, true, true]);
      expect(r.state.stage, PracticeStage.audioOnly);
      expect(r.state.rate, 0.65);
    });
  });

  test('調整値を変えられる', () {
    const quick = LadderParams(
        startRate: 0.5, targetRate: 0.7, rateStep: 0.1, cleanToAdvance: 2);
    final r = run(
      LadderState.initial(quick),
      // 覚える 2 × 3、速度 0.5 → 0.6 → 0.7、目標で 2
      [for (var i = 0; i < 12; i++) false],
      params: quick,
    );
    expect(r.state.mastered, isTrue);
    expect(r.state.rate, 0.7);
  });
}
