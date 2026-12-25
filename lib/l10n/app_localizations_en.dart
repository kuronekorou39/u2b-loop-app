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
  String chaptersImportCount(int count) {
    return 'Import chapters ($count)';
  }

  @override
  String get splitWholeByBars => 'Split whole song by bars';

  @override
  String get removeFromPlaylist => 'Remove from playlist';

  @override
  String get regionSaved => 'Section saved';

  @override
  String get regionAddHere => 'Add from playback position';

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
  String get splitFollow => 'Split the rest like this';

  @override
  String get splitFollowNothing => 'Nothing left to split after this';

  @override
  String splitFollowReplace(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count sections after this will be replaced',
      one: 'The section after this will be replaced',
    );
    return '$_temp0 with the new split';
  }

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
  String get videoFitWidth => 'Fit width (drag to move)';

  @override
  String get videoFitWhole => 'Show whole video';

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

  @override
  String analysisDoneUnsteady(String key) {
    return 'Done: tempo varies (no steady beat)$key';
  }

  @override
  String analysisDoneWith(String result) {
    return 'Done: $result';
  }

  @override
  String offlineDeleteConfirm(String title) {
    return 'Delete the offline video and subtitles of \"$title\"?\n(The song settings are kept)';
  }

  @override
  String get sortedByMatch => 'Sorted by how well songs mix';

  @override
  String sortedByMatchUnknown(int count) {
    return 'Sorted by how well songs mix ($count not analyzed, at the end)';
  }

  @override
  String quoted(String name) {
    return '\"$name\"';
  }

  @override
  String get song => 'Song';

  @override
  String get playlist => 'Playlist';

  @override
  String get playlists => 'Playlists';

  @override
  String get songs => 'Songs';

  @override
  String get tags => 'Tags';

  @override
  String removedFromPlaylist(String what) {
    return 'Removed $what from the playlist';
  }

  @override
  String viewLabel(String name) {
    return 'View: $name';
  }

  @override
  String songsSelected(int count) {
    return '$count selected';
  }

  @override
  String get newPlaylist => 'New playlist';

  @override
  String get nameSeparator => ' & ';

  @override
  String playlistsCount(int count) {
    return '$count playlists';
  }

  @override
  String playlistsDeleteConfirm(String name) {
    return 'Delete $name? (Songs are kept)';
  }

  @override
  String tagQuoted(String name) {
    return 'tag \"$name\"';
  }

  @override
  String tagsCount(int count) {
    return '$count tags';
  }

  @override
  String deleteConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String tagsDeleteUsedConfirm(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Delete $name?\nIt will be removed from $_temp0 (songs are kept)';
  }

  @override
  String colorOf(String name) {
    return 'Color of \"$name\"';
  }

  @override
  String colorOfCount(int count) {
    return 'Color of $count tags';
  }

  @override
  String get viewList => 'List';

  @override
  String get viewGridLarge => 'Large grid';

  @override
  String get viewGridSmall => 'Small grid';

  @override
  String get viewListLarge => 'Large list';

  @override
  String get viewListSmall => 'Small list';

  @override
  String etaHours(int h, int m) {
    return 'about ${h}h ${m}m';
  }

  @override
  String etaMinutes(int m) {
    return 'about $m min';
  }

  @override
  String get etaUnderMinute => 'under a minute';

  @override
  String remaining(String time) {
    return '$time left';
  }

  @override
  String get baseLabel => 'Based on';

  @override
  String get search => 'Search';

  @override
  String get invalidShareUrl => 'Invalid share link';

  @override
  String analyzeTooLong(int min) {
    return 'Songs of $min minutes or more aren\'t analyzed. Tap to enter by hand';
  }

  @override
  String get analyzeNotMusic =>
      'Doesn\'t seem to be music (no beat found). Tap to enter by hand';

  @override
  String get analyzeNotDetected =>
      'Couldn\'t detect tempo/key. Tap to enter by hand';

  @override
  String get unplayableSkipped => 'Can\'t be played (skipped in playlists)';

  @override
  String get analyzeAfterThumb => 'Please analyze after thumbnails are done';

  @override
  String deleteTitleConfirm(String title) {
    return 'Delete \"$title\"?';
  }

  @override
  String abTimeOf(String name) {
    return 'A-B times of $name';
  }

  @override
  String playCountPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
    );
    return '$_temp0';
  }

  @override
  String tagRemoved(String name) {
    return 'Removed tag \"$name\"';
  }

  @override
  String get exportRegionHint => 'Export this section as audio or video';

  @override
  String addedTo(String name) {
    return 'Added to \"$name\"';
  }

  @override
  String saveOf(String name) {
    return 'Save $name';
  }

  @override
  String get analyzeFailed => 'Couldn\'t analyze tempo/key';

  @override
  String createdAndAdded(String name) {
    return 'Created \"$name\" and added';
  }

  @override
  String get needBothAb => 'Please set both A and B';

  @override
  String get thumbGetFailed => 'Couldn\'t get the thumbnail';

  @override
  String get analyzingInBulk => 'This song is being analyzed in a batch';

  @override
  String get savedTapToDelete => 'Saved in the app. Tap to delete';

  @override
  String get urlCopyTip => 'Copy URL (hold to open)';

  @override
  String get discardMessage => 'You have unsaved changes.';

  @override
  String get addToNewPlaylist => 'Create a new playlist and add';

  @override
  String get offlineDeleted => 'Deleted offline data';

  @override
  String get playlistsEmpty => 'No playlists';

  @override
  String get offlineDelete => 'Delete offline data';

  @override
  String get urlCopied => 'URL copied';

  @override
  String get dataNotFound => 'Data not found';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get removeInAppSave => 'Remove from app storage';

  @override
  String get addToPlaylist => 'Add to playlist';

  @override
  String get thumbGet => 'Get thumbnail';

  @override
  String get editAbTime => 'Edit A-B times';

  @override
  String get similarSongs => 'Good matches';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get saveExport => 'Save / Export';

  @override
  String get plusTag => '+ Add tag';

  @override
  String get tryAgain => 'Try again';

  @override
  String get duplicated => 'Duplicated';

  @override
  String get memoHint => 'Practice notes, etc.';

  @override
  String get notDetected => 'Not detected';

  @override
  String get notMusic => 'Not music';

  @override
  String get analyzing => 'Analyzing…';

  @override
  String get revert => 'Undo';

  @override
  String get plusAdd => '+ Add';

  @override
  String get notAnalyzed => 'Not analyzed';

  @override
  String get discard => 'Discard';

  @override
  String get create => 'Create';

  @override
  String get details => 'Details';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get memo => 'Notes';

  @override
  String addedCountTo(int count, String name) {
    return 'Added $count to \"$name\"';
  }

  @override
  String addToPlaylistCount(int count) {
    return 'Add to playlist ($count)';
  }

  @override
  String unplayableWith(String reason) {
    return 'Can\'t play ($reason)';
  }

  @override
  String othersCount(int count) {
    return '+$count more';
  }

  @override
  String playCountShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
    );
    return '$_temp0';
  }

  @override
  String regionsCount(int count) {
    return 'A-B $count';
  }

  @override
  String get fetchFailedTap => 'Failed (tap for options)';

  @override
  String get fetchingData => 'Loading...';

  @override
  String get fetchingInfo => 'Getting info...';

  @override
  String get fetching => 'Loading...';

  @override
  String get fetchFailed => 'Failed';

  @override
  String get tag => 'Tag';

  @override
  String songCountDup(int count, int dup) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 · $dup already added';
  }

  @override
  String get importMixFailed =>
      'Couldn\'t load the mix (YouTube may be limiting it)';

  @override
  String importFailed(String error) {
    return 'Couldn\'t load: $error';
  }

  @override
  String addSongs(int count) {
    return 'Add ($count)';
  }

  @override
  String importNewOnly(int count) {
    return 'New only $count';
  }

  @override
  String loadingCount(int count) {
    return 'Loading… $count songs';
  }

  @override
  String importAll(int count) {
    return 'All $count';
  }

  @override
  String get importEmpty => 'No videos in the playlist';

  @override
  String get importPlaylist => 'Add playlist';

  @override
  String get importWhole => 'Whole playlist';

  @override
  String get loading => 'Loading…';

  @override
  String get importWhat => 'What to add';

  @override
  String get importVideoOnly => 'This video only';

  @override
  String get otherTag => 'Other tag…';

  @override
  String get importSongs => 'Songs to add';

  @override
  String get pickTag => 'Pick a tag';

  @override
  String get pickSongs => 'Pick songs';

  @override
  String get noTag => 'None';

  @override
  String get pickEllipsis => 'Pick…';

  @override
  String duplicatedCount(int count) {
    return 'Duplicated $count';
  }

  @override
  String get plusToCreate => 'Tap + to create one';

  @override
  String get createPlaylist => 'Create playlist';

  @override
  String get tagsEmpty => 'No tags';

  @override
  String get createFromTags => 'From tags';

  @override
  String get createEmpty => 'Empty';

  @override
  String selectedOf(int total, int count) {
    return '$count of $total selected';
  }

  @override
  String addCount(int count) {
    return 'Add ($count)';
  }

  @override
  String get selectAllLong => 'Select all';

  @override
  String get clearAll => 'Clear all';

  @override
  String get alreadyAdded => 'Added';

  @override
  String get tagFilter => 'Tag filter';

  @override
  String get filterByTag => 'Filter by tag';

  @override
  String get untagged => 'Untagged';

  @override
  String get filterInclude => 'Include';

  @override
  String get filterExclude => 'Exclude';

  @override
  String get tagSelectHint =>
      'Tap or hold to select. Reorder with ⇅ at the top right';

  @override
  String get tagOrderHint => 'Song tags follow this order, top to bottom';

  @override
  String get thumbAuto => 'Back to auto (most played song)';

  @override
  String get plusToCreate2 => 'Tap + to create one';

  @override
  String get pickThumb => 'Pick thumbnail';

  @override
  String get exampleArtist => 'Artist';

  @override
  String get createTag => 'Create tag';

  @override
  String get deleteTag => 'Delete tag';

  @override
  String get renameTag => 'Rename tag';

  @override
  String get changeColor => 'Change color';

  @override
  String get exampleGenre => 'Genre';

  @override
  String get exampleAlbum => 'Album';

  @override
  String get tagName => 'Tag name';

  @override
  String addedFrom(String title, int count) {
    return 'Added $count songs from \"$title\"';
  }

  @override
  String addedThumbs(int count) {
    return 'Added $count (getting thumbnails...)';
  }

  @override
  String get urlHint => 'YouTube URL / share link';

  @override
  String get addedFetching => 'Added (getting info...)';

  @override
  String get invalidYoutubeUrl => 'Invalid YouTube URL';

  @override
  String get loadingFile => 'Loading file...';

  @override
  String get pickLocalFile => 'Choose a local file';

  @override
  String get files => 'Files';

  @override
  String get or => 'or';

  @override
  String get photos => 'Photos';

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String deleteSelectedConfirm(int count) {
    return 'Delete the $count selected?';
  }

  @override
  String get changeFilter => 'Try changing the filter';

  @override
  String get infoFailed => 'Couldn\'t get the info';

  @override
  String get noMatch => 'Nothing matches';

  @override
  String get stillFetching => 'Still loading...';

  @override
  String get noData => 'Nothing here yet';

  @override
  String get plusToAdd => 'Tap + to add';

  @override
  String get reorderDone => 'Finish reordering';

  @override
  String get changeView => 'Change view';

  @override
  String get toGridView => 'Show as grid';

  @override
  String get toListView => 'Show as list';

  @override
  String get searchClose => 'Close search';

  @override
  String get selectionClear => 'Cancel selection';

  @override
  String get sort => 'Sort';

  @override
  String get reorder => 'Reorder';

  @override
  String get addToPlShort => 'Playlist';

  @override
  String get selectAll => 'Select all';

  @override
  String get order => 'Order';

  @override
  String get ascending => 'Ascending';

  @override
  String get descending => 'Descending';

  @override
  String get color => 'Color';

  @override
  String get stop => 'Stop';

  @override
  String shareTooLarge(int count, int chars) {
    return 'Too much to share ($count songs, $chars characters). Keep it to about 150 songs.';
  }

  @override
  String regionsOf(int count, int total) {
    return '$count/$total sections';
  }

  @override
  String savePlaylist(String name, int count) {
    return 'Save $name ($count songs)';
  }

  @override
  String analyzingProgress(int done, int total) {
    return 'Analyzing $done / $total';
  }

  @override
  String analyzeAllHint(int count) {
    return 'Analyze $count new or outdated songs';
  }

  @override
  String trackIncluded(String title) {
    return '\"$title\" will be played';
  }

  @override
  String trackSkipped(String title) {
    return '\"$title\" will be skipped';
  }

  @override
  String regionsSkipped(int total) {
    return '0/$total sections (skipped)';
  }

  @override
  String addedCount(int count) {
    return 'Added $count';
  }

  @override
  String get trackSkipHint => 'Stays in the playlist but is skipped';

  @override
  String get saveAllHint => 'Keep in the app / export to the device';

  @override
  String get sortByMatchHint => 'Puts songs with close tempo and key together';

  @override
  String get analyzingOther => 'Analyzing another playlist';

  @override
  String get needTwoAnalyzed => 'Needs at least 2 analyzed songs';

  @override
  String get noYoutube => 'No YouTube videos';

  @override
  String get busyThumbs => 'Unavailable while getting thumbnails';

  @override
  String get autoTagOff => 'Stopped adding by tags';

  @override
  String songsJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count songs',
      one: 'Added 1 song',
    );
    return '$_temp0';
  }

  @override
  String get playlistNotFound => 'Playlist not found';

  @override
  String get thumbDefault => 'Back to default (first song)';

  @override
  String get analyzeAll => 'Analyze tempo/key for all';

  @override
  String get unplayableWillSkip => 'Can\'t be played, will be skipped';

  @override
  String get trackSkip => 'Skip in playback';

  @override
  String get analyzingTempoKey => 'Analyzing tempo/key…';

  @override
  String get playWholeHint => 'Play the full song without sections';

  @override
  String get takeOutOfPlaylist => 'Remove from playlist';

  @override
  String get analyzingTempoKey2 => 'Analyzing tempo/key';

  @override
  String get renamePlaylist => 'Rename playlist';

  @override
  String get allAnalyzedMsg => 'Everything is already analyzed';

  @override
  String get tagsSet => 'Tags set';

  @override
  String get deletePlaylist => 'Delete playlist';

  @override
  String get sortByAdded => 'Sort by date added';

  @override
  String get sortByTitleNumber => 'Sort by title';

  @override
  String get sorted => 'Sorted';

  @override
  String get offlinePlayable => 'Playable offline';

  @override
  String get createFromOffline => 'From songs playable offline';

  @override
  String get offlineEmpty => 'No songs are playable offline yet';

  @override
  String get sortByMatch => 'Sort for mixing';

  @override
  String get pickThumbLong => 'Pick thumbnail';

  @override
  String get stoppingAfterThis => 'Stopping after this song';

  @override
  String get allAnalyzed => 'All analyzed';

  @override
  String get linkTags => 'Link tags';

  @override
  String get songsEmpty => 'No songs';

  @override
  String get trackInclude => 'Include in playback';

  @override
  String get saveAll => 'Save all';

  @override
  String get hasAb => 'A-B set';

  @override
  String get moveToTop => 'Move to top';

  @override
  String get pickRegions => 'Choose sections';

  @override
  String get addSong => 'Add songs';

  @override
  String get change => 'Change';

  @override
  String get share => 'Share';

  @override
  String regionsInclWhole(int count) {
    return '$count sections (incl. full song)';
  }

  @override
  String get autoAddByTagHint =>
      'Adds tagged songs, including ones you tag later';

  @override
  String get pickFromListHint => 'Search or filter by tag, then pick songs';

  @override
  String get noSongsToAdd => 'No songs to add';

  @override
  String get noSongMatch => 'No songs match';

  @override
  String get autoAddByTag => 'Add automatically by tag';

  @override
  String get regionsCollapse => 'Hide sections';

  @override
  String get pickFromList => 'Choose from the list';

  @override
  String get regionsExpand => 'Show sections';

  @override
  String get selectSongs => 'Select songs';

  @override
  String get alreadyIn => 'Added';

  @override
  String get nothingSelected => 'None selected';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String tagsClearAllConfirm(int count) {
    return 'Remove all tags from the $count selected songs?';
  }

  @override
  String tagsApplyTo(int count) {
    return 'Tags (apply to $count)';
  }

  @override
  String get tagsClearAll => 'Remove all tags';

  @override
  String get newTagCreate => 'Create a new tag';

  @override
  String get newTag => 'New tag';

  @override
  String get remove => 'Remove';

  @override
  String get newTagAdd => 'Create a new tag and add';

  @override
  String get createAndAdd => 'Create and add';

  @override
  String get selectTags => 'Select tags';

  @override
  String get localFile => 'Local file';

  @override
  String get backupAnalysis => 'Analysis results (BPM, key, etc.)';

  @override
  String get backupContents => 'What\'s in the backup';

  @override
  String get backupRegions => 'A-B sections, first verse';

  @override
  String get backupMedia => 'Video, audio, subtitles';

  @override
  String get backupMemo => 'Notes, playback speed';

  @override
  String get backupThumbs => 'Thumbnail images';

  @override
  String get appSettings => 'App settings';

  @override
  String get backupExcluded => 'Not included';

  @override
  String get backupSongs => 'Songs';

  @override
  String get backupIncluded => 'Included';

  @override
  String get exportVerb => 'Export';

  @override
  String get waveform => 'Waveforms';

  @override
  String get audioFormatsTitle =>
      'Audio available for this song (peak bitrate)';

  @override
  String get audioFormatsLoading => 'Checking…';

  @override
  String get audioFormatsFailed => 'Could not check';

  @override
  String get audioFormats256Found => '256 kbps: available';

  @override
  String get audioFormats256Hidden =>
      '256 kbps: not visible (it may exist for Premium members only)';

  @override
  String get hqLogEmpty => 'Nothing yet. Play a YouTube song first';

  @override
  String get logCopied => 'Log copied';

  @override
  String get hqLog => 'High-quality audio log';

  @override
  String get copy => 'Copy';

  @override
  String statsSongsValue(int count, int yt, int local) {
    return '$count (YouTube: $yt / local: $local)';
  }

  @override
  String statsMostValue(String title, int count) {
    return '$title ($count)';
  }

  @override
  String countUnit(int count) {
    return '$count';
  }

  @override
  String timesUnit(int count) {
    return '$count';
  }

  @override
  String get statsTime => 'Estimated practice time';

  @override
  String get statsMost => 'Most played';

  @override
  String get statsPlays => 'Total plays';

  @override
  String get statsOldest => 'First added';

  @override
  String get statsSongs => 'Songs';

  @override
  String get stats => 'Statistics';

  @override
  String imported(String name, int count) {
    return 'Imported \"$name\" ($count songs)';
  }

  @override
  String abCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count A-B sections',
      one: '1 A-B section',
    );
    return '$_temp0';
  }

  @override
  String get shareReceived => 'Playlist received';

  @override
  String get import => 'Import';

  @override
  String get urlCopied2 => 'URL copied';

  @override
  String get qrCode => 'QR code';

  @override
  String get send => 'Send';

  @override
  String get similarEmpty => 'No other analyzed songs';

  @override
  String get tempoKeyHint =>
      'Detection can mistake double/half tempo or major/minor.';

  @override
  String get numberPositive => 'Enter a number of 1 or more';

  @override
  String get numberRequired => 'Enter a number';

  @override
  String get tempoKey => 'Tempo / Key';

  @override
  String get tempoSections => 'Tempo changes';

  @override
  String get emptyIsUnset => 'Empty = not set';

  @override
  String get keySections => 'Key changes';

  @override
  String get reanalyze => 'Re-analyze';

  @override
  String get key => 'Key';

  @override
  String get thumbSelect => 'Select thumbnail';

  @override
  String get thumbsGetting => 'Getting thumbnails';

  @override
  String get selectAllShort => 'All';

  @override
  String get saveTargetOffline => 'In app';

  @override
  String get saveTargetDevice => 'Export';

  @override
  String get bulkStopped => 'Stopped. ';

  @override
  String bulkSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saved $count songs',
      one: 'Saved 1 song',
    );
    return '$_temp0';
  }

  @override
  String bulkExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count songs',
      one: 'Exported 1 song',
    );
    return '$_temp0';
  }

  @override
  String bulkFailed(int count, String names) {
    return '. $count failed: $names';
  }

  @override
  String bulkFailedMore(int count, String names) {
    return '. $count failed: $names and more';
  }

  @override
  String get exportQuality360 => '360p (as is, fast)';

  @override
  String get saveAudioOnly => 'Audio only';

  @override
  String deleteAllReallyMessage(int items, int playlists, int tags) {
    return 'You will permanently lose everything here. Songs: $items, playlists: $playlists, tags: $tags.';
  }

  @override
  String backupRestoreMessage(int items, int playlists, int tags) {
    return 'This replaces all your current data. The backup has songs: $items, playlists: $playlists, tags: $tags.';
  }

  @override
  String offlineVideosDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Deletes the saved video and subtitles of $_temp0. Your songs and A-B sections are kept.';
  }

  @override
  String get deleteAllDataMessage =>
      'All songs, playlists and tags will be deleted.\nThis can\'t be undone.';

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String loadFailedWith(String error) {
    return 'Couldn\'t load: $error';
  }

  @override
  String restoreFailed(String error) {
    return 'Couldn\'t restore: $error';
  }

  @override
  String get autoCacheClearMessage =>
      'Songs will be loaded again the next time you play them. Songs saved offline are kept.';

  @override
  String offlineVideosDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted $count offline videos',
      one: 'Deleted 1 offline video',
    );
    return '$_temp0';
  }

  @override
  String remainingCount(int count) {
    return '$count left';
  }

  @override
  String get waveformsDeleteMessage =>
      'They will be made again from the audio the next time you play each song.';

  @override
  String get appliesToNewSaves => 'Applies to videos you save from now on';

  @override
  String get autoCacheCleared => 'Auto cache cleared';

  @override
  String get deletedAllData => 'All data deleted';

  @override
  String get offlineVideosNone => 'No offline videos';

  @override
  String get offlineVideosDeleteAll => 'Delete all offline videos';

  @override
  String get autoCacheClear => 'Clear auto cache';

  @override
  String get backupExport => 'Export a backup';

  @override
  String get backupRestore => 'Restore a backup';

  @override
  String get autoCacheLimit => 'Auto cache limit';

  @override
  String get waveformsDelete => 'Delete saved waveforms';

  @override
  String get deleteAllData => 'Delete all data';

  @override
  String get deleteAllReallyTitle => 'Delete everything?';

  @override
  String get backupSaveTitle => 'Save backup';

  @override
  String get waveformsDeleted => 'Waveforms deleted';

  @override
  String get exported => 'Exported';

  @override
  String get offlineVideos => 'Offline videos';

  @override
  String get autoCache => 'Auto cache';

  @override
  String get restored => 'Restored';

  @override
  String get backup => 'Backup';

  @override
  String get replaceVerb => 'Replace';

  @override
  String get deletePermanently => 'Delete forever';

  @override
  String get pausedState => 'Paused';

  @override
  String get keepOnDevice => 'Keep on device';

  @override
  String get thumbnails => 'Thumbnails';

  @override
  String get clearVerb => 'Clear';

  @override
  String get calculating => 'Calculating…';

  @override
  String get unlimited => 'Unlimited';

  @override
  String get storageUsed => 'Used';

  @override
  String get gettingState => 'Loading';

  @override
  String get notFetched => 'Missing';

  @override
  String get resume => 'Resume';

  @override
  String get debugPerfOverlay => 'Performance overlay';

  @override
  String get debugExit => 'Turn off debug mode';

  @override
  String get debugBetaUpdates => 'Get beta updates';

  @override
  String get debugBeatError => 'Show beat offset';

  @override
  String get backupNotJson => 'Can\'t read the backup file (not JSON)';

  @override
  String backupBroken(String error) {
    return 'The backup is damaged: $error';
  }

  @override
  String get backupBadFormat => 'This isn\'t a valid backup file';

  @override
  String get noMuxedStream =>
      'This video can\'t be saved at this quality (high resolution only)';

  @override
  String mergeFailedReason(String reason) {
    return 'Couldn\'t combine the video and audio ($reason)';
  }

  @override
  String get qualityStreamFailed => 'Couldn\'t get this quality';

  @override
  String get videoDownloadFailed => 'Couldn\'t download the video';

  @override
  String get audioDownloadFailed => 'Couldn\'t download the audio';

  @override
  String get mergeFailed => 'Couldn\'t combine the video and audio';

  @override
  String get audioGetFailed => 'Couldn\'t get the audio';

  @override
  String get downloadFailed => 'Download failed';

  @override
  String shareFailed(String error) {
    return 'Couldn\'t share: $error';
  }

  @override
  String exportFailedShort(String error) {
    return 'Export failed: $error';
  }

  @override
  String get exportEmptyRange => 'The section to export has no length';

  @override
  String get savedToPhotos => 'Saved to Photos';

  @override
  String get exporting => 'Exporting...';

  @override
  String get saved => 'Saved';

  @override
  String get exportNoResult => 'No result was returned';

  @override
  String gettingVideoQuality(String quality) {
    return 'Loading video ($quality)...';
  }

  @override
  String get exportFallbackAudio =>
      'Couldn\'t get high-quality audio. Exporting at 96kbps';

  @override
  String get exportFallbackHd =>
      'Couldn\'t get a higher quality. Exporting at 360p';

  @override
  String get exportFallbackNoHd =>
      'No higher quality available. Exporting at 360p';

  @override
  String get exportFallbackNoAudio =>
      'Couldn\'t get the audio. Exporting at 360p';

  @override
  String get exportFallbackNoVideo =>
      'Couldn\'t get the video. Exporting at 360p';

  @override
  String get exportFallbackMerge => 'Couldn\'t combine them. Exporting at 360p';

  @override
  String get videoAudioPrepareFailed => 'Couldn\'t prepare the video and audio';

  @override
  String get gettingHqAudio => 'Loading high-quality audio...';

  @override
  String get gettingVideoInfo => 'Loading video info...';

  @override
  String get mergingVideoAudio => 'Combining video and audio...';

  @override
  String videoGetFailed(String error) {
    return 'Couldn\'t get the video: $error';
  }

  @override
  String qualityGetFailed(String error) {
    return 'Couldn\'t get the video qualities: $error';
  }

  @override
  String joinedTitle(String title, int count) {
    return '$title ($count sections)';
  }

  @override
  String get saveInAppYoutubeOnly =>
      'Only YouTube songs can be saved in the app';

  @override
  String savedInAppSubtitles(String detail) {
    return 'Saved in the app ($detail, with subtitles)';
  }

  @override
  String sectionRange(String range) {
    return 'Section $range';
  }

  @override
  String saveFailed(String error) {
    return 'Couldn\'t save: $error';
  }

  @override
  String savedInApp(String detail) {
    return 'Saved in the app ($detail)';
  }

  @override
  String get bulkNothing => 'Nothing to save (all songs are saved)';

  @override
  String get exportNoSource => 'No video to export';

  @override
  String get qualityNone => 'No quality available to save';

  @override
  String get standardQualityFast => 'Standard (96kbps, fast)';

  @override
  String get bulkSaving => 'Saving songs...';

  @override
  String get preparingVideo => 'Preparing video...';

  @override
  String get saveInApp => 'Save in app';

  @override
  String get saving => 'Saving...';

  @override
  String get saveTo => 'Save to';

  @override
  String get highQuality => 'High quality';

  @override
  String get allRegionsJoined => 'Joined';

  @override
  String get saveKind => 'Type';

  @override
  String get videoQuality => 'Quality';

  @override
  String get audioQuality => 'Audio';

  @override
  String get saveRange => 'Range';

  @override
  String updateMessageBeta(String version) {
    return 'v$version (beta) is available.\nDownload and install it?';
  }

  @override
  String updateMessage(String version) {
    return 'v$version is available.\nDownload and install it?';
  }

  @override
  String updateLatest(String version) {
    return 'You\'re up to date (v$version)';
  }

  @override
  String get updateCheckFailed => 'Couldn\'t check for updates';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get download => 'Download';

  @override
  String get later => 'Later';

  @override
  String get noPlayableStream => 'No playable stream';

  @override
  String get preparing => 'Preparing...';

  @override
  String get loadingOffline => 'Loading saved video...';

  @override
  String get loadingFromCache => 'Loading from cache...';

  @override
  String get loadingStreamInfo => 'Loading stream info...';

  @override
  String get preparingPlayer => 'Preparing player...';

  @override
  String get loadingMetadata => 'Loading details...';

  @override
  String get playingNow => 'Playing';

  @override
  String get loadDone => 'Loaded';

  @override
  String get loadingTapCancel => 'Loading... (tap to cancel)';

  @override
  String get loadTimeout =>
      'Loading took too long. You can use the controls again.';

  @override
  String get waveformFailedShort => 'Waveform failed';

  @override
  String get wholeSongRange => 'Full song';

  @override
  String get sortLastPlayed => 'Last played';

  @override
  String get groupByChannel => 'By channel';

  @override
  String get channelSingles => 'Channels with one song';

  @override
  String get channelUnknown => 'Unknown channel';

  @override
  String get channelRestoreName => 'Restore original name';

  @override
  String get channelName => 'Channel name';

  @override
  String channelFilling(int done, int total) {
    return 'Getting names $done / $total';
  }

  @override
  String channelSelectedOf(int selected, int count) {
    return '$selected / $count';
  }

  @override
  String get unsorted => 'Unsorted';

  @override
  String get unsortedDone => 'That was the last song';

  @override
  String unsortedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs left',
      one: '1 song left',
      zero: 'Nothing left to sort',
    );
    return '$_temp0';
  }

  @override
  String get untaggedOk => 'No tag needed';

  @override
  String get groupOpen => 'Open';

  @override
  String get groupClose => 'Close';
}
