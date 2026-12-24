enum AvSyncAction {
  none,

  /// ずれが続いている。音声の位置へ合わせ直す
  resync,

  /// 合わせ直しても戻らない。この曲ではもう触らない
  giveUp,
}

/// 映像と音声の位置が離れたまま進んでいるのを見つける。
///
/// YouTube の曲はほとんどが「音の無い映像 + 別ファイルの音声」なので、片方の位置だけが
/// 飛ぶと、ずれたまま最後まで進む（音声が終わっても映像が動き続ける）。
///
/// コマの間隔が長い動画は、正常でも映像の位置が遅れて見える。合わせ直しても
/// 落ち着かなければ [maxFailures] 回でやめる
class AvSyncWatch {
  /// これ以上離れていたらずれとみなす
  static const tolerance = Duration(seconds: 1);

  /// ずれがこれだけ続いたら知らせる（シークの直後は一瞬離れる）
  static const sustain = Duration(seconds: 2);

  /// 合っている状態がこれだけ続いたら、合わせ直しは効いたとみなす
  static const settled = Duration(seconds: 10);

  static const maxFailures = 3;

  String? _media;
  DateTime? _offSince;
  DateTime? _okSince;
  int _failures = 0;
  bool _gaveUp = false;

  /// 定期的に呼ぶ。
  /// - [active]: 進むはずの状態か（再生中で、読み込み待ちでも終端でもない）
  /// - [canFix]: いま合わせ直してよいか。だめな間もずれは数え、よくなったらすぐ知らせる
  AvSyncAction check({
    required String? media,
    required Duration? video,
    required Duration? audio,
    required bool active,
    required bool canFix,
    required DateTime now,
  }) {
    if (media != _media) {
      _media = media;
      _offSince = _okSince = null;
      _failures = 0;
      _gaveUp = false;
    }
    if (!active || video == null || audio == null) {
      _offSince = _okSince = null;
      return AvSyncAction.none;
    }
    if ((audio - video).abs() < tolerance) {
      _offSince = null;
      final since = _okSince ??= now;
      if (now.difference(since) >= settled) {
        _failures = 0;
        _gaveUp = false;
      }
      return AvSyncAction.none;
    }
    _okSince = null;
    final since = _offSince ??= now;
    if (now.difference(since) < sustain || !canFix || _gaveUp) {
      return AvSyncAction.none;
    }
    if (_failures >= maxFailures) {
      _gaveUp = true;
      return AvSyncAction.giveUp;
    }
    _failures++;
    _offSince = null;
    return AvSyncAction.resync;
  }
}
