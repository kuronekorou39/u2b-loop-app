class LoopState {
  final Duration? pointA;
  final Duration? pointB;
  final bool enabled;
  final double gapSeconds;
  final bool isInGap;

  /// 周の間（[isInGap]）が終わって再生が始まる時刻。周の間でなければ null
  final DateTime? gapEndsAt;
  final double adjustStep;

  /// B に着いたら同じ区間に戻らず、次の区間へ進む（単体再生の連続再生）
  final bool chainRegions;

  const LoopState({
    this.pointA,
    this.pointB,
    this.enabled = false,
    this.gapSeconds = 0,
    this.isInGap = false,
    this.gapEndsAt,
    this.adjustStep = 0.1,
    this.chainRegions = false,
  });

  bool get hasA => pointA != null;
  bool get hasB => pointB != null;
  bool get hasPoints => hasA || hasB;
  bool get hasBothPoints => hasA && hasB;

  LoopState copyWith({
    Duration? Function()? pointA,
    Duration? Function()? pointB,
    bool? enabled,
    double? gapSeconds,
    bool? isInGap,
    DateTime? Function()? gapEndsAt,
    double? adjustStep,
    bool? chainRegions,
  }) {
    return LoopState(
      pointA: pointA != null ? pointA() : this.pointA,
      pointB: pointB != null ? pointB() : this.pointB,
      enabled: enabled ?? this.enabled,
      gapSeconds: gapSeconds ?? this.gapSeconds,
      isInGap: isInGap ?? this.isInGap,
      gapEndsAt: gapEndsAt != null ? gapEndsAt() : this.gapEndsAt,
      adjustStep: adjustStep ?? this.adjustStep,
      chainRegions: chainRegions ?? this.chainRegions,
    );
  }
}
