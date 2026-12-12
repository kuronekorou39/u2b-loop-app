// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsMix => 'ミックス';

  @override
  String get settingsDisplayPlayback => '表示・再生';

  @override
  String get settingsData => 'データ';

  @override
  String get settingsDebug => 'デバッグ';

  @override
  String get settingsDebugEnabled => 'デバッグモードをオンにしました';

  @override
  String get settingsToLight => 'ライトモードにする';

  @override
  String get settingsToDark => 'ダークモードにする';

  @override
  String settingsCounts(int songs, int playlists, int tags) {
    return '曲 $songs · プレイリスト $playlists · タグ $tags';
  }

  @override
  String get settingsCheckUpdate => '更新を確認';

  @override
  String get settingsCheckingUpdate => '最新版を確認中...';

  @override
  String get settingsGroupDisplay => '表示';

  @override
  String get settingsGroupPlayback => '再生';

  @override
  String get settingsLanguageSystem => '端末に合わせる';

  @override
  String get settingsFrostedGlass => 'すりガラス効果';

  @override
  String get settingsTagThumbs => 'タグのサムネ';

  @override
  String get settingsHqAudio => 'YouTube を高音質で再生';

  @override
  String get settingsVolumeNorm => '音量の正規化';

  @override
  String get settingsSkipSilence => '曲の後の無音を飛ばす';
}
