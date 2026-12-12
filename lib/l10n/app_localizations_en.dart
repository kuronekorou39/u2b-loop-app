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

  @override
  String splitByBarsTitled(String title, int bpm) {
    return '$title. Split by bars ($bpm BPM)';
  }

  @override
  String joinRegions(int count) {
    return 'Join $count sections';
  }

  @override
  String beatOffset(String ms) {
    return 'Off by ${ms}ms';
  }

  @override
  String regionSavedSwitch(String name) {
    return 'Saved \"$name\".\nSwitch the current track of this playlist to that section?';
  }

  @override
  String splitOverLimit(int count) {
    return 'That would make $count sections, over the limit. Use more bars per section';
  }

  @override
  String clearAbConfirm(String name) {
    return 'Clear A and B of \"$name\"?';
  }

  @override
  String regionsAddedLimitBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count sections',
      one: 'Added 1 section',
    );
    return '$_temp0 (limit reached; use more bars per section to fit all)';
  }

  @override
  String removeFromPlaylistConfirm(String title) {
    return 'Remove \"$title\" from the playlist?';
  }

  @override
  String get splitNoTempoUseEqual =>
      'Can\'t split by bars: tempo unknown. Use \"Split evenly\"';

  @override
  String regionDeleteConfirm(String name) {
    return 'Delete section \"$name\"?';
  }

  @override
  String splitByBarsBpm(int bpm) {
    return 'Split by bars ($bpm BPM)';
  }

  @override
  String splitNoTempoManual(String title) {
    return '$title. The tempo is unknown too, so please make sections by hand';
  }

  @override
  String removedTitle(String title) {
    return 'Removed \"$title\"';
  }

  @override
  String get verseNotUsedWithRegion =>
      'This song plays its selected section (first verse isn\'t used)';

  @override
  String splitEquallyOf(String name) {
    return 'Split \"$name\" evenly';
  }

  @override
  String splitDone(int count) {
    return 'Split into $count sections';
  }

  @override
  String regionEditing(String name) {
    return '$name (editing)';
  }

  @override
  String get verseNoLocalAudio =>
      'This song\'s audio isn\'t on the device, so it will overlap for now';

  @override
  String chapterRegionsAddedLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count sections',
      one: 'Added 1 section',
    );
    return '$_temp0 (limit reached)';
  }

  @override
  String get splitNoTempo => 'Can\'t split by bars: tempo unknown';

  @override
  String splitMeterBars(int meter, int bars) {
    String _temp0 = intl.Intl.pluralLogic(
      bars,
      locale: localeName,
      other: '$bars bars',
      one: 'bar',
    );
    return '$meter/4 · every $_temp0';
  }

  @override
  String get regionTooShortMore => 'This section is too short to split further';

  @override
  String regionsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count sections',
      one: 'Added 1 section',
    );
    return '$_temp0';
  }

  @override
  String chapterRegionsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count sections',
      one: 'Added 1 section',
    );
    return '$_temp0';
  }

  @override
  String get chaptersAlready => 'Chapters are already imported';

  @override
  String get noPlayableRegion => 'No section has both A and B';

  @override
  String get regionTooShort => 'This section is too short to split';

  @override
  String get videoInfoFailed => 'Couldn\'t get the video info';

  @override
  String get verseSaved => 'Saved as the first verse of this song';

  @override
  String get splitSongTooShort => 'The song is too short to split';

  @override
  String get chaptersChecking => 'Looking for chapters';

  @override
  String get pipFailed => 'Couldn\'t start picture-in-picture';

  @override
  String get pip => 'Picture-in-picture';

  @override
  String get regionsAlreadyExist => 'These sections already exist';

  @override
  String get chaptersNone => 'No chapters';

  @override
  String get verseAutoRestored => 'First verse is back to automatic';

  @override
  String get chaptersImport => 'Import chapters';

  @override
  String get splitWholeByBars => 'Split whole song by bars';

  @override
  String get removeFromPlaylist => 'Remove from playlist';

  @override
  String get regionSaved => 'Section saved';

  @override
  String get regionAddHere => 'Add from current position';

  @override
  String splitIntoN(int n) {
    return 'Into $n parts';
  }

  @override
  String get clearAb => 'Clear A and B';

  @override
  String get skipToSong => 'Skip to this song';

  @override
  String get editAb => 'Edit A-B section';

  @override
  String get regionNameHint => 'Enter a section name';

  @override
  String get splitByBars => 'Split by bars';

  @override
  String get rename => 'Rename';

  @override
  String get editTags => 'Edit tags';

  @override
  String get switchTo => 'Switch';

  @override
  String get undo => 'Undo';

  @override
  String get saveOnly => 'Save only';

  @override
  String get regionName => 'Section name';

  @override
  String get clear => 'Clear';

  @override
  String get wholeSong => 'Full song';

  @override
  String get splitEqually => 'Split evenly';

  @override
  String get delete => 'Delete';

  @override
  String get chainShort => 'Chain';

  @override
  String get regionShort => 'Section';

  @override
  String get firstVerse => 'Verse 1';

  @override
  String setPointHere(String label) {
    return 'Set $label to the current position';
  }

  @override
  String get swapAb => 'Swap A and B';

  @override
  String pointForward(String label) {
    return 'Move $label forward';
  }

  @override
  String pointBack(String label) {
    return 'Move $label back';
  }

  @override
  String get step => 'Step';

  @override
  String get menu => 'Menu';

  @override
  String get notSet => 'Not set';

  @override
  String volumeReduced(int db) {
    return 'Volume −${db}dB';
  }

  @override
  String get waveformFailed => 'Couldn\'t get the waveform';

  @override
  String get followPosition => 'Follow the playback position';

  @override
  String get waveformLoading => 'Loading waveform...';

  @override
  String get refetching => 'Retrying...';

  @override
  String get compactView => 'Compact view';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get retry2 => 'Retry';

  @override
  String get waveformView => 'Waveform view';

  @override
  String get follow => 'Follow';

  @override
  String itemsCount(int count) {
    return '$count';
  }

  @override
  String get chainRegions => 'Play sections in order';

  @override
  String get regionLimit => 'Section limit reached';

  @override
  String get renameDelete => 'Rename or delete';

  @override
  String get listClose => 'Close list';

  @override
  String get abRegionsTitle => 'A-B sections';

  @override
  String get regionAdd => 'Add a section';

  @override
  String get add => 'Add';

  @override
  String get limit => 'Limit';

  @override
  String get timeInputError => 'Enter a time like 1:23.5 or in seconds';

  @override
  String get timeOrderError => 'B must be after A';

  @override
  String get timeEmptyHint => 'Leave empty to clear';

  @override
  String get timeHintA => 'e.g. 0:10.5';

  @override
  String get timeHintB => 'e.g. 0:45';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String barsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bars',
      one: '1 bar',
    );
    return '$_temp0';
  }

  @override
  String get listBeatLinesFull => 'Beat lines on playlist waveforms';

  @override
  String get mixDropAlign => 'Align to the drop';

  @override
  String get sfxTiming => 'Sound effect timing';

  @override
  String get mixLevel => 'Mix level';

  @override
  String beatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beats',
      one: '1 beat',
    );
    return '$_temp0';
  }

  @override
  String get verseSearchRange => 'First verse search range';

  @override
  String get crossfade => 'Crossfade';

  @override
  String get mixEntryPick => 'Pick entry and exit points';

  @override
  String get mixBandSwap => 'Frequency band swap';

  @override
  String get mixEffectFull => 'Transition effect';

  @override
  String get volumeLinesShow => 'Show volume lines';

  @override
  String get tempoMatch => 'Tempo match';

  @override
  String get mixGroupEffects => 'Effects & Sounds';

  @override
  String get sfxVolume => 'Sound effect volume';

  @override
  String get beatLinesShow => 'Show beat lines';

  @override
  String get timing => 'Timing';

  @override
  String get custom => 'Custom';

  @override
  String get autoMix => 'Auto mix';

  @override
  String get mixCurve => 'Curve';

  @override
  String get mixDrop => 'Drop';

  @override
  String get mixEntry => 'In/Out';

  @override
  String get beatMatch => 'Beat match';

  @override
  String get mixSwap => 'EQ';

  @override
  String get listBeatLines => 'List';

  @override
  String get volumeLines => 'Volume';

  @override
  String get mixGroupTransition => 'Transition';

  @override
  String get tempo => 'Tempo';

  @override
  String get sfx => 'Sounds';

  @override
  String get beatLines => 'Beats';

  @override
  String get off => 'Off';

  @override
  String get auto => 'Auto';

  @override
  String get mixEffect => 'Effect';

  @override
  String get verseSaveRange => 'Save range';

  @override
  String get verseRangeManual => 'Adjusted by hand';

  @override
  String get verseAutoRange => 'Auto search range';

  @override
  String get verseRange => 'First verse range';

  @override
  String get backToAuto => 'Back to auto';

  @override
  String get resetDefault => 'Reset';

  @override
  String get currentPosition => 'Now';

  @override
  String get verseEnding => 'Ending';

  @override
  String get minusOneSec => '−1s';

  @override
  String get plusOneSec => '+1s';

  @override
  String get close => 'Close';

  @override
  String get controlsUnpin => 'Unpin controls';

  @override
  String get controlsPin => 'Pin controls';

  @override
  String get flipHUndo => 'Undo horizontal flip';

  @override
  String get flipVUndo => 'Undo vertical flip';

  @override
  String get loopOff => 'Loop off';

  @override
  String get fullscreenExit => 'Exit full screen';

  @override
  String get repeatOff => 'Repeat off';

  @override
  String get repeatAll => 'Repeat all';

  @override
  String get repeatOne => 'Repeat one';

  @override
  String get loopOn => 'Loop on';

  @override
  String get listOpen => 'Open list';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get flipH => 'Flip horizontally';

  @override
  String get flipV => 'Flip vertically';

  @override
  String get export => 'Export';

  @override
  String get regionAddShort => 'Add section';

  @override
  String get prevSong => 'Previous song';

  @override
  String get nextSong => 'Next song';

  @override
  String get more => 'More';

  @override
  String get edit => 'Edit';

  @override
  String get fineTune => 'Fine';

  @override
  String get jogSave => 'Save the adjustment to this song';

  @override
  String get rangeWider => 'Wider range';

  @override
  String get rangeNarrower => 'Narrower range';

  @override
  String get recenter => 'Back to center';

  @override
  String nextTitle(String title) {
    return 'Next: $title';
  }

  @override
  String get next => 'Next';

  @override
  String get toAOrStart => 'To A / start';

  @override
  String setPointShort(String label) {
    return '$label';
  }

  @override
  String get pause => 'Pause';

  @override
  String get play => 'Play';

  @override
  String songsProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String get unmute => 'Unmute';

  @override
  String get volumeNormShort => 'Normalize';

  @override
  String get abRegions => 'A-B';

  @override
  String get mute => 'Mute';

  @override
  String get video => 'Video';

  @override
  String get speed => 'Speed';

  @override
  String get stoppedByErrors => 'Stopped after repeated errors';

  @override
  String get skipToNext => 'Skip to next song';

  @override
  String get loadFailed => 'Couldn\'t load';

  @override
  String get retry => 'Retry';

  @override
  String get back => 'Back';

  @override
  String get regionSaveNeedAb => 'Set A and B to save a section';

  @override
  String get regionSaveThis => 'Save this A–B as a section';

  @override
  String get editAbFinish => 'Finish editing A-B';

  @override
  String get verseOnlyTip => 'First verse only (hold to set range)';

  @override
  String get tracksClose => 'Close tracks';

  @override
  String get tracksOpen => 'Open tracks';

  @override
  String get tracks => 'Tracks';

  @override
  String get finish => 'Done';

  @override
  String get beatFixed => 'Fixed this song\'s beat';

  @override
  String get deckClose => 'Hide decks';

  @override
  String get deckOpen => 'Show decks';

  @override
  String msEarlier(int ms) {
    return '${ms}ms earlier';
  }

  @override
  String msLater(int ms) {
    return '${ms}ms later';
  }

  @override
  String get exportRegion => 'Export section';

  @override
  String get exportWhole => 'Export all';

  @override
  String get headphones => 'Headphones';

  @override
  String get speaker => 'Speaker';

  @override
  String get loopGap => 'Loop gap';

  @override
  String get practice => 'Practice';

  @override
  String get audioOutput => 'Output';

  @override
  String practiceRate(String rate) {
    return 'Practice $rate';
  }

  @override
  String seekForwardTip(int sec) {
    return 'Forward ${sec}s (hold to change)';
  }

  @override
  String seekBackTip(int sec) {
    return 'Back ${sec}s (hold to change)';
  }

  @override
  String get editAbRevert => 'Revert to the original A and B';

  @override
  String get editAbSaveFinish => 'Save the A-B section and finish';

  @override
  String get regionsClose => 'Close A-B sections';

  @override
  String get regionsOpen => 'Open A-B sections';

  @override
  String get saveAndFinish => 'Save';

  @override
  String get practiceEnd => 'End practice';

  @override
  String get toA => 'To A';

  @override
  String get toStart => 'To start';

  @override
  String get subtitleSub => 'Secondary (smaller)';

  @override
  String get subtitleLanguage => 'Subtitle language';

  @override
  String get subtitleMain => 'Main';

  @override
  String get none => 'None';

  @override
  String subtitleTip(String name) {
    return 'Subtitles: $name (tap to switch, hold for language)';
  }

  @override
  String get subtitleKaraoke => 'Karaoke';

  @override
  String get subtitleLyrics => 'Lyrics';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get videoEmpty => 'Load a video';

  @override
  String get fullscreen => 'Full screen';

  @override
  String countInBeats(int count) {
    return 'Count-in: $count beats';
  }

  @override
  String get countInTitle => 'Count-in (on-your-own stage)';

  @override
  String get stageAudioHint => 'Hide the video, sound only';

  @override
  String get soloCue => 'Play with no video or sound';

  @override
  String get countInOff => 'Count-in: off';

  @override
  String get practiceResetAll => 'Restart all sections';

  @override
  String get practiceResetOne => 'Restart this section';

  @override
  String get audioOnlyCue => 'Play along with the sound only';

  @override
  String get clickOn => 'Click: on';

  @override
  String get clickOff => 'Click: off';

  @override
  String get stageModelHint => 'Video and sound on';

  @override
  String get stageSoloHint => 'Video and sound off';

  @override
  String get practiceMenu => 'Practice menu';

  @override
  String get videoHidden => 'Video hidden';

  @override
  String beatsCountSpaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beats',
      one: '1 beat',
    );
    return '$_temp0';
  }

  @override
  String get undoVerb => 'Undo';

  @override
  String get miss => 'Missed';

  @override
  String get stage => 'Stage';

  @override
  String get bandSwapNone => 'None';

  @override
  String get bandSwapBass => 'Bass';

  @override
  String get bandSwapThree => 'High/Mid/Low';

  @override
  String get mixLevelGentle => 'Gentle';

  @override
  String get mixLevelNormal => 'Normal';

  @override
  String get mixLevelPro => 'Pro';

  @override
  String get curveEqualPower => 'Equal';

  @override
  String get curveNextFirst => 'Next first';

  @override
  String get curveLinear => 'Linear';

  @override
  String get curveCut => 'Cut';

  @override
  String get curveMelt => 'Melt';

  @override
  String get verseEndingOverlap => 'Overlap';

  @override
  String get verseEndingEcho => 'Echo';

  @override
  String get verseEndingReverb => 'Reverb';

  @override
  String get effectNone => 'None';

  @override
  String get effectFilterSweep => 'Filter sweep';

  @override
  String get effectFilterIn => 'Filter in';

  @override
  String get effectEchoTail => 'Echo out';

  @override
  String get effectReverbTail => 'Reverb out';

  @override
  String get effectReverseCymbal => 'Reverse cymbal';

  @override
  String get effectCrash => 'Crash';

  @override
  String get effectRiser => 'Riser';

  @override
  String get effectRiserImpact => 'Riser + impact';

  @override
  String get effectImpact => 'Impact';

  @override
  String get effectBrake => 'Brake';

  @override
  String get effectSpinback => 'Spinback';

  @override
  String get effectLoopRoll => 'Loop roll';

  @override
  String get effectShortNone => 'None';

  @override
  String get effectShortFilterSweep => 'Sweep';

  @override
  String get effectShortFilterIn => 'Filter in';

  @override
  String get effectShortEchoTail => 'Echo';

  @override
  String get effectShortReverbTail => 'Reverb';

  @override
  String get effectShortReverseCymbal => 'Rev cym';

  @override
  String get effectShortCrash => 'Crash';

  @override
  String get effectShortRiser => 'Riser';

  @override
  String get effectShortRiserImpact => 'Riser+';

  @override
  String get effectShortImpact => 'Impact';

  @override
  String get effectShortBrake => 'Brake';

  @override
  String get effectShortSpinback => 'Spin';

  @override
  String get effectShortLoopRoll => 'Roll';

  @override
  String get sortUpdated => 'Updated';

  @override
  String get sortCreated => 'Created';

  @override
  String get sortTitle => 'Title';

  @override
  String get sortPlayCount => 'Play count';

  @override
  String get qualityStandard => 'Standard 96kbps';

  @override
  String get qualityMissing => 'Couldn\'t get audio';

  @override
  String get qualityOffline => 'Offline';

  @override
  String get qualityLocal => 'Local file';

  @override
  String qualityHq(String detail) {
    return 'HQ $detail';
  }

  @override
  String get audioOnly => 'Audio only';

  @override
  String regionDefaultName(int n) {
    return 'Section $n';
  }

  @override
  String chapterDefaultName(int n) {
    return 'Chapter $n';
  }

  @override
  String barName(int n) {
    return 'Bar $n';
  }

  @override
  String barRangeName(int from, int to) {
    return 'Bars $from-$to';
  }

  @override
  String get tempoUnsteady => 'Tempo varies';

  @override
  String charCount(int n, int max) {
    return '$n / $max characters';
  }

  @override
  String get deleteConfirmTitle => 'Delete?';

  @override
  String get errNetwork => 'No network connection';

  @override
  String get errTimeout => 'Timed out (slow connection or busy server)';

  @override
  String get errPurchase => 'This video must be purchased';

  @override
  String get errNotFound =>
      'Video not found (it may be private, deleted or unlisted)';

  @override
  String get errRateLimit =>
      'Too many requests to YouTube. Please wait a moment and try again';

  @override
  String get errTransient => 'YouTube didn\'t respond. Please try again';

  @override
  String get errFile => 'Can\'t read or write the file';

  @override
  String get errFormat => 'Can\'t read the data format';

  @override
  String get errUnknown => 'Unknown error';

  @override
  String get errAge =>
      'Age-restricted video. It requires a YouTube sign-in, so it can\'t be opened in this app';

  @override
  String get errBot => 'YouTube flagged this as a bot. Please try again later';

  @override
  String get errMembers => 'This video is for channel members only';

  @override
  String get errRegion => 'This video isn\'t available in your region';

  @override
  String get errPrivate => 'This video is private';

  @override
  String get errLive => 'Live and upcoming videos can\'t be played';

  @override
  String get errRemoved => 'This video has been removed';

  @override
  String get errUnplayable => 'This video can\'t be played';

  @override
  String errUnplayableReason(String reason) {
    return 'This video can\'t be played (YouTube: $reason)';
  }

  @override
  String analysisDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analyzed $count songs',
      one: 'Analyzed 1 song',
    );
    return '$_temp0';
  }

  @override
  String withNote(String text, String note) {
    return '$text ($note)';
  }

  @override
  String get listSeparator => ', ';

  @override
  String loudnessDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Measured the volume of $count songs',
      one: 'Measured the volume of 1 song',
    );
    return '$_temp0';
  }

  @override
  String loudnessFailed(int count) {
    return '$count failed';
  }

  @override
  String get fetchRateLimited => 'Rate limited. Please wait and retry';

  @override
  String analysisSkipped(int count, int min) {
    return '$count skipped ($min+ min long)';
  }

  @override
  String analysisFailed(int count) {
    return '$count couldn\'t be loaded';
  }

  @override
  String get stopped => 'stopped';

  @override
  String minSecShort(int m, int s) {
    return '${m}m ${s}s';
  }

  @override
  String get sfxLow => 'Low';

  @override
  String get sfxNormal => 'Normal';

  @override
  String get sfxHigh => 'High';

  @override
  String secShort(int s) {
    return '${s}s';
  }

  @override
  String minShort(int m) {
    return '${m}m';
  }

  @override
  String practiceRateDown(String from, String to) {
    return 'Missed a few: $from → $to';
  }

  @override
  String practiceRateUp(String from, String to) {
    return 'Speed up $from → $to';
  }

  @override
  String practiceLeft(int count) {
    return 'Good! $count to go';
  }

  @override
  String get practiceAtTarget => 'Playing at target speed';

  @override
  String get stageWithModel => 'With video';

  @override
  String get stageAudioOnly => 'Audio only';

  @override
  String get stageSolo => 'On your own';

  @override
  String thumbFailed(int count) {
    return 'Couldn\'t get $count thumbnails';
  }

  @override
  String get thumbPaused => 'Paused. You can resume from Settings > Data';

  @override
  String get thumbPausedFailing => 'Paused: thumbnails keep failing';

  @override
  String thumbDone(int count) {
    return 'Got $count thumbnails';
  }

  @override
  String get thumbStartFailed => 'Couldn\'t start getting thumbnails';

  @override
  String copyOf(String title) {
    return '$title (copy)';
  }

  @override
  String get regionsPill => 'A-B';

  @override
  String range(String from, String to) {
    return '$from–$to';
  }

  @override
  String get rangeMark => '–';

  @override
  String get beatMatchShort => 'Beat';
}
