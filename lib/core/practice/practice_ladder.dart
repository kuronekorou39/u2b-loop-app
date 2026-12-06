/// 練習モードの段階。見本を段階的に外していく
enum PracticeStage {
  /// 1: 映像も音も出す
  withModel,

  /// 2: 映像を隠し、音だけ出す
  audioOnly,

  /// 3: 映像も音も消す（自分だけで弾く）
  solo;

  /// 画面に出す番号（1〜3）
  int get number => index + 1;
}

/// 覚える（開始速度のまま見本を外す）→ 速くする（目標速度まで上げる）
enum PracticePhase { learn, speed }

/// 1 周の結果でラダーに起きたこと（画面の 1 行表示に使う）
enum LadderEvent {
  /// 連続回数が変わっただけ
  none,

  /// 見本を 1 つ外した（1 → 2、2 → 3）
  stageUp,

  /// 覚え終わって、速度を上げるフェーズに入った
  enterSpeedPhase,
  rateUp,
  rateDown,

  /// ミスが続いたので見本を 1 つ戻した
  stageDown,
  mastered,
}

/// ラダーの調整値。曲ごとに変えるのは開始速度と目標速度
class LadderParams {
  final double startRate;
  final double targetRate;
  final double rateStep;
  final double minRate;

  /// 次へ進むのに必要な連続成功回数
  final int cleanToAdvance;

  /// 速度を下げる連続ミス回数（この回数ごとに 1 段下げる）
  final int missToSlowDown;

  /// 見本を 1 つ戻す連続ミス回数
  final int missToStepBack;

  const LadderParams({
    this.startRate = 0.6,
    this.targetRate = 1.0,
    this.rateStep = 0.05,
    this.minRate = 0.25,
    this.cleanToAdvance = 3,
    this.missToSlowDown = 2,
    this.missToStepBack = 4,
  });
}

/// 1 つの練習対象（チャンク・つなぎ・通し）の進み具合
class LadderState {
  final PracticeStage stage;
  final PracticePhase phase;
  final double rate;
  final int cleanStreak;
  final int missStreak;
  final bool mastered;

  const LadderState({
    required this.stage,
    required this.phase,
    required this.rate,
    this.cleanStreak = 0,
    this.missStreak = 0,
    this.mastered = false,
  });

  /// 新しいチャンク: 見本ありで、開始速度から覚える
  factory LadderState.initial(LadderParams p) => LadderState(
        stage: PracticeStage.withModel,
        phase: PracticePhase.learn,
        rate: p.startRate,
      );

  /// もう覚えている範囲（つなぎ・通し）: 見本なしで、[rate] から速度だけ上げる
  factory LadderState.soloAt(double rate) => LadderState(
        stage: PracticeStage.solo,
        phase: PracticePhase.speed,
        rate: rate,
      );

  LadderState copyWith({
    PracticeStage? stage,
    PracticePhase? phase,
    double? rate,
    int? cleanStreak,
    int? missStreak,
    bool? mastered,
  }) =>
      LadderState(
        stage: stage ?? this.stage,
        phase: phase ?? this.phase,
        rate: rate ?? this.rate,
        cleanStreak: cleanStreak ?? this.cleanStreak,
        missStreak: missStreak ?? this.missStreak,
        mastered: mastered ?? this.mastered,
      );

  @override
  bool operator ==(Object other) =>
      other is LadderState &&
      other.stage == stage &&
      other.phase == phase &&
      other.rate == rate &&
      other.cleanStreak == cleanStreak &&
      other.missStreak == missStreak &&
      other.mastered == mastered;

  @override
  int get hashCode =>
      Object.hash(stage, phase, rate, cleanStreak, missStreak, mastered);

  @override
  String toString() => 'LadderState(${stage.name}, ${phase.name}, $rate, '
      'clean $cleanStreak, miss $missStreak${mastered ? ', mastered' : ''})';
}

/// 1 周の結果を当てはめたあとの状態と、起きたこと
typedef LadderStep = ({LadderState state, LadderEvent event});

/// 「ミスなしで N 周」を条件に、段階と速度を進める・戻す決まり。
///
/// 連続成功は、段階か速度が変わるたびに 0 に戻す。連続ミスは、成功するか段階が変わるまで
/// 数え続ける（速度を下げても 0 に戻さない。下げてもまだミスが続くなら見本を戻すため）
class PracticeLadder {
  PracticeLadder._();

  static LadderStep apply(
    LadderState s, {
    required bool miss,
    LadderParams p = const LadderParams(),
  }) {
    if (s.mastered) return (state: s, event: LadderEvent.none);
    return miss ? _onMiss(s, p) : _onClean(s, p);
  }

  static LadderStep _onClean(LadderState s, LadderParams p) {
    final clean = s.cleanStreak + 1;
    if (clean < p.cleanToAdvance) {
      return (
        state: s.copyWith(cleanStreak: clean, missStreak: 0),
        event: LadderEvent.none,
      );
    }
    final reset = s.copyWith(cleanStreak: 0, missStreak: 0);
    if (s.stage != PracticeStage.solo) {
      return (
        state: reset.copyWith(stage: PracticeStage.values[s.stage.index + 1]),
        event: LadderEvent.stageUp,
      );
    }
    if (s.phase == PracticePhase.learn) {
      return (
        state: reset.copyWith(phase: PracticePhase.speed),
        event: LadderEvent.enterSpeedPhase,
      );
    }
    if (s.rate >= p.targetRate) {
      return (
        state: reset.copyWith(mastered: true),
        event: LadderEvent.mastered,
      );
    }
    return (
      state: reset.copyWith(rate: _snap(s.rate + p.rateStep, p)),
      event: LadderEvent.rateUp,
    );
  }

  static LadderStep _onMiss(LadderState s, LadderParams p) {
    final misses = s.missStreak + 1;
    final counted = s.copyWith(cleanStreak: 0, missStreak: misses);

    // 見本を戻す: 覚える途中は 1 つ前へ、速くする途中は音を聞き直す（映像なし）まで
    final canStepBack = s.phase == PracticePhase.learn
        ? s.stage != PracticeStage.withModel
        : s.stage == PracticeStage.solo;
    if (misses >= p.missToStepBack && canStepBack) {
      return (
        state: counted.copyWith(
          stage: PracticeStage.values[s.stage.index - 1],
          missStreak: 0,
        ),
        event: LadderEvent.stageDown,
      );
    }

    // 速度を下げるのは、速くするフェーズだけ（覚える間は開始速度のまま）
    if (s.phase == PracticePhase.speed && misses % p.missToSlowDown == 0) {
      final slower = _snap(s.rate - p.rateStep, p);
      if (slower < s.rate) {
        return (
          state: counted.copyWith(rate: slower),
          event: LadderEvent.rateDown,
        );
      }
    }
    return (state: counted, event: LadderEvent.none);
  }

  /// 足し引きの誤差を 1% 単位に丸めて、最低速度〜目標速度に収める
  static double _snap(double rate, LadderParams p) {
    final rounded = (rate * 100).round() / 100;
    return rounded.clamp(p.minRate, p.targetRate).toDouble();
  }
}
