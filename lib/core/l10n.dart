import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

/// 画面の文字の入口。文字は lib/l10n/app_ja.arb と app_en.arb に足す（コードに直に書かない）。
///
/// - 画面（BuildContext がある所）: `context.l10n.settingsTitle`。言語を変えると描き直される
/// - 画面の外（サービス・通知・エラー文）: `L10n.current.settingsTitle`
///
/// 保存する値や判定に、ここの文字を使わない（言語を変えると合わなくなる）
class L10n {
  L10n._();

  static const ja = Locale('ja');
  static const en = Locale('en');

  static AppLocalizations _current = lookupAppLocalizations(ja);

  /// 表示中の言語の文字。App が [use] で合わせる（それまでは日本語）
  static AppLocalizations get current => _current;

  /// 変わったら true
  static bool use(Locale locale) {
    if (_current.localeName == locale.languageCode) return false;
    _current = lookupAppLocalizations(resolve([locale]));
    return true;
  }

  /// 開いている画面を全部描き直す。[current] の文字（enum のラベルなど）は言語を変えても
  /// 自分では描き直されないため
  static void rebuildAll(BuildContext context) {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  /// 端末の言語の並びから表示する言語を決める。いちばん上が日本語なら日本語、ほかは英語
  static Locale resolve(List<Locale>? locales) =>
      locales?.firstOrNull?.languageCode == ja.languageCode ? ja : en;
}

extension L10nContext on BuildContext {
  /// 翻訳を積んでいない MaterialApp（テストなど）では [L10n.current]
  AppLocalizations get l10n => AppLocalizations.of(this) ?? L10n.current;
}
