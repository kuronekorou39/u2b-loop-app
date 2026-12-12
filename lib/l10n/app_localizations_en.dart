// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsMix => 'Mix';

  @override
  String get settingsDisplayPlayback => 'Display & Playback';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsDebug => 'Debug';

  @override
  String get settingsDebugEnabled => 'Debug mode is on';

  @override
  String get settingsToLight => 'Switch to light mode';

  @override
  String get settingsToDark => 'Switch to dark mode';

  @override
  String settingsCounts(int songs, int playlists, int tags) {
    return 'Songs $songs · Playlists $playlists · Tags $tags';
  }

  @override
  String get settingsCheckUpdate => 'Check for updates';

  @override
  String get settingsCheckingUpdate => 'Checking for updates...';

  @override
  String get settingsGroupDisplay => 'Display';

  @override
  String get settingsGroupPlayback => 'Playback';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsFrostedGlass => 'Frosted glass effect';

  @override
  String get settingsTagThumbs => 'Tag thumbnails';

  @override
  String get settingsHqAudio => 'High-quality YouTube audio';

  @override
  String get settingsVolumeNorm => 'Normalize volume';

  @override
  String get settingsSkipSilence => 'Skip silence after songs';
}
