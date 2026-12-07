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

  test('最初は見本あり・開始速度', () {
    final s = LadderState.initial(p);
    expect(s.stage, PracticeStage.withModel);
    expect(s.rate, 0.6);
    expect(s.mastered, isFalse);
  });

  test('連続 3 回成功で速度を 1 段上げる。段階は変えない', () {
    for (final stage in PracticeStage.values) {
      final r = run(LadderState(stage: stage, rate: 0.6), clean3);
      expect(r.state.stage, stage);
      expect(r.state.rate, 0.65);
      expect(r.state.cleanStreak, 0);
      expect(r.events.last, LadderEvent.rateUp);
    }
  });

  test('ミスを挟むと連続成功は数え直し', () {
    final r = run(LadderState.initial(p), [false, false, true, false, false]);
    expect(r.state.rate, 0.6);
    expect(r.state.cleanStreak, 2);
    expect(r.events, everyElement(LadderEvent.none));
  });

  test('何段上げても誤差がたまらず、目標速度で止まる', () {
    final r = run(LadderState.soloAt(0.6), List.filled(3 * 8, false));
    expect(r.state.rate, 1.0);
    expect(r.state.mastered, isFalse);
  });

  test('見本なしで、目標速度のまま連続 3 回成功すると習得', () {
    final r = run(LadderState.soloAt(1.0), clean3);
    expect(r.state.mastered, isTrue);
    expect(r.events.last, LadderEvent.mastered);
  });

  test('見本が残っている段階では、目標速度で成功を重ねても習得にしない（段階も変えない）', () {
    for (final stage in [PracticeStage.withModel, PracticeStage.audioOnly]) {
      final r = run(LadderState(stage: stage, rate: 1.0), [...clean3, false]);
      expect(r.state.stage, stage);
      expect(r.state.mastered, isFalse);
      expect(r.state.cleanStreak, 3);
      expect(r.events.sublist(2), [LadderEvent.atTarget, LadderEvent.atTarget]);
    }
  });

  test('習得したあとは何も変わらない', () {
    final mastered = run(LadderState.soloAt(1.0), clean3).state;
    final r = run(mastered, [true, true, false]);
    expect(r.state, mastered);
    expect(r.events, everyElement(LadderEvent.none));
  });

  test('連続 2 回ミスで速度を 1 段下げる。段階は変えない', () {
    for (final stage in PracticeStage.values) {
      final r = run(LadderState(stage: stage, rate: 0.8), [true, true]);
      expect(r.state.stage, stage);
      expect(r.state.rate, 0.75);
      expect(r.events, [LadderEvent.none, LadderEvent.rateDown]);
    }
  });

  test('ミスが続けば 2 回ごとに下げ続け、最低速度で止まる', () {
    final r = run(LadderState.soloAt(0.8), List.filled(4, true));
    expect(r.state.rate, 0.7);
    expect(r.state.stage, PracticeStage.solo);

    final low = run(LadderState.soloAt(0.25), List.filled(4, true));
    expect(low.state.rate, 0.25);
    expect(low.events, everyElement(LadderEvent.none));
  });

  test('途中で成功すると連続ミスは数え直し', () {
    final r = run(LadderState.soloAt(0.8), [true, false, true]);
    expect(r.state.rate, 0.8);
    expect(r.state.missStreak, 1);
  });

  test('段階を選び直すと、速度はそのままで連続回数と習得を数え直す', () {
    final mastered = run(LadderState.soloAt(1.0), clean3).state;
    final back = mastered.withStage(PracticeStage.audioOnly);
    expect(back, const LadderState(stage: PracticeStage.audioOnly, rate: 1.0));
  });

  test('調整値を変えられる', () {
    const quick = LadderParams(
        startRate: 0.5, rateStep: 0.1, cleanToAdvance: 2, missToSlowDown: 1);
    final up = run(LadderState.initial(quick), [false, false], params: quick);
    expect(up.state.rate, 0.6);
    final down = run(up.state, [true], params: quick);
    expect(down.state.rate, 0.5);
  });
}
