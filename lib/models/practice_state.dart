import '../core/practice/practice_ladder.dart';

/// 1 つのチャンク（区間）の練習の進み具合
class ChunkProgress {
  final LadderState ladder;
  final int totalReps;
  final int totalMisses;

  const ChunkProgress({
    required this.ladder,
    this.totalReps = 0,
    this.totalMisses = 0,
  });

  Map<String, dynamic> toMap() => {
        'stage': ladder.stage.number,
        'phase': ladder.phase.name,
        'rate': ladder.rate,
        'cleanStreak': ladder.cleanStreak,
        'missStreak': ladder.missStreak,
        'mastered': ladder.mastered,
        'totalReps': totalReps,
        'totalMisses': totalMisses,
      };

  /// 読めない値（知らない段階など）は null。呼び出し側は最初からやり直す
  static ChunkProgress? fromMap(Map<dynamic, dynamic> map) {
    final stage = map['stage'];
    final rate = map['rate'];
    if (stage is! int ||
        stage < 1 ||
        stage > PracticeStage.values.length ||
        rate is! num) {
      return null;
    }
    return ChunkProgress(
      ladder: LadderState(
        stage: PracticeStage.values[stage - 1],
        phase: map['phase'] == PracticePhase.speed.name
            ? PracticePhase.speed
            : PracticePhase.learn,
        rate: rate.toDouble(),
        cleanStreak: map['cleanStreak'] as int? ?? 0,
        missStreak: map['missStreak'] as int? ?? 0,
        mastered: map['mastered'] as bool? ?? false,
      ),
      totalReps: map['totalReps'] as int? ?? 0,
      totalMisses: map['totalMisses'] as int? ?? 0,
    );
  }
}

/// 1 曲ぶんの練習の設定と進み具合（practice box に曲の ID で保存する）
class PracticeItemState {
  double startRate;
  double targetRate;

  /// 見本なしの段階で、周の頭の前に鳴らすカウントインの拍数（0 = なし）
  int countInBeats;

  /// 見本なしの段階で、周の間も拍のクリックを鳴らすか
  bool clickOn;

  /// カウントインの拍数の候補
  static const countInChoices = [0, 2, 3, 4];
  static const defaultCountInBeats = 4;

  /// キー: LoopRegion.id
  final Map<String, ChunkProgress> chunks;

  PracticeItemState({
    double? startRate,
    double? targetRate,
    int? countInBeats,
    bool? clickOn,
    Map<String, ChunkProgress>? chunks,
  })  : countInBeats = countInChoices.contains(countInBeats)
            ? countInBeats!
            : defaultCountInBeats,
        clickOn = clickOn ?? true,
        startRate = startRate ?? const LadderParams().startRate,
        targetRate = targetRate ?? const LadderParams().targetRate,
        chunks = chunks ?? {};

  LadderParams get params =>
      LadderParams(startRate: startRate, targetRate: targetRate);

  /// 区間 [regionId] の進み具合。まだ無ければ最初から
  ChunkProgress progressOf(String regionId) =>
      chunks[regionId] ?? ChunkProgress(ladder: LadderState.initial(params));

  /// もう無い区間の進み具合を捨てる
  void prune(Iterable<String> regionIds) {
    final alive = regionIds.toSet();
    chunks.removeWhere((id, _) => !alive.contains(id));
  }

  Map<String, dynamic> toMap() => {
        'startRate': startRate,
        'targetRate': targetRate,
        'countInBeats': countInBeats,
        'clickOn': clickOn,
        'chunks': {for (final e in chunks.entries) e.key: e.value.toMap()},
      };

  factory PracticeItemState.fromMap(Map<dynamic, dynamic> map) {
    final chunks = <String, ChunkProgress>{};
    final raw = map['chunks'];
    if (raw is Map) {
      for (final e in raw.entries) {
        final value = e.value;
        final progress = value is Map ? ChunkProgress.fromMap(value) : null;
        if (e.key is String && progress != null) chunks[e.key as String] = progress;
      }
    }
    return PracticeItemState(
      startRate: (map['startRate'] as num?)?.toDouble(),
      targetRate: (map['targetRate'] as num?)?.toDouble(),
      countInBeats: map['countInBeats'] is int ? map['countInBeats'] as int : null,
      clickOn: map['clickOn'] is bool ? map['clickOn'] as bool : null,
      chunks: chunks,
    );
  }
}
