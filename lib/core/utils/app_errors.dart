import '../l10n.dart';
import 'dart:async';
import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// 例外を人に見せる文に直す。
///
/// 以前は `'$e'` をそのまま SnackBar やエラー画面に出していて、
/// 「SocketException: Failed host lookup: ...」のような英語の内部文字列が見えていた。
/// よくあるもの（通信・YouTube の非公開/制限・ファイル）は日本語の説明にし、
/// それ以外は型名の前置きを外して短くする。
class AppErrors {
  AppErrors._();

  static const _maxLength = 160;

  static String describe(Object e) {
    if (e is SocketException || e is HandshakeException) {
      return L10n.current.errNetwork;
    }
    if (e is TimeoutException) {
      return L10n.current.errTimeout;
    }
    // 購入が必要・見つからない は VideoUnplayableException のサブクラスなので先に見る
    if (e is VideoRequiresPurchaseException) return L10n.current.errPurchase;
    if (e is VideoUnavailableException) {
      return L10n.current.errNotFound;
    }
    if (e is VideoUnplayableException) return _unplayable(e.toString());
    if (e is RequestLimitExceededException) {
      return L10n.current.errRateLimit;
    }
    if (e is TransientFailureException) {
      return L10n.current.errTransient;
    }
    if (e is FileSystemException) return L10n.current.errFile;
    if (e is FormatException) return L10n.current.errFormat;

    // それ以外: 「Exception: 」「Bad state: 」のような型名の前置きを外し、長すぎれば切る
    var text = e.toString().trim();
    text = text.replaceFirst(
        RegExp(r'^([A-Za-z_]*(Exception|Error)|Bad state|Invalid argument(\(s\))?):\s*'),
        '');
    if (text.isEmpty) return L10n.current.errUnknown;
    if (text.length > _maxLength) text = '${text.substring(0, _maxLength)}…';
    return text;
  }

  /// 時間をおいても直らない「再生できない」理由なら、その文（曲に残してプレイリストで飛ばす）。
  /// 通信エラー・ボット判定・ライブ配信中など一時的なものは null
  static String? permanentReason(Object e) {
    if (e is VideoRequiresPurchaseException) return describe(e);
    if (e is VideoUnavailableException) return describe(e);
    if (e is VideoUnplayableException) {
      final label = _unplayable(e.toString());
      return _temporaryLabels.contains(label) ? null : label;
    }
    return null;
  }

  /// 再生できない理由のうち、時間をおけば直ることがあるもの
  static Set<String> get _temporaryLabels => {
    _unplayableRules[1].$2, // ボット判定
    _unplayableRules[5].$2, // ライブ配信中・配信前
  };

  /// 再生できない理由ごとの文。YouTube が返す理由（英語。表示言語によっては日本語）の
  /// 決まり文句で見分ける。上から順に見て最初に当たったもの
  static List<(RegExp, String)> get _unplayableRules => [
    (
      // 「Sign in to confirm your age」「This video may be inappropriate for some users.」
      // （内容の警告「…to some viewers」は contentCheckOk で通るのでここには来ない）
      _r(r'confirm your age|age[- ]restrict|inappropriate for some users|年齢|一部のユーザーに適さない'),
      L10n.current.errAge,
    ),
    (
      _r(r'not a bot|ボットでない'),
      L10n.current.errBot,
    ),
    (
      _r(r'members[- ]only|join this channel|メンバー'),
      L10n.current.errMembers,
    ),
    (
      _r(r'country|region|お住まいの国|地域'),
      L10n.current.errRegion,
    ),
    (
      _r(r'private|非公開'),
      L10n.current.errPrivate,
    ),
    (
      _r(r'live stream|live event|premiere|ライブ|プレミア'),
      L10n.current.errLive,
    ),
    (
      _r(r'removed|terminated|削除'),
      L10n.current.errRemoved,
    ),
  ];

  static RegExp _r(String pattern) => RegExp(pattern, caseSensitive: false);

  static String _unplayable(String message) {
    // youtube_explode_dart は「…Reason: <YouTube の理由>」の形で投げる。
    // ライブ配信中は理由が無く、本文に「ongoing live stream」とある
    final match = RegExp(r'Reason:\s*(.*)$', dotAll: true).firstMatch(message);
    final reason = match?.group(1)?.trim() ?? '';
    final text = reason.isEmpty ? message : reason;
    for (final (pattern, label) in _unplayableRules) {
      if (pattern.hasMatch(text)) return label;
    }
    if (reason.isEmpty) return L10n.current.errUnplayable;
    final shown = reason.length > _maxLength
        ? '${reason.substring(0, _maxLength)}…'
        : reason;
    return L10n.current.errUnplayableReason(shown);
  }
}
