import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/storage/app_boxes.dart';
import 'persisted_setting.dart';

/// 表示する言語の設定。[nativeName] はその言語での名前（「端末に合わせる」は訳すので null）
enum AppLanguage {
  system(null, null),
  japanese(L10n.ja, '日本語'),
  english(L10n.en, 'English');

  const AppLanguage(this.locale, this.nativeName);

  /// MaterialApp に渡す言語。null なら端末の言語から決める（L10n.resolve）
  final Locale? locale;
  final String? nativeName;

  static AppLanguage fromName(String? name) =>
      values.firstWhere((v) => v.name == name, orElse: () => system);
}

final languageProvider =
    StateNotifierProvider<PersistedEnum<AppLanguage>, AppLanguage>((ref) =>
        PersistedEnum(SettingsKeys.appLanguage, AppLanguage.system,
            fromName: AppLanguage.fromName));
