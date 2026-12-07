/// 練習モードの段階。見本をどこまで外すか（利用者が自分で選ぶ）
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

/// 1 周の結果でラダーに起きたこと（画面の 1 行表示に使う）
enum LadderEvent {
  /// 連続回数が変わっただけ
  none,
  rateUp,
  rateDown,

  /// 目標の速度で規定回数成功したが、見本なしの段階ではないので習得にはしない
  atTarget,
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

  const LadderParams({
    this.startRate = 0.6,
    this.targetRate = 1.0,
    this.rateStep = 0.05,
    this.minRate = 0.25,
    this.cleanToAdvance = 3,
    this.missToSlowDown = 2,
  });
}

/// 1 つの練習対象（チャンク・つなぎ・通し）の進み具合
class LadderState {
  final PracticeStage stage;
  final double rate;
  final int cleanStreak;
  final int missStreak;
  final bool mastered;

  const LadderState({
    required this.stage,
    required this.rate,
    this.cleanStreak = 0,
    this.missStreak = 0,
    this.mastered = false,
  });

  /// 新しいチャンク: 見本ありで、開始速度から
  factory LadderState.initial(LadderParams p) =>
      LadderState(stage: PracticeStage.withModel, rate: p.startRate);

  /// 見本なしで、[rate] から
  factory LadderState.soloAt(double rate) =>
      LadderState(stage: PracticeStage.solo, rate: rate);

  /// 段階を選び直した状態: 速度はそのまま、連続回数は数え直し、習得は取り消す
  LadderState withStage(PracticeStage stage) =>
      LadderState(stage: stage, rate: rate);

  LadderState copyWith({
    PracticeStage? stage,
    double? rate,
    int? cleanStreak,
    int? missStreak,
    bool? mastered,
  }) =>
      LadderState(
        stage: stage ?? this.stage,
        rate: rate ?? this.rate,
        cleanStreak: cleanStreak ?? this.cleanStreak,
        missStreak: missStreak ?? this.missStreak,
        mastered: mastered ?? this.mastered,
      );

  @override
  bool operator ==(Object other) =>
      other is LadderState &&
      other.stage == stage &&
      other.rate == rate &&
      other.cleanStreak == cleanStreak &&
      other.missStreak == missStreak &&
      other.mastered == mastered;

  @override
  int get hashCode => Object.hash(stage, rate, cleanStreak, missStreak, mastered);

  @override
  String toString() => 'LadderState(${stage.name}, $rate, '
      'clean $cleanStreak, miss $missStreak${mastered ? ', mastered' : ''})';
}

/// 1 周の結果を当てはめたあとの状態と、起きたこと
typedef LadderStep = ({LadderState state, LadderEvent event});

/// 「ミスなしで N 周」を条件に、速度を上げる・下げる決まり。
///
/// **段階は変えない**（利用者が自分で選ぶ。勝手に見本を外したり戻したりしない）。
/// どの段階でも、連続成功で速度を上げ、連続ミスで下げる。
/// 習得になるのは、見本なしの段階で、目標の速度のまま規定回数成功したときだけ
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
    if (s.rate < p.targetRate) {
      return (
        state: s.copyWith(
            rate: _snap(s.rate + p.rateStep, p), cleanStreak: 0, missStreak: 0),
        event: LadderEvent.rateUp,
      );
    }
    if (s.stage == PracticeStage.solo) {
      return (
        state: s.copyWith(cleanStreak: 0, missStreak: 0, mastered: true),
        event: LadderEvent.mastered,
      );
    }
    // 目標の速度で弾けているが、見本が残っている: 連続回数は満たしたままにして、
    // 段階を進めるのは利用者に任せる
    return (
      state: s.copyWith(cleanStreak: p.cleanToAdvance, missStreak: 0),
      event: LadderEvent.atTarget,
    );
  }

  static LadderStep _onMiss(LadderState s, LadderParams p) {
    final misses = s.missStreak + 1;
    final counted = s.copyWith(cleanStreak: 0, missStreak: misses);
    if (misses % p.missToSlowDown == 0) {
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
