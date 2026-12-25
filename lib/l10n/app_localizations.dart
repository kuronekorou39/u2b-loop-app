import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  /// No description provided for @settingsTitle.
  ///
  /// In ja, this message translates to:
  /// **'設定'**
  String get settingsTitle;

  /// No description provided for @settingsMix.
  ///
  /// In ja, this message translates to:
  /// **'ミックス'**
  String get settingsMix;

  /// No description provided for @settingsDisplayPlayback.
  ///
  /// In ja, this message translates to:
  /// **'表示・再生'**
  String get settingsDisplayPlayback;

  /// No description provided for @settingsData.
  ///
  /// In ja, this message translates to:
  /// **'データ'**
  String get settingsData;

  /// No description provided for @settingsDebug.
  ///
  /// In ja, this message translates to:
  /// **'デバッグ'**
  String get settingsDebug;

  /// No description provided for @settingsDebugEnabled.
  ///
  /// In ja, this message translates to:
  /// **'デバッグモードをオンにしました'**
  String get settingsDebugEnabled;

  /// No description provided for @settingsToLight.
  ///
  /// In ja, this message translates to:
  /// **'ライトモードにする'**
  String get settingsToLight;

  /// No description provided for @settingsToDark.
  ///
  /// In ja, this message translates to:
  /// **'ダークモードにする'**
  String get settingsToDark;

  /// No description provided for @settingsCounts.
  ///
  /// In ja, this message translates to:
  /// **'曲 {songs} · プレイリスト {playlists} · タグ {tags}'**
  String settingsCounts(int songs, int playlists, int tags);

  /// No description provided for @settingsCheckUpdate.
  ///
  /// In ja, this message translates to:
  /// **'更新を確認'**
  String get settingsCheckUpdate;

  /// No description provided for @settingsCheckingUpdate.
  ///
  /// In ja, this message translates to:
  /// **'最新版を確認中...'**
  String get settingsCheckingUpdate;

  /// No description provided for @settingsGroupDisplay.
  ///
  /// In ja, this message translates to:
  /// **'表示'**
  String get settingsGroupDisplay;

  /// No description provided for @settingsGroupPlayback.
  ///
  /// In ja, this message translates to:
  /// **'再生'**
  String get settingsGroupPlayback;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In ja, this message translates to:
  /// **'端末に合わせる'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsFrostedGlass.
  ///
  /// In ja, this message translates to:
  /// **'すりガラス効果'**
  String get settingsFrostedGlass;

  /// No description provided for @settingsTagThumbs.
  ///
  /// In ja, this message translates to:
  /// **'タグのサムネ'**
  String get settingsTagThumbs;

  /// No description provided for @settingsHqAudio.
  ///
  /// In ja, this message translates to:
  /// **'YouTube を高音質で再生'**
  String get settingsHqAudio;

  /// No description provided for @settingsVolumeNorm.
  ///
  /// In ja, this message translates to:
  /// **'音量の正規化'**
  String get settingsVolumeNorm;

  /// No description provided for @settingsSkipSilence.
  ///
  /// In ja, this message translates to:
  /// **'曲の後の無音を飛ばす'**
  String get settingsSkipSilence;

  /// No description provided for @splitByBarsTitled.
  ///
  /// In ja, this message translates to:
  /// **'{title}。小節で分ける（BPM {bpm}）'**
  String splitByBarsTitled(String title, int bpm);

  /// No description provided for @joinRegions.
  ///
  /// In ja, this message translates to:
  /// **'{count} 区間をつなぐ'**
  String joinRegions(int count);

  /// No description provided for @beatOffset.
  ///
  /// In ja, this message translates to:
  /// **'拍ずれ {ms}ms'**
  String beatOffset(String ms);

  /// No description provided for @regionSavedSwitch.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」を登録しました。\nこのプレイリストの現在のトラックを、登録した区間に切り替えますか？'**
  String regionSavedSwitch(String name);

  /// No description provided for @splitOverLimit.
  ///
  /// In ja, this message translates to:
  /// **'区間が {count} 個になり、上限を超えます。小節数を増やしてください'**
  String splitOverLimit(int count);

  /// No description provided for @clearAbConfirm.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」の A・B を未設定に戻しますか？'**
  String clearAbConfirm(String name);

  /// No description provided for @regionsAddedLimitBars.
  ///
  /// In ja, this message translates to:
  /// **'{count} 個の区間を追加しました（上限です。小節数を増やすと全部入ります）'**
  String regionsAddedLimitBars(int count);

  /// No description provided for @removeFromPlaylistConfirm.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」をプレイリストから削除しますか？'**
  String removeFromPlaylistConfirm(String title);

  /// No description provided for @splitNoTempoUseEqual.
  ///
  /// In ja, this message translates to:
  /// **'テンポが分からないので小節では分けられません。「等分」を使ってください'**
  String get splitNoTempoUseEqual;

  /// No description provided for @regionDeleteConfirm.
  ///
  /// In ja, this message translates to:
  /// **'区間「{name}」を削除しますか？'**
  String regionDeleteConfirm(String name);

  /// No description provided for @splitByBarsBpm.
  ///
  /// In ja, this message translates to:
  /// **'小節で分ける（BPM {bpm}）'**
  String splitByBarsBpm(int bpm);

  /// No description provided for @splitNoTempoManual.
  ///
  /// In ja, this message translates to:
  /// **'{title}。テンポも分からないので、区間は手で作ってください'**
  String splitNoTempoManual(String title);

  /// No description provided for @removedTitle.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」を削除しました'**
  String removedTitle(String title);

  /// No description provided for @verseNotUsedWithRegion.
  ///
  /// In ja, this message translates to:
  /// **'区間を選んだ曲は、その区間を流します（1番は使いません）'**
  String get verseNotUsedWithRegion;

  /// No description provided for @splitEquallyOf.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」を等分'**
  String splitEquallyOf(String name);

  /// No description provided for @splitDone.
  ///
  /// In ja, this message translates to:
  /// **'{count} 個の区間に分けました'**
  String splitDone(int count);

  /// No description provided for @regionEditing.
  ///
  /// In ja, this message translates to:
  /// **'{name}（編集中）'**
  String regionEditing(String name);

  /// No description provided for @verseNoLocalAudio.
  ///
  /// In ja, this message translates to:
  /// **'この曲は音声が端末に無いので、今は重ねてつなぎます'**
  String get verseNoLocalAudio;

  /// No description provided for @chapterRegionsAddedLimit.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件の区間を追加しました（上限です）'**
  String chapterRegionsAddedLimit(int count);

  /// No description provided for @splitNoTempo.
  ///
  /// In ja, this message translates to:
  /// **'テンポが分からないので小節では分けられません'**
  String get splitNoTempo;

  /// No description provided for @splitMeterBars.
  ///
  /// In ja, this message translates to:
  /// **'{meter} 拍子 · {bars} 小節ずつ'**
  String splitMeterBars(int meter, int bars);

  /// No description provided for @regionTooShortMore.
  ///
  /// In ja, this message translates to:
  /// **'この区間は短くて、これ以上分けられません'**
  String get regionTooShortMore;

  /// No description provided for @regionsAdded.
  ///
  /// In ja, this message translates to:
  /// **'{count} 個の区間を追加しました'**
  String regionsAdded(int count);

  /// No description provided for @chapterRegionsAdded.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件の区間を追加しました'**
  String chapterRegionsAdded(int count);

  /// No description provided for @chaptersAlready.
  ///
  /// In ja, this message translates to:
  /// **'チャプターはもう取り込んであります'**
  String get chaptersAlready;

  /// No description provided for @noPlayableRegion.
  ///
  /// In ja, this message translates to:
  /// **'A・B のそろった区間がありません'**
  String get noPlayableRegion;

  /// No description provided for @regionTooShort.
  ///
  /// In ja, this message translates to:
  /// **'この区間は短すぎて分けられません'**
  String get regionTooShort;

  /// No description provided for @videoInfoFailed.
  ///
  /// In ja, this message translates to:
  /// **'動画の情報を取れませんでした'**
  String get videoInfoFailed;

  /// No description provided for @verseSaved.
  ///
  /// In ja, this message translates to:
  /// **'この曲の1番として覚えました'**
  String get verseSaved;

  /// No description provided for @splitSongTooShort.
  ///
  /// In ja, this message translates to:
  /// **'曲が短くて分けられません'**
  String get splitSongTooShort;

  /// No description provided for @chaptersChecking.
  ///
  /// In ja, this message translates to:
  /// **'チャプターを調べています'**
  String get chaptersChecking;

  /// No description provided for @pipFailed.
  ///
  /// In ja, this message translates to:
  /// **'PiPに入れませんでした'**
  String get pipFailed;

  /// No description provided for @pip.
  ///
  /// In ja, this message translates to:
  /// **'ピクチャーインピクチャー'**
  String get pip;

  /// No description provided for @regionsAlreadyExist.
  ///
  /// In ja, this message translates to:
  /// **'同じ区間がもうあります'**
  String get regionsAlreadyExist;

  /// No description provided for @chaptersNone.
  ///
  /// In ja, this message translates to:
  /// **'チャプターがありません'**
  String get chaptersNone;

  /// No description provided for @verseAutoRestored.
  ///
  /// In ja, this message translates to:
  /// **'1番を自動に戻しました'**
  String get verseAutoRestored;

  /// No description provided for @chaptersImport.
  ///
  /// In ja, this message translates to:
  /// **'チャプターを取り込む'**
  String get chaptersImport;

  /// No description provided for @chaptersImportCount.
  ///
  /// In ja, this message translates to:
  /// **'チャプターを取り込む（{count}）'**
  String chaptersImportCount(int count);

  /// No description provided for @splitWholeByBars.
  ///
  /// In ja, this message translates to:
  /// **'曲全体を小節で分ける'**
  String get splitWholeByBars;

  /// No description provided for @removeFromPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストから削除'**
  String get removeFromPlaylist;

  /// No description provided for @regionSaved.
  ///
  /// In ja, this message translates to:
  /// **'区間を登録しました'**
  String get regionSaved;

  /// No description provided for @regionAddHere.
  ///
  /// In ja, this message translates to:
  /// **'今の再生位置から追加'**
  String get regionAddHere;

  /// No description provided for @splitIntoN.
  ///
  /// In ja, this message translates to:
  /// **'{n} つに分ける'**
  String splitIntoN(int n);

  /// No description provided for @clearAb.
  ///
  /// In ja, this message translates to:
  /// **'A・B をクリア'**
  String get clearAb;

  /// No description provided for @skipToSong.
  ///
  /// In ja, this message translates to:
  /// **'この曲にスキップ'**
  String get skipToSong;

  /// No description provided for @editAb.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間を編集'**
  String get editAb;

  /// No description provided for @regionNameHint.
  ///
  /// In ja, this message translates to:
  /// **'区間名を入力'**
  String get regionNameHint;

  /// No description provided for @splitByBars.
  ///
  /// In ja, this message translates to:
  /// **'小節で分ける'**
  String get splitByBars;

  /// No description provided for @rename.
  ///
  /// In ja, this message translates to:
  /// **'名前を変更'**
  String get rename;

  /// No description provided for @editTags.
  ///
  /// In ja, this message translates to:
  /// **'タグを編集'**
  String get editTags;

  /// No description provided for @switchTo.
  ///
  /// In ja, this message translates to:
  /// **'切り替える'**
  String get switchTo;

  /// No description provided for @undo.
  ///
  /// In ja, this message translates to:
  /// **'取り消し'**
  String get undo;

  /// No description provided for @saveOnly.
  ///
  /// In ja, this message translates to:
  /// **'登録のみ'**
  String get saveOnly;

  /// No description provided for @regionName.
  ///
  /// In ja, this message translates to:
  /// **'区間名'**
  String get regionName;

  /// No description provided for @clear.
  ///
  /// In ja, this message translates to:
  /// **'クリア'**
  String get clear;

  /// No description provided for @wholeSong.
  ///
  /// In ja, this message translates to:
  /// **'全体'**
  String get wholeSong;

  /// No description provided for @splitEqually.
  ///
  /// In ja, this message translates to:
  /// **'等分'**
  String get splitEqually;

  /// No description provided for @splitFollow.
  ///
  /// In ja, this message translates to:
  /// **'これを手本に続きを分ける'**
  String get splitFollow;

  /// No description provided for @splitFollowNothing.
  ///
  /// In ja, this message translates to:
  /// **'後ろに分けるところがありません'**
  String get splitFollowNothing;

  /// No description provided for @splitFollowReplace.
  ///
  /// In ja, this message translates to:
  /// **'後ろにある区間 {count} 個を、新しく分けたものに置き換えます'**
  String splitFollowReplace(int count);

  /// No description provided for @delete.
  ///
  /// In ja, this message translates to:
  /// **'削除'**
  String get delete;

  /// No description provided for @chainShort.
  ///
  /// In ja, this message translates to:
  /// **'連続'**
  String get chainShort;

  /// No description provided for @regionShort.
  ///
  /// In ja, this message translates to:
  /// **'区間'**
  String get regionShort;

  /// No description provided for @firstVerse.
  ///
  /// In ja, this message translates to:
  /// **'1番'**
  String get firstVerse;

  /// No description provided for @setPointHere.
  ///
  /// In ja, this message translates to:
  /// **'今の位置を {label} にする'**
  String setPointHere(String label);

  /// No description provided for @swapAb.
  ///
  /// In ja, this message translates to:
  /// **'A と B を入れ替え'**
  String get swapAb;

  /// No description provided for @pointForward.
  ///
  /// In ja, this message translates to:
  /// **'{label} を進める'**
  String pointForward(String label);

  /// No description provided for @pointBack.
  ///
  /// In ja, this message translates to:
  /// **'{label} を戻す'**
  String pointBack(String label);

  /// No description provided for @step.
  ///
  /// In ja, this message translates to:
  /// **'ステップ'**
  String get step;

  /// No description provided for @menu.
  ///
  /// In ja, this message translates to:
  /// **'メニュー'**
  String get menu;

  /// No description provided for @notSet.
  ///
  /// In ja, this message translates to:
  /// **'未設定'**
  String get notSet;

  /// No description provided for @volumeReduced.
  ///
  /// In ja, this message translates to:
  /// **'音量 −{db}dB'**
  String volumeReduced(int db);

  /// No description provided for @waveformFailed.
  ///
  /// In ja, this message translates to:
  /// **'波形を取得できませんでした'**
  String get waveformFailed;

  /// No description provided for @followPosition.
  ///
  /// In ja, this message translates to:
  /// **'再生位置に追従する'**
  String get followPosition;

  /// No description provided for @waveformLoading.
  ///
  /// In ja, this message translates to:
  /// **'波形を読込中...'**
  String get waveformLoading;

  /// No description provided for @refetching.
  ///
  /// In ja, this message translates to:
  /// **'再取得中...'**
  String get refetching;

  /// No description provided for @compactView.
  ///
  /// In ja, this message translates to:
  /// **'コンパクト表示'**
  String get compactView;

  /// No description provided for @zoomOut.
  ///
  /// In ja, this message translates to:
  /// **'ズームアウト'**
  String get zoomOut;

  /// No description provided for @zoomIn.
  ///
  /// In ja, this message translates to:
  /// **'ズームイン'**
  String get zoomIn;

  /// No description provided for @retry2.
  ///
  /// In ja, this message translates to:
  /// **'リトライ'**
  String get retry2;

  /// No description provided for @waveformView.
  ///
  /// In ja, this message translates to:
  /// **'波形表示'**
  String get waveformView;

  /// No description provided for @follow.
  ///
  /// In ja, this message translates to:
  /// **'追従'**
  String get follow;

  /// No description provided for @itemsCount.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件'**
  String itemsCount(int count);

  /// No description provided for @chainRegions.
  ///
  /// In ja, this message translates to:
  /// **'区間を順に連続再生'**
  String get chainRegions;

  /// No description provided for @regionLimit.
  ///
  /// In ja, this message translates to:
  /// **'区間は上限です'**
  String get regionLimit;

  /// No description provided for @renameDelete.
  ///
  /// In ja, this message translates to:
  /// **'リネーム・削除'**
  String get renameDelete;

  /// No description provided for @listClose.
  ///
  /// In ja, this message translates to:
  /// **'一覧を閉じる'**
  String get listClose;

  /// No description provided for @abRegionsTitle.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間'**
  String get abRegionsTitle;

  /// No description provided for @regionAdd.
  ///
  /// In ja, this message translates to:
  /// **'区間を追加'**
  String get regionAdd;

  /// No description provided for @add.
  ///
  /// In ja, this message translates to:
  /// **'追加'**
  String get add;

  /// No description provided for @limit.
  ///
  /// In ja, this message translates to:
  /// **'上限'**
  String get limit;

  /// No description provided for @timeInputError.
  ///
  /// In ja, this message translates to:
  /// **'「1:23.5」か秒数で入力してください'**
  String get timeInputError;

  /// No description provided for @timeOrderError.
  ///
  /// In ja, this message translates to:
  /// **'B は A より後にしてください'**
  String get timeOrderError;

  /// No description provided for @timeEmptyHint.
  ///
  /// In ja, this message translates to:
  /// **'空欄にすると未設定になります'**
  String get timeEmptyHint;

  /// No description provided for @timeHintA.
  ///
  /// In ja, this message translates to:
  /// **'例: 0:10.5'**
  String get timeHintA;

  /// No description provided for @timeHintB.
  ///
  /// In ja, this message translates to:
  /// **'例: 0:45'**
  String get timeHintB;

  /// No description provided for @cancel.
  ///
  /// In ja, this message translates to:
  /// **'キャンセル'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ja, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @barsCount.
  ///
  /// In ja, this message translates to:
  /// **'{count}小節'**
  String barsCount(int count);

  /// No description provided for @listBeatLinesFull.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストの波形に拍の線'**
  String get listBeatLinesFull;

  /// No description provided for @mixDropAlign.
  ///
  /// In ja, this message translates to:
  /// **'ドロップに合わせる'**
  String get mixDropAlign;

  /// No description provided for @sfxTiming.
  ///
  /// In ja, this message translates to:
  /// **'効果音のタイミング'**
  String get sfxTiming;

  /// No description provided for @mixLevel.
  ///
  /// In ja, this message translates to:
  /// **'つなぎ方のレベル'**
  String get mixLevel;

  /// No description provided for @beatsCount.
  ///
  /// In ja, this message translates to:
  /// **'{count}拍'**
  String beatsCount(int count);

  /// No description provided for @verseSearchRange.
  ///
  /// In ja, this message translates to:
  /// **'1番を探す範囲'**
  String get verseSearchRange;

  /// No description provided for @crossfade.
  ///
  /// In ja, this message translates to:
  /// **'クロスフェード'**
  String get crossfade;

  /// No description provided for @mixEntryPick.
  ///
  /// In ja, this message translates to:
  /// **'出入り口を選ぶ'**
  String get mixEntryPick;

  /// No description provided for @mixBandSwap.
  ///
  /// In ja, this message translates to:
  /// **'帯域の入れ替え'**
  String get mixBandSwap;

  /// No description provided for @mixEffectFull.
  ///
  /// In ja, this message translates to:
  /// **'切り替えの演出'**
  String get mixEffectFull;

  /// No description provided for @volumeLinesShow.
  ///
  /// In ja, this message translates to:
  /// **'音量の線を表示'**
  String get volumeLinesShow;

  /// No description provided for @tempoMatch.
  ///
  /// In ja, this message translates to:
  /// **'テンポ合わせ'**
  String get tempoMatch;

  /// No description provided for @mixGroupEffects.
  ///
  /// In ja, this message translates to:
  /// **'演出・効果音'**
  String get mixGroupEffects;

  /// No description provided for @sfxVolume.
  ///
  /// In ja, this message translates to:
  /// **'効果音の音量'**
  String get sfxVolume;

  /// No description provided for @beatLinesShow.
  ///
  /// In ja, this message translates to:
  /// **'拍の線を表示'**
  String get beatLinesShow;

  /// No description provided for @timing.
  ///
  /// In ja, this message translates to:
  /// **'タイミング'**
  String get timing;

  /// No description provided for @custom.
  ///
  /// In ja, this message translates to:
  /// **'カスタム'**
  String get custom;

  /// No description provided for @autoMix.
  ///
  /// In ja, this message translates to:
  /// **'おまかせ'**
  String get autoMix;

  /// No description provided for @mixCurve.
  ///
  /// In ja, this message translates to:
  /// **'つなぎ方'**
  String get mixCurve;

  /// No description provided for @mixDrop.
  ///
  /// In ja, this message translates to:
  /// **'ドロップ'**
  String get mixDrop;

  /// No description provided for @mixEntry.
  ///
  /// In ja, this message translates to:
  /// **'出入り口'**
  String get mixEntry;

  /// No description provided for @beatMatch.
  ///
  /// In ja, this message translates to:
  /// **'拍合わせ'**
  String get beatMatch;

  /// No description provided for @mixSwap.
  ///
  /// In ja, this message translates to:
  /// **'入れ替え'**
  String get mixSwap;

  /// No description provided for @listBeatLines.
  ///
  /// In ja, this message translates to:
  /// **'一覧の線'**
  String get listBeatLines;

  /// No description provided for @volumeLines.
  ///
  /// In ja, this message translates to:
  /// **'音量の線'**
  String get volumeLines;

  /// No description provided for @mixGroupTransition.
  ///
  /// In ja, this message translates to:
  /// **'つなぎ'**
  String get mixGroupTransition;

  /// No description provided for @tempo.
  ///
  /// In ja, this message translates to:
  /// **'テンポ'**
  String get tempo;

  /// No description provided for @sfx.
  ///
  /// In ja, this message translates to:
  /// **'効果音'**
  String get sfx;

  /// No description provided for @beatLines.
  ///
  /// In ja, this message translates to:
  /// **'拍の線'**
  String get beatLines;

  /// No description provided for @off.
  ///
  /// In ja, this message translates to:
  /// **'オフ'**
  String get off;

  /// No description provided for @auto.
  ///
  /// In ja, this message translates to:
  /// **'自動'**
  String get auto;

  /// No description provided for @mixEffect.
  ///
  /// In ja, this message translates to:
  /// **'演出'**
  String get mixEffect;

  /// No description provided for @verseSaveRange.
  ///
  /// In ja, this message translates to:
  /// **'この範囲で覚える'**
  String get verseSaveRange;

  /// No description provided for @verseRangeManual.
  ///
  /// In ja, this message translates to:
  /// **'手で直した範囲'**
  String get verseRangeManual;

  /// No description provided for @verseAutoRange.
  ///
  /// In ja, this message translates to:
  /// **'自動で探す範囲'**
  String get verseAutoRange;

  /// No description provided for @verseRange.
  ///
  /// In ja, this message translates to:
  /// **'1番の範囲'**
  String get verseRange;

  /// No description provided for @backToAuto.
  ///
  /// In ja, this message translates to:
  /// **'自動に戻す'**
  String get backToAuto;

  /// No description provided for @resetDefault.
  ///
  /// In ja, this message translates to:
  /// **'既定に戻す'**
  String get resetDefault;

  /// No description provided for @currentPosition.
  ///
  /// In ja, this message translates to:
  /// **'今の位置'**
  String get currentPosition;

  /// No description provided for @verseEnding.
  ///
  /// In ja, this message translates to:
  /// **'終わり方'**
  String get verseEnding;

  /// No description provided for @minusOneSec.
  ///
  /// In ja, this message translates to:
  /// **'−1秒'**
  String get minusOneSec;

  /// No description provided for @plusOneSec.
  ///
  /// In ja, this message translates to:
  /// **'+1秒'**
  String get plusOneSec;

  /// No description provided for @close.
  ///
  /// In ja, this message translates to:
  /// **'閉じる'**
  String get close;

  /// No description provided for @controlsUnpin.
  ///
  /// In ja, this message translates to:
  /// **'コントロールの固定を外す'**
  String get controlsUnpin;

  /// No description provided for @controlsPin.
  ///
  /// In ja, this message translates to:
  /// **'コントロールを固定する'**
  String get controlsPin;

  /// No description provided for @flipHUndo.
  ///
  /// In ja, this message translates to:
  /// **'左右反転を戻す'**
  String get flipHUndo;

  /// No description provided for @flipVUndo.
  ///
  /// In ja, this message translates to:
  /// **'上下反転を戻す'**
  String get flipVUndo;

  /// No description provided for @loopOff.
  ///
  /// In ja, this message translates to:
  /// **'ループ OFF'**
  String get loopOff;

  /// No description provided for @fullscreenExit.
  ///
  /// In ja, this message translates to:
  /// **'全画面を解除'**
  String get fullscreenExit;

  /// No description provided for @repeatOff.
  ///
  /// In ja, this message translates to:
  /// **'リピートなし'**
  String get repeatOff;

  /// No description provided for @repeatAll.
  ///
  /// In ja, this message translates to:
  /// **'全曲リピート'**
  String get repeatAll;

  /// No description provided for @repeatOne.
  ///
  /// In ja, this message translates to:
  /// **'1曲リピート'**
  String get repeatOne;

  /// No description provided for @loopOn.
  ///
  /// In ja, this message translates to:
  /// **'ループ ON'**
  String get loopOn;

  /// No description provided for @listOpen.
  ///
  /// In ja, this message translates to:
  /// **'一覧を開く'**
  String get listOpen;

  /// No description provided for @shuffle.
  ///
  /// In ja, this message translates to:
  /// **'シャッフル'**
  String get shuffle;

  /// No description provided for @videoFitWidth.
  ///
  /// In ja, this message translates to:
  /// **'横幅に合わせる（上下に動かせます）'**
  String get videoFitWidth;

  /// No description provided for @videoFitWhole.
  ///
  /// In ja, this message translates to:
  /// **'全体を表示'**
  String get videoFitWhole;

  /// No description provided for @flipH.
  ///
  /// In ja, this message translates to:
  /// **'左右反転'**
  String get flipH;

  /// No description provided for @flipV.
  ///
  /// In ja, this message translates to:
  /// **'上下反転'**
  String get flipV;

  /// No description provided for @export.
  ///
  /// In ja, this message translates to:
  /// **'書き出し'**
  String get export;

  /// No description provided for @regionAddShort.
  ///
  /// In ja, this message translates to:
  /// **'区間追加'**
  String get regionAddShort;

  /// No description provided for @prevSong.
  ///
  /// In ja, this message translates to:
  /// **'前の曲'**
  String get prevSong;

  /// No description provided for @nextSong.
  ///
  /// In ja, this message translates to:
  /// **'次の曲'**
  String get nextSong;

  /// No description provided for @more.
  ///
  /// In ja, this message translates to:
  /// **'その他'**
  String get more;

  /// No description provided for @edit.
  ///
  /// In ja, this message translates to:
  /// **'編集'**
  String get edit;

  /// No description provided for @fineTune.
  ///
  /// In ja, this message translates to:
  /// **'微調整'**
  String get fineTune;

  /// No description provided for @jogSave.
  ///
  /// In ja, this message translates to:
  /// **'合わせた分をこの曲に保存'**
  String get jogSave;

  /// No description provided for @rangeWider.
  ///
  /// In ja, this message translates to:
  /// **'範囲を広げる'**
  String get rangeWider;

  /// No description provided for @rangeNarrower.
  ///
  /// In ja, this message translates to:
  /// **'範囲を狭める'**
  String get rangeNarrower;

  /// No description provided for @recenter.
  ///
  /// In ja, this message translates to:
  /// **'真ん中に戻す'**
  String get recenter;

  /// No description provided for @nextTitle.
  ///
  /// In ja, this message translates to:
  /// **'次: {title}'**
  String nextTitle(String title);

  /// No description provided for @next.
  ///
  /// In ja, this message translates to:
  /// **'次'**
  String get next;

  /// No description provided for @toAOrStart.
  ///
  /// In ja, this message translates to:
  /// **'A / 先頭へ'**
  String get toAOrStart;

  /// No description provided for @setPointShort.
  ///
  /// In ja, this message translates to:
  /// **'今を{label}'**
  String setPointShort(String label);

  /// No description provided for @pause.
  ///
  /// In ja, this message translates to:
  /// **'一時停止'**
  String get pause;

  /// No description provided for @play.
  ///
  /// In ja, this message translates to:
  /// **'再生'**
  String get play;

  /// No description provided for @songsProgress.
  ///
  /// In ja, this message translates to:
  /// **'{done} / {total} 曲'**
  String songsProgress(int done, int total);

  /// No description provided for @unmute.
  ///
  /// In ja, this message translates to:
  /// **'ミュート解除'**
  String get unmute;

  /// No description provided for @volumeNormShort.
  ///
  /// In ja, this message translates to:
  /// **'音量正規化'**
  String get volumeNormShort;

  /// No description provided for @abRegions.
  ///
  /// In ja, this message translates to:
  /// **'AB区間'**
  String get abRegions;

  /// No description provided for @mute.
  ///
  /// In ja, this message translates to:
  /// **'ミュート'**
  String get mute;

  /// No description provided for @video.
  ///
  /// In ja, this message translates to:
  /// **'動画'**
  String get video;

  /// No description provided for @speed.
  ///
  /// In ja, this message translates to:
  /// **'速度'**
  String get speed;

  /// No description provided for @stoppedByErrors.
  ///
  /// In ja, this message translates to:
  /// **'連続でエラーが発生したため停止しました'**
  String get stoppedByErrors;

  /// No description provided for @skipToNext.
  ///
  /// In ja, this message translates to:
  /// **'次の曲へスキップ'**
  String get skipToNext;

  /// No description provided for @loadFailed.
  ///
  /// In ja, this message translates to:
  /// **'読み込み失敗'**
  String get loadFailed;

  /// No description provided for @retry.
  ///
  /// In ja, this message translates to:
  /// **'再試行'**
  String get retry;

  /// No description provided for @back.
  ///
  /// In ja, this message translates to:
  /// **'戻る'**
  String get back;

  /// No description provided for @regionSaveNeedAb.
  ///
  /// In ja, this message translates to:
  /// **'A と B を決めると区間として登録できます'**
  String get regionSaveNeedAb;

  /// No description provided for @regionSaveThis.
  ///
  /// In ja, this message translates to:
  /// **'この A–B を区間として登録'**
  String get regionSaveThis;

  /// No description provided for @editAbFinish.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間の編集を終える'**
  String get editAbFinish;

  /// No description provided for @verseOnlyTip.
  ///
  /// In ja, this message translates to:
  /// **'1番だけ（長押しで範囲）'**
  String get verseOnlyTip;

  /// No description provided for @tracksClose.
  ///
  /// In ja, this message translates to:
  /// **'トラックを閉じる'**
  String get tracksClose;

  /// No description provided for @tracksOpen.
  ///
  /// In ja, this message translates to:
  /// **'トラックを開く'**
  String get tracksOpen;

  /// No description provided for @tracks.
  ///
  /// In ja, this message translates to:
  /// **'トラック'**
  String get tracks;

  /// No description provided for @finish.
  ///
  /// In ja, this message translates to:
  /// **'終了'**
  String get finish;

  /// No description provided for @beatFixed.
  ///
  /// In ja, this message translates to:
  /// **'この曲の拍を直しました'**
  String get beatFixed;

  /// No description provided for @deckClose.
  ///
  /// In ja, this message translates to:
  /// **'デッキを閉じる'**
  String get deckClose;

  /// No description provided for @deckOpen.
  ///
  /// In ja, this message translates to:
  /// **'デッキを出す'**
  String get deckOpen;

  /// No description provided for @msEarlier.
  ///
  /// In ja, this message translates to:
  /// **'{ms}ms 早く'**
  String msEarlier(int ms);

  /// No description provided for @msLater.
  ///
  /// In ja, this message translates to:
  /// **'{ms}ms 遅く'**
  String msLater(int ms);

  /// No description provided for @exportRegion.
  ///
  /// In ja, this message translates to:
  /// **'区間を書き出し'**
  String get exportRegion;

  /// No description provided for @exportWhole.
  ///
  /// In ja, this message translates to:
  /// **'全体を書き出し'**
  String get exportWhole;

  /// No description provided for @headphones.
  ///
  /// In ja, this message translates to:
  /// **'ヘッドホン'**
  String get headphones;

  /// No description provided for @speaker.
  ///
  /// In ja, this message translates to:
  /// **'スピーカー'**
  String get speaker;

  /// No description provided for @loopGap.
  ///
  /// In ja, this message translates to:
  /// **'ループの間'**
  String get loopGap;

  /// No description provided for @practice.
  ///
  /// In ja, this message translates to:
  /// **'練習'**
  String get practice;

  /// No description provided for @audioOutput.
  ///
  /// In ja, this message translates to:
  /// **'出力'**
  String get audioOutput;

  /// No description provided for @practiceRate.
  ///
  /// In ja, this message translates to:
  /// **'練習 {rate}'**
  String practiceRate(String rate);

  /// No description provided for @seekForwardTip.
  ///
  /// In ja, this message translates to:
  /// **'{sec}秒進める（長押しで秒数）'**
  String seekForwardTip(int sec);

  /// No description provided for @seekBackTip.
  ///
  /// In ja, this message translates to:
  /// **'{sec}秒戻す（長押しで秒数）'**
  String seekBackTip(int sec);

  /// No description provided for @editAbRevert.
  ///
  /// In ja, this message translates to:
  /// **'元に戻す（編集を始めたときの A・B）'**
  String get editAbRevert;

  /// No description provided for @editAbSaveFinish.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間を保存して編集を終える'**
  String get editAbSaveFinish;

  /// No description provided for @regionsClose.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間の一覧を閉じる'**
  String get regionsClose;

  /// No description provided for @regionsOpen.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間の一覧を開く'**
  String get regionsOpen;

  /// No description provided for @saveAndFinish.
  ///
  /// In ja, this message translates to:
  /// **'保存して終了'**
  String get saveAndFinish;

  /// No description provided for @practiceEnd.
  ///
  /// In ja, this message translates to:
  /// **'練習を終える'**
  String get practiceEnd;

  /// No description provided for @toA.
  ///
  /// In ja, this message translates to:
  /// **'A へ'**
  String get toA;

  /// No description provided for @toStart.
  ///
  /// In ja, this message translates to:
  /// **'先頭へ'**
  String get toStart;

  /// No description provided for @subtitleSub.
  ///
  /// In ja, this message translates to:
  /// **'サブ（小さく表示）'**
  String get subtitleSub;

  /// No description provided for @subtitleLanguage.
  ///
  /// In ja, this message translates to:
  /// **'字幕の言語'**
  String get subtitleLanguage;

  /// No description provided for @subtitleMain.
  ///
  /// In ja, this message translates to:
  /// **'メイン'**
  String get subtitleMain;

  /// No description provided for @none.
  ///
  /// In ja, this message translates to:
  /// **'なし'**
  String get none;

  /// No description provided for @subtitleTip.
  ///
  /// In ja, this message translates to:
  /// **'字幕: {name}（タップで切替、長押しで言語）'**
  String subtitleTip(String name);

  /// No description provided for @subtitleKaraoke.
  ///
  /// In ja, this message translates to:
  /// **'カラオケ'**
  String get subtitleKaraoke;

  /// No description provided for @subtitleLyrics.
  ///
  /// In ja, this message translates to:
  /// **'歌詞'**
  String get subtitleLyrics;

  /// No description provided for @songCount.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲'**
  String songCount(int count);

  /// No description provided for @videoEmpty.
  ///
  /// In ja, this message translates to:
  /// **'動画を読み込んでください'**
  String get videoEmpty;

  /// No description provided for @fullscreen.
  ///
  /// In ja, this message translates to:
  /// **'全画面'**
  String get fullscreen;

  /// No description provided for @countInBeats.
  ///
  /// In ja, this message translates to:
  /// **'カウントイン: {count} 拍'**
  String countInBeats(int count);

  /// No description provided for @countInTitle.
  ///
  /// In ja, this message translates to:
  /// **'カウントイン（見本なしの段階）'**
  String get countInTitle;

  /// No description provided for @stageAudioHint.
  ///
  /// In ja, this message translates to:
  /// **'映像を隠して、音だけ聞く'**
  String get stageAudioHint;

  /// No description provided for @soloCue.
  ///
  /// In ja, this message translates to:
  /// **'何も見ず、聞かずに弾く'**
  String get soloCue;

  /// No description provided for @countInOff.
  ///
  /// In ja, this message translates to:
  /// **'カウントイン: なし'**
  String get countInOff;

  /// No description provided for @practiceResetAll.
  ///
  /// In ja, this message translates to:
  /// **'全部の区間をやり直す'**
  String get practiceResetAll;

  /// No description provided for @practiceResetOne.
  ///
  /// In ja, this message translates to:
  /// **'この区間をやり直す'**
  String get practiceResetOne;

  /// No description provided for @audioOnlyCue.
  ///
  /// In ja, this message translates to:
  /// **'音だけを聞いて弾く'**
  String get audioOnlyCue;

  /// No description provided for @clickOn.
  ///
  /// In ja, this message translates to:
  /// **'クリック: オン'**
  String get clickOn;

  /// No description provided for @clickOff.
  ///
  /// In ja, this message translates to:
  /// **'クリック: オフ'**
  String get clickOff;

  /// No description provided for @stageModelHint.
  ///
  /// In ja, this message translates to:
  /// **'映像も音も出す'**
  String get stageModelHint;

  /// No description provided for @stageSoloHint.
  ///
  /// In ja, this message translates to:
  /// **'映像も音も消す'**
  String get stageSoloHint;

  /// No description provided for @practiceMenu.
  ///
  /// In ja, this message translates to:
  /// **'練習のメニュー'**
  String get practiceMenu;

  /// No description provided for @videoHidden.
  ///
  /// In ja, this message translates to:
  /// **'動画は非表示'**
  String get videoHidden;

  /// No description provided for @beatsCountSpaced.
  ///
  /// In ja, this message translates to:
  /// **'{count} 拍'**
  String beatsCountSpaced(int count);

  /// No description provided for @undoVerb.
  ///
  /// In ja, this message translates to:
  /// **'取り消す'**
  String get undoVerb;

  /// No description provided for @miss.
  ///
  /// In ja, this message translates to:
  /// **'ミス'**
  String get miss;

  /// No description provided for @stage.
  ///
  /// In ja, this message translates to:
  /// **'段階'**
  String get stage;

  /// No description provided for @bandSwapNone.
  ///
  /// In ja, this message translates to:
  /// **'なし'**
  String get bandSwapNone;

  /// No description provided for @bandSwapBass.
  ///
  /// In ja, this message translates to:
  /// **'低音'**
  String get bandSwapBass;

  /// No description provided for @bandSwapThree.
  ///
  /// In ja, this message translates to:
  /// **'高・中・低'**
  String get bandSwapThree;

  /// No description provided for @mixLevelGentle.
  ///
  /// In ja, this message translates to:
  /// **'控えめ'**
  String get mixLevelGentle;

  /// No description provided for @mixLevelNormal.
  ///
  /// In ja, this message translates to:
  /// **'普通'**
  String get mixLevelNormal;

  /// No description provided for @mixLevelPro.
  ///
  /// In ja, this message translates to:
  /// **'ガチ'**
  String get mixLevelPro;

  /// No description provided for @curveEqualPower.
  ///
  /// In ja, this message translates to:
  /// **'等パワー'**
  String get curveEqualPower;

  /// No description provided for @curveNextFirst.
  ///
  /// In ja, this message translates to:
  /// **'次曲先行'**
  String get curveNextFirst;

  /// No description provided for @curveLinear.
  ///
  /// In ja, this message translates to:
  /// **'直線'**
  String get curveLinear;

  /// No description provided for @curveCut.
  ///
  /// In ja, this message translates to:
  /// **'カット'**
  String get curveCut;

  /// No description provided for @curveMelt.
  ///
  /// In ja, this message translates to:
  /// **'溶かす'**
  String get curveMelt;

  /// No description provided for @verseEndingOverlap.
  ///
  /// In ja, this message translates to:
  /// **'重ねる'**
  String get verseEndingOverlap;

  /// No description provided for @verseEndingEcho.
  ///
  /// In ja, this message translates to:
  /// **'エコー'**
  String get verseEndingEcho;

  /// No description provided for @verseEndingReverb.
  ///
  /// In ja, this message translates to:
  /// **'残響'**
  String get verseEndingReverb;

  /// No description provided for @effectNone.
  ///
  /// In ja, this message translates to:
  /// **'なし'**
  String get effectNone;

  /// No description provided for @effectFilterSweep.
  ///
  /// In ja, this message translates to:
  /// **'フィルタースイープ'**
  String get effectFilterSweep;

  /// No description provided for @effectFilterIn.
  ///
  /// In ja, this message translates to:
  /// **'フィルターイン'**
  String get effectFilterIn;

  /// No description provided for @effectEchoTail.
  ///
  /// In ja, this message translates to:
  /// **'エコーアウト'**
  String get effectEchoTail;

  /// No description provided for @effectReverbTail.
  ///
  /// In ja, this message translates to:
  /// **'残響で消す'**
  String get effectReverbTail;

  /// No description provided for @effectReverseCymbal.
  ///
  /// In ja, this message translates to:
  /// **'リバースシンバル'**
  String get effectReverseCymbal;

  /// No description provided for @effectCrash.
  ///
  /// In ja, this message translates to:
  /// **'クラッシュ'**
  String get effectCrash;

  /// No description provided for @effectRiser.
  ///
  /// In ja, this message translates to:
  /// **'ライザー'**
  String get effectRiser;

  /// No description provided for @effectRiserImpact.
  ///
  /// In ja, this message translates to:
  /// **'ライザー＋インパクト'**
  String get effectRiserImpact;

  /// No description provided for @effectImpact.
  ///
  /// In ja, this message translates to:
  /// **'インパクト'**
  String get effectImpact;

  /// No description provided for @effectBrake.
  ///
  /// In ja, this message translates to:
  /// **'ブレーキ'**
  String get effectBrake;

  /// No description provided for @effectSpinback.
  ///
  /// In ja, this message translates to:
  /// **'スピンバック'**
  String get effectSpinback;

  /// No description provided for @effectLoopRoll.
  ///
  /// In ja, this message translates to:
  /// **'ループロール'**
  String get effectLoopRoll;

  /// No description provided for @effectShortNone.
  ///
  /// In ja, this message translates to:
  /// **'なし'**
  String get effectShortNone;

  /// No description provided for @effectShortFilterSweep.
  ///
  /// In ja, this message translates to:
  /// **'スイープ'**
  String get effectShortFilterSweep;

  /// No description provided for @effectShortFilterIn.
  ///
  /// In ja, this message translates to:
  /// **'フィルタ入'**
  String get effectShortFilterIn;

  /// No description provided for @effectShortEchoTail.
  ///
  /// In ja, this message translates to:
  /// **'エコー'**
  String get effectShortEchoTail;

  /// No description provided for @effectShortReverbTail.
  ///
  /// In ja, this message translates to:
  /// **'残響'**
  String get effectShortReverbTail;

  /// No description provided for @effectShortReverseCymbal.
  ///
  /// In ja, this message translates to:
  /// **'逆シンバル'**
  String get effectShortReverseCymbal;

  /// No description provided for @effectShortCrash.
  ///
  /// In ja, this message translates to:
  /// **'クラッシュ'**
  String get effectShortCrash;

  /// No description provided for @effectShortRiser.
  ///
  /// In ja, this message translates to:
  /// **'ライザー'**
  String get effectShortRiser;

  /// No description provided for @effectShortRiserImpact.
  ///
  /// In ja, this message translates to:
  /// **'ライザー＋'**
  String get effectShortRiserImpact;

  /// No description provided for @effectShortImpact.
  ///
  /// In ja, this message translates to:
  /// **'インパクト'**
  String get effectShortImpact;

  /// No description provided for @effectShortBrake.
  ///
  /// In ja, this message translates to:
  /// **'ブレーキ'**
  String get effectShortBrake;

  /// No description provided for @effectShortSpinback.
  ///
  /// In ja, this message translates to:
  /// **'逆回転'**
  String get effectShortSpinback;

  /// No description provided for @effectShortLoopRoll.
  ///
  /// In ja, this message translates to:
  /// **'ロール'**
  String get effectShortLoopRoll;

  /// No description provided for @sortUpdated.
  ///
  /// In ja, this message translates to:
  /// **'更新日'**
  String get sortUpdated;

  /// No description provided for @sortCreated.
  ///
  /// In ja, this message translates to:
  /// **'作成日'**
  String get sortCreated;

  /// No description provided for @sortTitle.
  ///
  /// In ja, this message translates to:
  /// **'タイトル'**
  String get sortTitle;

  /// No description provided for @sortPlayCount.
  ///
  /// In ja, this message translates to:
  /// **'再生回数'**
  String get sortPlayCount;

  /// No description provided for @qualityStandard.
  ///
  /// In ja, this message translates to:
  /// **'標準 96kbps'**
  String get qualityStandard;

  /// No description provided for @qualityMissing.
  ///
  /// In ja, this message translates to:
  /// **'音声を取得できません'**
  String get qualityMissing;

  /// No description provided for @qualityOffline.
  ///
  /// In ja, this message translates to:
  /// **'オフライン'**
  String get qualityOffline;

  /// No description provided for @qualityLocal.
  ///
  /// In ja, this message translates to:
  /// **'ローカル'**
  String get qualityLocal;

  /// No description provided for @qualityHq.
  ///
  /// In ja, this message translates to:
  /// **'高音質 {detail}'**
  String qualityHq(String detail);

  /// No description provided for @audioOnly.
  ///
  /// In ja, this message translates to:
  /// **'音声専用'**
  String get audioOnly;

  /// No description provided for @regionDefaultName.
  ///
  /// In ja, this message translates to:
  /// **'区間 {n}'**
  String regionDefaultName(int n);

  /// No description provided for @chapterDefaultName.
  ///
  /// In ja, this message translates to:
  /// **'チャプター {n}'**
  String chapterDefaultName(int n);

  /// No description provided for @barName.
  ///
  /// In ja, this message translates to:
  /// **'{n}小節'**
  String barName(int n);

  /// No description provided for @barRangeName.
  ///
  /// In ja, this message translates to:
  /// **'{from}-{to}小節'**
  String barRangeName(int from, int to);

  /// No description provided for @tempoUnsteady.
  ///
  /// In ja, this message translates to:
  /// **'テンポ不定'**
  String get tempoUnsteady;

  /// No description provided for @charCount.
  ///
  /// In ja, this message translates to:
  /// **'{n} / {max} 文字'**
  String charCount(int n, int max);

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In ja, this message translates to:
  /// **'削除確認'**
  String get deleteConfirmTitle;

  /// No description provided for @errNetwork.
  ///
  /// In ja, this message translates to:
  /// **'ネットワークに接続できません'**
  String get errNetwork;

  /// No description provided for @errTimeout.
  ///
  /// In ja, this message translates to:
  /// **'時間内に応答がありませんでした（通信が遅いか、相手が混んでいます）'**
  String get errTimeout;

  /// No description provided for @errPurchase.
  ///
  /// In ja, this message translates to:
  /// **'購入が必要な動画です'**
  String get errPurchase;

  /// No description provided for @errNotFound.
  ///
  /// In ja, this message translates to:
  /// **'動画が見つかりません（非公開・削除・限定公開の可能性）'**
  String get errNotFound;

  /// No description provided for @errRateLimit.
  ///
  /// In ja, this message translates to:
  /// **'YouTube へのアクセスが多すぎます。少し待ってからやり直してください'**
  String get errRateLimit;

  /// No description provided for @errTransient.
  ///
  /// In ja, this message translates to:
  /// **'YouTube が一時的に応答しませんでした。やり直してください'**
  String get errTransient;

  /// No description provided for @errFile.
  ///
  /// In ja, this message translates to:
  /// **'ファイルを読み書きできません'**
  String get errFile;

  /// No description provided for @errFormat.
  ///
  /// In ja, this message translates to:
  /// **'データの形式が読めません'**
  String get errFormat;

  /// No description provided for @errUnknown.
  ///
  /// In ja, this message translates to:
  /// **'不明なエラー'**
  String get errUnknown;

  /// No description provided for @errAge.
  ///
  /// In ja, this message translates to:
  /// **'年齢制限のある動画です。YouTube にログインしないと再生できないため、このアプリでは開けません'**
  String get errAge;

  /// No description provided for @errBot.
  ///
  /// In ja, this message translates to:
  /// **'YouTube にボットと判定されました。少し時間をおいてやり直してください'**
  String get errBot;

  /// No description provided for @errMembers.
  ///
  /// In ja, this message translates to:
  /// **'チャンネルのメンバー限定の動画です'**
  String get errMembers;

  /// No description provided for @errRegion.
  ///
  /// In ja, this message translates to:
  /// **'この地域では再生できない動画です（地域制限）'**
  String get errRegion;

  /// No description provided for @errPrivate.
  ///
  /// In ja, this message translates to:
  /// **'非公開の動画です'**
  String get errPrivate;

  /// No description provided for @errLive.
  ///
  /// In ja, this message translates to:
  /// **'ライブ配信中・配信前の動画は再生できません'**
  String get errLive;

  /// No description provided for @errRemoved.
  ///
  /// In ja, this message translates to:
  /// **'削除された動画です'**
  String get errRemoved;

  /// No description provided for @errUnplayable.
  ///
  /// In ja, this message translates to:
  /// **'再生できない動画です'**
  String get errUnplayable;

  /// No description provided for @errUnplayableReason.
  ///
  /// In ja, this message translates to:
  /// **'再生できない動画です（YouTube: {reason}）'**
  String errUnplayableReason(String reason);

  /// No description provided for @analysisDone.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲を解析しました'**
  String analysisDone(int count);

  /// No description provided for @withNote.
  ///
  /// In ja, this message translates to:
  /// **'{text}（{note}）'**
  String withNote(String text, String note);

  /// No description provided for @listSeparator.
  ///
  /// In ja, this message translates to:
  /// **'、'**
  String get listSeparator;

  /// No description provided for @loudnessDone.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲の音量を測りました'**
  String loudnessDone(int count);

  /// No description provided for @loudnessFailed.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲は測れず'**
  String loudnessFailed(int count);

  /// No description provided for @fetchRateLimited.
  ///
  /// In ja, this message translates to:
  /// **'レート制限。しばらく待ってからリトライしてください'**
  String get fetchRateLimited;

  /// No description provided for @analysisSkipped.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲は {min} 分以上なので省略'**
  String analysisSkipped(int count, int min);

  /// No description provided for @analysisFailed.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲は取得できず'**
  String analysisFailed(int count);

  /// No description provided for @stopped.
  ///
  /// In ja, this message translates to:
  /// **'中止'**
  String get stopped;

  /// No description provided for @minSecShort.
  ///
  /// In ja, this message translates to:
  /// **'{m}分{s}秒'**
  String minSecShort(int m, int s);

  /// No description provided for @sfxLow.
  ///
  /// In ja, this message translates to:
  /// **'控えめ'**
  String get sfxLow;

  /// No description provided for @sfxNormal.
  ///
  /// In ja, this message translates to:
  /// **'ふつう'**
  String get sfxNormal;

  /// No description provided for @sfxHigh.
  ///
  /// In ja, this message translates to:
  /// **'大きめ'**
  String get sfxHigh;

  /// No description provided for @secShort.
  ///
  /// In ja, this message translates to:
  /// **'{s}秒'**
  String secShort(int s);

  /// No description provided for @minShort.
  ///
  /// In ja, this message translates to:
  /// **'{m}分'**
  String minShort(int m);

  /// No description provided for @practiceRateDown.
  ///
  /// In ja, this message translates to:
  /// **'ミスが続いたので {from} → {to}'**
  String practiceRateDown(String from, String to);

  /// No description provided for @practiceRateUp.
  ///
  /// In ja, this message translates to:
  /// **'速度アップ {from} → {to}'**
  String practiceRateUp(String from, String to);

  /// No description provided for @practiceLeft.
  ///
  /// In ja, this message translates to:
  /// **'成功 あと {count} 回'**
  String practiceLeft(int count);

  /// No description provided for @practiceAtTarget.
  ///
  /// In ja, this message translates to:
  /// **'目標の速度で弾けています'**
  String get practiceAtTarget;

  /// No description provided for @stageWithModel.
  ///
  /// In ja, this message translates to:
  /// **'見本あり'**
  String get stageWithModel;

  /// No description provided for @stageAudioOnly.
  ///
  /// In ja, this message translates to:
  /// **'映像なし'**
  String get stageAudioOnly;

  /// No description provided for @stageSolo.
  ///
  /// In ja, this message translates to:
  /// **'見本なし'**
  String get stageSolo;

  /// No description provided for @thumbFailed.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件のサムネイルを取得できませんでした'**
  String thumbFailed(int count);

  /// No description provided for @thumbPaused.
  ///
  /// In ja, this message translates to:
  /// **'一時停止しました。設定の「データ」から再開できます'**
  String get thumbPaused;

  /// No description provided for @thumbPausedFailing.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルを続けて取得できないので一時停止しました'**
  String get thumbPausedFailing;

  /// No description provided for @thumbDone.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルを {count} 件取得しました'**
  String thumbDone(int count);

  /// No description provided for @thumbStartFailed.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルの取得を始められませんでした'**
  String get thumbStartFailed;

  /// No description provided for @copyOf.
  ///
  /// In ja, this message translates to:
  /// **'{title} (コピー)'**
  String copyOf(String title);

  /// No description provided for @regionsPill.
  ///
  /// In ja, this message translates to:
  /// **'区間'**
  String get regionsPill;

  /// No description provided for @range.
  ///
  /// In ja, this message translates to:
  /// **'{from}〜{to}'**
  String range(String from, String to);

  /// No description provided for @rangeMark.
  ///
  /// In ja, this message translates to:
  /// **'〜'**
  String get rangeMark;

  /// No description provided for @beatMatchShort.
  ///
  /// In ja, this message translates to:
  /// **'拍合わせ'**
  String get beatMatchShort;

  /// No description provided for @analysisDoneUnsteady.
  ///
  /// In ja, this message translates to:
  /// **'解析完了: テンポ不定（一定の拍がない曲）{key}'**
  String analysisDoneUnsteady(String key);

  /// No description provided for @analysisDoneWith.
  ///
  /// In ja, this message translates to:
  /// **'解析完了: {result}'**
  String analysisDoneWith(String result);

  /// No description provided for @offlineDeleteConfirm.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」のオフライン保存した動画と字幕を削除しますか？\n（曲の設定は残ります）'**
  String offlineDeleteConfirm(String title);

  /// No description provided for @sortedByMatch.
  ///
  /// In ja, this message translates to:
  /// **'相性順に並べ替えました'**
  String get sortedByMatch;

  /// No description provided for @sortedByMatchUnknown.
  ///
  /// In ja, this message translates to:
  /// **'相性順に並べ替えました（未解析の {count} 曲は末尾）'**
  String sortedByMatchUnknown(int count);

  /// No description provided for @quoted.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」'**
  String quoted(String name);

  /// No description provided for @song.
  ///
  /// In ja, this message translates to:
  /// **'曲'**
  String get song;

  /// No description provided for @playlist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリスト'**
  String get playlist;

  /// No description provided for @playlists.
  ///
  /// In ja, this message translates to:
  /// **'プレイリスト'**
  String get playlists;

  /// No description provided for @songs.
  ///
  /// In ja, this message translates to:
  /// **'曲'**
  String get songs;

  /// No description provided for @tags.
  ///
  /// In ja, this message translates to:
  /// **'タグ'**
  String get tags;

  /// No description provided for @removedFromPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'{what}をプレイリストから外しました'**
  String removedFromPlaylist(String what);

  /// No description provided for @viewLabel.
  ///
  /// In ja, this message translates to:
  /// **'表示: {name}'**
  String viewLabel(String name);

  /// No description provided for @songsSelected.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲を選択'**
  String songsSelected(int count);

  /// No description provided for @newPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'新しいプレイリスト'**
  String get newPlaylist;

  /// No description provided for @nameSeparator.
  ///
  /// In ja, this message translates to:
  /// **'・'**
  String get nameSeparator;

  /// No description provided for @playlistsCount.
  ///
  /// In ja, this message translates to:
  /// **'プレイリスト {count} 件'**
  String playlistsCount(int count);

  /// No description provided for @playlistsDeleteConfirm.
  ///
  /// In ja, this message translates to:
  /// **'{name}を削除しますか？（曲は残ります）'**
  String playlistsDeleteConfirm(String name);

  /// No description provided for @tagQuoted.
  ///
  /// In ja, this message translates to:
  /// **'タグ「{name}」'**
  String tagQuoted(String name);

  /// No description provided for @tagsCount.
  ///
  /// In ja, this message translates to:
  /// **'タグ {count} 件'**
  String tagsCount(int count);

  /// No description provided for @deleteConfirm.
  ///
  /// In ja, this message translates to:
  /// **'{name}を削除しますか？'**
  String deleteConfirm(String name);

  /// No description provided for @tagsDeleteUsedConfirm.
  ///
  /// In ja, this message translates to:
  /// **'{name}を削除しますか？\n{count} 曲からこのタグが外れます（曲は残ります）'**
  String tagsDeleteUsedConfirm(String name, int count);

  /// No description provided for @colorOf.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」の色'**
  String colorOf(String name);

  /// No description provided for @colorOfCount.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件の色'**
  String colorOfCount(int count);

  /// No description provided for @viewList.
  ///
  /// In ja, this message translates to:
  /// **'リスト'**
  String get viewList;

  /// No description provided for @viewGridLarge.
  ///
  /// In ja, this message translates to:
  /// **'グリッド大'**
  String get viewGridLarge;

  /// No description provided for @viewGridSmall.
  ///
  /// In ja, this message translates to:
  /// **'グリッド小'**
  String get viewGridSmall;

  /// No description provided for @viewListLarge.
  ///
  /// In ja, this message translates to:
  /// **'リスト大'**
  String get viewListLarge;

  /// No description provided for @viewListSmall.
  ///
  /// In ja, this message translates to:
  /// **'リスト小'**
  String get viewListSmall;

  /// No description provided for @etaHours.
  ///
  /// In ja, this message translates to:
  /// **'約{h}時間{m}分'**
  String etaHours(int h, int m);

  /// No description provided for @etaMinutes.
  ///
  /// In ja, this message translates to:
  /// **'約{m}分'**
  String etaMinutes(int m);

  /// No description provided for @etaUnderMinute.
  ///
  /// In ja, this message translates to:
  /// **'1分未満'**
  String get etaUnderMinute;

  /// No description provided for @remaining.
  ///
  /// In ja, this message translates to:
  /// **'残り {time}'**
  String remaining(String time);

  /// No description provided for @baseLabel.
  ///
  /// In ja, this message translates to:
  /// **'基準'**
  String get baseLabel;

  /// No description provided for @search.
  ///
  /// In ja, this message translates to:
  /// **'検索'**
  String get search;

  /// No description provided for @invalidShareUrl.
  ///
  /// In ja, this message translates to:
  /// **'無効な共有URLです'**
  String get invalidShareUrl;

  /// No description provided for @analyzeTooLong.
  ///
  /// In ja, this message translates to:
  /// **'{min} 分以上の曲は解析しません。タップして手入力できます'**
  String analyzeTooLong(int min);

  /// No description provided for @analyzeNotMusic.
  ///
  /// In ja, this message translates to:
  /// **'曲ではないと判定しました（拍が見つかりません）。タップして手入力できます'**
  String get analyzeNotMusic;

  /// No description provided for @analyzeNotDetected.
  ///
  /// In ja, this message translates to:
  /// **'テンポ/キーを検出できませんでした。タップして手入力できます'**
  String get analyzeNotDetected;

  /// No description provided for @unplayableSkipped.
  ///
  /// In ja, this message translates to:
  /// **'再生できない動画（プレイリストでは飛ばします）'**
  String get unplayableSkipped;

  /// No description provided for @analyzeAfterThumb.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルの取得が終わってから解析してください'**
  String get analyzeAfterThumb;

  /// No description provided for @deleteTitleConfirm.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」を削除しますか？'**
  String deleteTitleConfirm(String title);

  /// No description provided for @abTimeOf.
  ///
  /// In ja, this message translates to:
  /// **'{name} の AB 時間'**
  String abTimeOf(String name);

  /// No description provided for @playCountPlays.
  ///
  /// In ja, this message translates to:
  /// **'{count} 回再生'**
  String playCountPlays(int count);

  /// No description provided for @tagRemoved.
  ///
  /// In ja, this message translates to:
  /// **'タグ「{name}」を外しました'**
  String tagRemoved(String name);

  /// No description provided for @exportRegionHint.
  ///
  /// In ja, this message translates to:
  /// **'この区間を音声 / 動画で端末に書き出す'**
  String get exportRegionHint;

  /// No description provided for @addedTo.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」に追加しました'**
  String addedTo(String name);

  /// No description provided for @saveOf.
  ///
  /// In ja, this message translates to:
  /// **'{name} を保存'**
  String saveOf(String name);

  /// No description provided for @analyzeFailed.
  ///
  /// In ja, this message translates to:
  /// **'テンポ/キーを解析できませんでした'**
  String get analyzeFailed;

  /// No description provided for @createdAndAdded.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」を作って追加しました'**
  String createdAndAdded(String name);

  /// No description provided for @needBothAb.
  ///
  /// In ja, this message translates to:
  /// **'A・B両方の地点を設定してください'**
  String get needBothAb;

  /// No description provided for @thumbGetFailed.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルを取得できませんでした'**
  String get thumbGetFailed;

  /// No description provided for @analyzingInBulk.
  ///
  /// In ja, this message translates to:
  /// **'まとめて解析でこの曲を解析中です'**
  String get analyzingInBulk;

  /// No description provided for @savedTapToDelete.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内に保存済み。タップで削除'**
  String get savedTapToDelete;

  /// No description provided for @urlCopyTip.
  ///
  /// In ja, this message translates to:
  /// **'URL をコピー（長押しで開く）'**
  String get urlCopyTip;

  /// No description provided for @discardMessage.
  ///
  /// In ja, this message translates to:
  /// **'保存していない変更があります。'**
  String get discardMessage;

  /// No description provided for @addToNewPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'新しいプレイリストを作って追加'**
  String get addToNewPlaylist;

  /// No description provided for @offlineDeleted.
  ///
  /// In ja, this message translates to:
  /// **'オフラインデータを削除しました'**
  String get offlineDeleted;

  /// No description provided for @playlistsEmpty.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストがありません'**
  String get playlistsEmpty;

  /// No description provided for @offlineDelete.
  ///
  /// In ja, this message translates to:
  /// **'オフラインデータを削除'**
  String get offlineDelete;

  /// No description provided for @urlCopied.
  ///
  /// In ja, this message translates to:
  /// **'URLをコピーしました'**
  String get urlCopied;

  /// No description provided for @dataNotFound.
  ///
  /// In ja, this message translates to:
  /// **'データが見つかりません'**
  String get dataNotFound;

  /// No description provided for @discardTitle.
  ///
  /// In ja, this message translates to:
  /// **'変更を破棄しますか？'**
  String get discardTitle;

  /// No description provided for @removeInAppSave.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内の保存を削除'**
  String get removeInAppSave;

  /// No description provided for @addToPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストに追加'**
  String get addToPlaylist;

  /// No description provided for @thumbGet.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルを取得'**
  String get thumbGet;

  /// No description provided for @editAbTime.
  ///
  /// In ja, this message translates to:
  /// **'AB 時間を編集'**
  String get editAbTime;

  /// No description provided for @similarSongs.
  ///
  /// In ja, this message translates to:
  /// **'つなぎやすい曲'**
  String get similarSongs;

  /// No description provided for @playlistName.
  ///
  /// In ja, this message translates to:
  /// **'プレイリスト名'**
  String get playlistName;

  /// No description provided for @saveExport.
  ///
  /// In ja, this message translates to:
  /// **'保存・書き出し'**
  String get saveExport;

  /// No description provided for @plusTag.
  ///
  /// In ja, this message translates to:
  /// **'+ タグを追加'**
  String get plusTag;

  /// No description provided for @tryAgain.
  ///
  /// In ja, this message translates to:
  /// **'もう一度試す'**
  String get tryAgain;

  /// No description provided for @duplicated.
  ///
  /// In ja, this message translates to:
  /// **'複製しました'**
  String get duplicated;

  /// No description provided for @memoHint.
  ///
  /// In ja, this message translates to:
  /// **'練習メモなど'**
  String get memoHint;

  /// No description provided for @notDetected.
  ///
  /// In ja, this message translates to:
  /// **'検出できず'**
  String get notDetected;

  /// No description provided for @notMusic.
  ///
  /// In ja, this message translates to:
  /// **'曲ではない'**
  String get notMusic;

  /// No description provided for @analyzing.
  ///
  /// In ja, this message translates to:
  /// **'解析中…'**
  String get analyzing;

  /// No description provided for @revert.
  ///
  /// In ja, this message translates to:
  /// **'元に戻す'**
  String get revert;

  /// No description provided for @plusAdd.
  ///
  /// In ja, this message translates to:
  /// **'+ 追加'**
  String get plusAdd;

  /// No description provided for @notAnalyzed.
  ///
  /// In ja, this message translates to:
  /// **'未解析'**
  String get notAnalyzed;

  /// No description provided for @discard.
  ///
  /// In ja, this message translates to:
  /// **'破棄'**
  String get discard;

  /// No description provided for @create.
  ///
  /// In ja, this message translates to:
  /// **'作成'**
  String get create;

  /// No description provided for @details.
  ///
  /// In ja, this message translates to:
  /// **'詳細'**
  String get details;

  /// No description provided for @duplicate.
  ///
  /// In ja, this message translates to:
  /// **'複製'**
  String get duplicate;

  /// No description provided for @memo.
  ///
  /// In ja, this message translates to:
  /// **'メモ'**
  String get memo;

  /// No description provided for @addedCountTo.
  ///
  /// In ja, this message translates to:
  /// **'{count}件を「{name}」に追加しました'**
  String addedCountTo(int count, String name);

  /// No description provided for @addToPlaylistCount.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストに追加（{count}件）'**
  String addToPlaylistCount(int count);

  /// No description provided for @unplayableWith.
  ///
  /// In ja, this message translates to:
  /// **'再生できない（{reason}）'**
  String unplayableWith(String reason);

  /// No description provided for @othersCount.
  ///
  /// In ja, this message translates to:
  /// **'他{count}件'**
  String othersCount(int count);

  /// No description provided for @playCountShort.
  ///
  /// In ja, this message translates to:
  /// **'{count}回'**
  String playCountShort(int count);

  /// No description provided for @regionsCount.
  ///
  /// In ja, this message translates to:
  /// **'区間 {count}'**
  String regionsCount(int count);

  /// No description provided for @fetchFailedTap.
  ///
  /// In ja, this message translates to:
  /// **'取得失敗（タップで操作）'**
  String get fetchFailedTap;

  /// No description provided for @fetchingData.
  ///
  /// In ja, this message translates to:
  /// **'データ取得中...'**
  String get fetchingData;

  /// No description provided for @fetchingInfo.
  ///
  /// In ja, this message translates to:
  /// **'情報を取得中...'**
  String get fetchingInfo;

  /// No description provided for @fetching.
  ///
  /// In ja, this message translates to:
  /// **'取得中...'**
  String get fetching;

  /// No description provided for @fetchFailed.
  ///
  /// In ja, this message translates to:
  /// **'取得失敗'**
  String get fetchFailed;

  /// No description provided for @tag.
  ///
  /// In ja, this message translates to:
  /// **'タグ'**
  String get tag;

  /// No description provided for @songCountDup.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲 · {dup} 曲は登録済み'**
  String songCountDup(int count, int dup);

  /// No description provided for @importMixFailed.
  ///
  /// In ja, this message translates to:
  /// **'ミックスリストを取得できませんでした（YouTube 側の制限の可能性）'**
  String get importMixFailed;

  /// No description provided for @importFailed.
  ///
  /// In ja, this message translates to:
  /// **'取得に失敗しました: {error}'**
  String importFailed(String error);

  /// No description provided for @addSongs.
  ///
  /// In ja, this message translates to:
  /// **'追加（{count} 曲）'**
  String addSongs(int count);

  /// No description provided for @importNewOnly.
  ///
  /// In ja, this message translates to:
  /// **'新規のみ {count}'**
  String importNewOnly(int count);

  /// No description provided for @loadingCount.
  ///
  /// In ja, this message translates to:
  /// **'読み込み中… {count} 曲'**
  String loadingCount(int count);

  /// No description provided for @importAll.
  ///
  /// In ja, this message translates to:
  /// **'すべて {count}'**
  String importAll(int count);

  /// No description provided for @importEmpty.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストに動画がありません'**
  String get importEmpty;

  /// No description provided for @importPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストを追加'**
  String get importPlaylist;

  /// No description provided for @importWhole.
  ///
  /// In ja, this message translates to:
  /// **'プレイリスト全体'**
  String get importWhole;

  /// No description provided for @loading.
  ///
  /// In ja, this message translates to:
  /// **'読み込み中…'**
  String get loading;

  /// No description provided for @importWhat.
  ///
  /// In ja, this message translates to:
  /// **'追加するもの'**
  String get importWhat;

  /// No description provided for @importVideoOnly.
  ///
  /// In ja, this message translates to:
  /// **'この動画だけ'**
  String get importVideoOnly;

  /// No description provided for @otherTag.
  ///
  /// In ja, this message translates to:
  /// **'ほかのタグ…'**
  String get otherTag;

  /// No description provided for @importSongs.
  ///
  /// In ja, this message translates to:
  /// **'追加する曲'**
  String get importSongs;

  /// No description provided for @pickTag.
  ///
  /// In ja, this message translates to:
  /// **'タグを選ぶ'**
  String get pickTag;

  /// No description provided for @pickSongs.
  ///
  /// In ja, this message translates to:
  /// **'曲を選ぶ'**
  String get pickSongs;

  /// No description provided for @noTag.
  ///
  /// In ja, this message translates to:
  /// **'付けない'**
  String get noTag;

  /// No description provided for @pickEllipsis.
  ///
  /// In ja, this message translates to:
  /// **'選ぶ…'**
  String get pickEllipsis;

  /// No description provided for @duplicatedCount.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件を複製しました'**
  String duplicatedCount(int count);

  /// No description provided for @plusToCreate.
  ///
  /// In ja, this message translates to:
  /// **'＋ ボタンで新規作成'**
  String get plusToCreate;

  /// No description provided for @createPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストを作成'**
  String get createPlaylist;

  /// No description provided for @tagsEmpty.
  ///
  /// In ja, this message translates to:
  /// **'タグがありません'**
  String get tagsEmpty;

  /// No description provided for @createFromTags.
  ///
  /// In ja, this message translates to:
  /// **'タグから作る'**
  String get createFromTags;

  /// No description provided for @createEmpty.
  ///
  /// In ja, this message translates to:
  /// **'空で作る'**
  String get createEmpty;

  /// No description provided for @selectedOf.
  ///
  /// In ja, this message translates to:
  /// **'{total}件中 {count}件選択'**
  String selectedOf(int total, int count);

  /// No description provided for @addCount.
  ///
  /// In ja, this message translates to:
  /// **'追加 ({count})'**
  String addCount(int count);

  /// No description provided for @selectAllLong.
  ///
  /// In ja, this message translates to:
  /// **'すべて選択'**
  String get selectAllLong;

  /// No description provided for @clearAll.
  ///
  /// In ja, this message translates to:
  /// **'すべて解除'**
  String get clearAll;

  /// No description provided for @alreadyAdded.
  ///
  /// In ja, this message translates to:
  /// **'登録済み'**
  String get alreadyAdded;

  /// No description provided for @tagFilter.
  ///
  /// In ja, this message translates to:
  /// **'タグフィルター'**
  String get tagFilter;

  /// No description provided for @filterByTag.
  ///
  /// In ja, this message translates to:
  /// **'タグで絞り込み'**
  String get filterByTag;

  /// No description provided for @untagged.
  ///
  /// In ja, this message translates to:
  /// **'未分類'**
  String get untagged;

  /// No description provided for @filterInclude.
  ///
  /// In ja, this message translates to:
  /// **'含む'**
  String get filterInclude;

  /// No description provided for @filterExclude.
  ///
  /// In ja, this message translates to:
  /// **'除外'**
  String get filterExclude;

  /// No description provided for @tagSelectHint.
  ///
  /// In ja, this message translates to:
  /// **'タップか長押しで選択。並べ替えは右上の ⇅ から'**
  String get tagSelectHint;

  /// No description provided for @tagOrderHint.
  ///
  /// In ja, this message translates to:
  /// **'上から並べた順に、曲のタグも並びます'**
  String get tagOrderHint;

  /// No description provided for @thumbAuto.
  ///
  /// In ja, this message translates to:
  /// **'自動に戻す（よく再生する曲）'**
  String get thumbAuto;

  /// No description provided for @plusToCreate2.
  ///
  /// In ja, this message translates to:
  /// **'＋ ボタンで作成'**
  String get plusToCreate2;

  /// No description provided for @pickThumb.
  ///
  /// In ja, this message translates to:
  /// **'サムネを選ぶ'**
  String get pickThumb;

  /// No description provided for @exampleArtist.
  ///
  /// In ja, this message translates to:
  /// **'アーティスト'**
  String get exampleArtist;

  /// No description provided for @createTag.
  ///
  /// In ja, this message translates to:
  /// **'タグを作成'**
  String get createTag;

  /// No description provided for @deleteTag.
  ///
  /// In ja, this message translates to:
  /// **'タグを削除'**
  String get deleteTag;

  /// No description provided for @renameTag.
  ///
  /// In ja, this message translates to:
  /// **'タグ名変更'**
  String get renameTag;

  /// No description provided for @changeColor.
  ///
  /// In ja, this message translates to:
  /// **'色を変更'**
  String get changeColor;

  /// No description provided for @exampleGenre.
  ///
  /// In ja, this message translates to:
  /// **'ジャンル'**
  String get exampleGenre;

  /// No description provided for @exampleAlbum.
  ///
  /// In ja, this message translates to:
  /// **'アルバム'**
  String get exampleAlbum;

  /// No description provided for @tagName.
  ///
  /// In ja, this message translates to:
  /// **'タグ名'**
  String get tagName;

  /// No description provided for @addedFrom.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」から{count}曲を追加しました'**
  String addedFrom(String title, int count);

  /// No description provided for @addedThumbs.
  ///
  /// In ja, this message translates to:
  /// **'{count}件追加しました（サムネイル取得中...）'**
  String addedThumbs(int count);

  /// No description provided for @urlHint.
  ///
  /// In ja, this message translates to:
  /// **'YouTube URL / 共有URL'**
  String get urlHint;

  /// No description provided for @addedFetching.
  ///
  /// In ja, this message translates to:
  /// **'追加しました（情報を取得中...）'**
  String get addedFetching;

  /// No description provided for @invalidYoutubeUrl.
  ///
  /// In ja, this message translates to:
  /// **'無効なYouTube URLです'**
  String get invalidYoutubeUrl;

  /// No description provided for @loadingFile.
  ///
  /// In ja, this message translates to:
  /// **'ファイルを読み込み中...'**
  String get loadingFile;

  /// No description provided for @pickLocalFile.
  ///
  /// In ja, this message translates to:
  /// **'ローカルファイルを選択'**
  String get pickLocalFile;

  /// No description provided for @files.
  ///
  /// In ja, this message translates to:
  /// **'ファイル'**
  String get files;

  /// No description provided for @or.
  ///
  /// In ja, this message translates to:
  /// **'または'**
  String get or;

  /// No description provided for @photos.
  ///
  /// In ja, this message translates to:
  /// **'写真'**
  String get photos;

  /// No description provided for @selectedCount.
  ///
  /// In ja, this message translates to:
  /// **'{count} 件選択'**
  String selectedCount(int count);

  /// No description provided for @deleteSelectedConfirm.
  ///
  /// In ja, this message translates to:
  /// **'選択した {count} 件を削除しますか？'**
  String deleteSelectedConfirm(int count);

  /// No description provided for @changeFilter.
  ///
  /// In ja, this message translates to:
  /// **'フィルターを変更してください'**
  String get changeFilter;

  /// No description provided for @infoFailed.
  ///
  /// In ja, this message translates to:
  /// **'情報を取得できませんでした'**
  String get infoFailed;

  /// No description provided for @noMatch.
  ///
  /// In ja, this message translates to:
  /// **'該当するデータがありません'**
  String get noMatch;

  /// No description provided for @stillFetching.
  ///
  /// In ja, this message translates to:
  /// **'データ取得中です...'**
  String get stillFetching;

  /// No description provided for @noData.
  ///
  /// In ja, this message translates to:
  /// **'データがありません'**
  String get noData;

  /// No description provided for @plusToAdd.
  ///
  /// In ja, this message translates to:
  /// **'＋ ボタンで追加'**
  String get plusToAdd;

  /// No description provided for @reorderDone.
  ///
  /// In ja, this message translates to:
  /// **'並べ替えを終える'**
  String get reorderDone;

  /// No description provided for @changeView.
  ///
  /// In ja, this message translates to:
  /// **'表示の切り替え'**
  String get changeView;

  /// No description provided for @toGridView.
  ///
  /// In ja, this message translates to:
  /// **'グリッド表示へ'**
  String get toGridView;

  /// No description provided for @toListView.
  ///
  /// In ja, this message translates to:
  /// **'リスト表示へ'**
  String get toListView;

  /// No description provided for @searchClose.
  ///
  /// In ja, this message translates to:
  /// **'検索を閉じる'**
  String get searchClose;

  /// No description provided for @selectionClear.
  ///
  /// In ja, this message translates to:
  /// **'選択をやめる'**
  String get selectionClear;

  /// No description provided for @sort.
  ///
  /// In ja, this message translates to:
  /// **'並び替え'**
  String get sort;

  /// No description provided for @reorder.
  ///
  /// In ja, this message translates to:
  /// **'並べ替え'**
  String get reorder;

  /// No description provided for @addToPlShort.
  ///
  /// In ja, this message translates to:
  /// **'PL追加'**
  String get addToPlShort;

  /// No description provided for @selectAll.
  ///
  /// In ja, this message translates to:
  /// **'全選択'**
  String get selectAll;

  /// No description provided for @order.
  ///
  /// In ja, this message translates to:
  /// **'順序'**
  String get order;

  /// No description provided for @ascending.
  ///
  /// In ja, this message translates to:
  /// **'昇順'**
  String get ascending;

  /// No description provided for @descending.
  ///
  /// In ja, this message translates to:
  /// **'降順'**
  String get descending;

  /// No description provided for @color.
  ///
  /// In ja, this message translates to:
  /// **'色'**
  String get color;

  /// No description provided for @stop.
  ///
  /// In ja, this message translates to:
  /// **'中止'**
  String get stop;

  /// No description provided for @shareTooLarge.
  ///
  /// In ja, this message translates to:
  /// **'共有データが大きすぎます（{count}曲/{chars}文字）。目安150曲以下に減らしてください。'**
  String shareTooLarge(int count, int chars);

  /// No description provided for @regionsOf.
  ///
  /// In ja, this message translates to:
  /// **'{count}/{total} 区間'**
  String regionsOf(int count, int total);

  /// No description provided for @savePlaylist.
  ///
  /// In ja, this message translates to:
  /// **'{name}（{count} 曲）を保存'**
  String savePlaylist(String name, int count);

  /// No description provided for @analyzingProgress.
  ///
  /// In ja, this message translates to:
  /// **'解析中 {done} / {total}'**
  String analyzingProgress(int done, int total);

  /// No description provided for @analyzeAllHint.
  ///
  /// In ja, this message translates to:
  /// **'未解析・要更新 {count} 曲を順に解析'**
  String analyzeAllHint(int count);

  /// No description provided for @trackIncluded.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」を再生に含めます'**
  String trackIncluded(String title);

  /// No description provided for @trackSkipped.
  ///
  /// In ja, this message translates to:
  /// **'「{title}」をスキップします'**
  String trackSkipped(String title);

  /// No description provided for @regionsSkipped.
  ///
  /// In ja, this message translates to:
  /// **'0/{total} 区間（スキップ）'**
  String regionsSkipped(int total);

  /// No description provided for @addedCount.
  ///
  /// In ja, this message translates to:
  /// **'{count}件を追加しました'**
  String addedCount(int count);

  /// No description provided for @trackSkipHint.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストには残したまま飛ばします'**
  String get trackSkipHint;

  /// No description provided for @saveAllHint.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内に保存 / 端末に書き出し'**
  String get saveAllHint;

  /// No description provided for @sortByMatchHint.
  ///
  /// In ja, this message translates to:
  /// **'テンポとキーが近い曲が続くように'**
  String get sortByMatchHint;

  /// No description provided for @analyzingOther.
  ///
  /// In ja, this message translates to:
  /// **'ほかのプレイリストを解析中です'**
  String get analyzingOther;

  /// No description provided for @needTwoAnalyzed.
  ///
  /// In ja, this message translates to:
  /// **'解析済みの曲が2曲以上必要です'**
  String get needTwoAnalyzed;

  /// No description provided for @noYoutube.
  ///
  /// In ja, this message translates to:
  /// **'YouTube動画がありません'**
  String get noYoutube;

  /// No description provided for @busyThumbs.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルの取得中は使えません'**
  String get busyThumbs;

  /// No description provided for @autoTagOff.
  ///
  /// In ja, this message translates to:
  /// **'タグでの自動追加をやめました'**
  String get autoTagOff;

  /// No description provided for @songsJoined.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲が入りました'**
  String songsJoined(int count);

  /// No description provided for @playlistNotFound.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストが見つかりません'**
  String get playlistNotFound;

  /// No description provided for @thumbDefault.
  ///
  /// In ja, this message translates to:
  /// **'デフォルトに戻す（1曲目）'**
  String get thumbDefault;

  /// No description provided for @analyzeAll.
  ///
  /// In ja, this message translates to:
  /// **'テンポ/キーをまとめて解析'**
  String get analyzeAll;

  /// No description provided for @unplayableWillSkip.
  ///
  /// In ja, this message translates to:
  /// **'再生できないので飛ばします'**
  String get unplayableWillSkip;

  /// No description provided for @trackSkip.
  ///
  /// In ja, this message translates to:
  /// **'再生から外す（スキップ）'**
  String get trackSkip;

  /// No description provided for @analyzingTempoKey.
  ///
  /// In ja, this message translates to:
  /// **'テンポ/キーを解析中…'**
  String get analyzingTempoKey;

  /// No description provided for @playWholeHint.
  ///
  /// In ja, this message translates to:
  /// **'区間を使わず全体を再生'**
  String get playWholeHint;

  /// No description provided for @takeOutOfPlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストから外す'**
  String get takeOutOfPlaylist;

  /// No description provided for @analyzingTempoKey2.
  ///
  /// In ja, this message translates to:
  /// **'テンポ/キーを解析中'**
  String get analyzingTempoKey2;

  /// No description provided for @renamePlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリスト名変更'**
  String get renamePlaylist;

  /// No description provided for @allAnalyzedMsg.
  ///
  /// In ja, this message translates to:
  /// **'すべて解析済みです'**
  String get allAnalyzedMsg;

  /// No description provided for @tagsSet.
  ///
  /// In ja, this message translates to:
  /// **'タグを設定しました'**
  String get tagsSet;

  /// No description provided for @deletePlaylist.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストを削除'**
  String get deletePlaylist;

  /// No description provided for @sortByAdded.
  ///
  /// In ja, this message translates to:
  /// **'追加した順に並べ替え'**
  String get sortByAdded;

  /// No description provided for @sortByTitleNumber.
  ///
  /// In ja, this message translates to:
  /// **'曲名の順に並べ替え'**
  String get sortByTitleNumber;

  /// No description provided for @sorted.
  ///
  /// In ja, this message translates to:
  /// **'並べ替えました'**
  String get sorted;

  /// No description provided for @offlinePlayable.
  ///
  /// In ja, this message translates to:
  /// **'通信なしで聴ける曲'**
  String get offlinePlayable;

  /// No description provided for @createFromOffline.
  ///
  /// In ja, this message translates to:
  /// **'通信なしで聴ける曲から作る'**
  String get createFromOffline;

  /// No description provided for @offlineEmpty.
  ///
  /// In ja, this message translates to:
  /// **'通信なしで聴ける曲がまだありません'**
  String get offlineEmpty;

  /// No description provided for @sortByMatch.
  ///
  /// In ja, this message translates to:
  /// **'相性順に並べ替え'**
  String get sortByMatch;

  /// No description provided for @pickThumbLong.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルを選ぶ'**
  String get pickThumbLong;

  /// No description provided for @stoppingAfterThis.
  ///
  /// In ja, this message translates to:
  /// **'この曲で止めます'**
  String get stoppingAfterThis;

  /// No description provided for @allAnalyzed.
  ///
  /// In ja, this message translates to:
  /// **'すべて解析済み'**
  String get allAnalyzed;

  /// No description provided for @linkTags.
  ///
  /// In ja, this message translates to:
  /// **'タグを紐づける'**
  String get linkTags;

  /// No description provided for @songsEmpty.
  ///
  /// In ja, this message translates to:
  /// **'曲がありません'**
  String get songsEmpty;

  /// No description provided for @trackInclude.
  ///
  /// In ja, this message translates to:
  /// **'再生に含める'**
  String get trackInclude;

  /// No description provided for @saveAll.
  ///
  /// In ja, this message translates to:
  /// **'まとめて保存'**
  String get saveAll;

  /// No description provided for @hasAb.
  ///
  /// In ja, this message translates to:
  /// **'AB設定あり'**
  String get hasAb;

  /// No description provided for @moveToTop.
  ///
  /// In ja, this message translates to:
  /// **'先頭に移動'**
  String get moveToTop;

  /// No description provided for @pickRegions.
  ///
  /// In ja, this message translates to:
  /// **'区間を選択'**
  String get pickRegions;

  /// No description provided for @addSong.
  ///
  /// In ja, this message translates to:
  /// **'曲を追加'**
  String get addSong;

  /// No description provided for @change.
  ///
  /// In ja, this message translates to:
  /// **'変更'**
  String get change;

  /// No description provided for @share.
  ///
  /// In ja, this message translates to:
  /// **'共有'**
  String get share;

  /// No description provided for @regionsInclWhole.
  ///
  /// In ja, this message translates to:
  /// **'{count} 区間（全体含む）'**
  String regionsInclWhole(int count);

  /// No description provided for @autoAddByTagHint.
  ///
  /// In ja, this message translates to:
  /// **'タグの付いた曲が入り、後からタグを付けた曲も入る'**
  String get autoAddByTagHint;

  /// No description provided for @pickFromListHint.
  ///
  /// In ja, this message translates to:
  /// **'検索・タグで絞り込んで曲ごとに選ぶ'**
  String get pickFromListHint;

  /// No description provided for @noSongsToAdd.
  ///
  /// In ja, this message translates to:
  /// **'追加できる曲がありません'**
  String get noSongsToAdd;

  /// No description provided for @noSongMatch.
  ///
  /// In ja, this message translates to:
  /// **'該当する曲がありません'**
  String get noSongMatch;

  /// No description provided for @autoAddByTag.
  ///
  /// In ja, this message translates to:
  /// **'タグで自動追加'**
  String get autoAddByTag;

  /// No description provided for @regionsCollapse.
  ///
  /// In ja, this message translates to:
  /// **'区間を閉じる'**
  String get regionsCollapse;

  /// No description provided for @pickFromList.
  ///
  /// In ja, this message translates to:
  /// **'一覧から選択'**
  String get pickFromList;

  /// No description provided for @regionsExpand.
  ///
  /// In ja, this message translates to:
  /// **'区間を開く'**
  String get regionsExpand;

  /// No description provided for @selectSongs.
  ///
  /// In ja, this message translates to:
  /// **'曲を選択'**
  String get selectSongs;

  /// No description provided for @alreadyIn.
  ///
  /// In ja, this message translates to:
  /// **'追加済み'**
  String get alreadyIn;

  /// No description provided for @nothingSelected.
  ///
  /// In ja, this message translates to:
  /// **'選択なし'**
  String get nothingSelected;

  /// No description provided for @deselectAll.
  ///
  /// In ja, this message translates to:
  /// **'全解除'**
  String get deselectAll;

  /// No description provided for @tagsClearAllConfirm.
  ///
  /// In ja, this message translates to:
  /// **'選んだ {count} 件からタグをすべて外しますか？'**
  String tagsClearAllConfirm(int count);

  /// No description provided for @tagsApplyTo.
  ///
  /// In ja, this message translates to:
  /// **'タグ（{count}件に適用）'**
  String tagsApplyTo(int count);

  /// No description provided for @tagsClearAll.
  ///
  /// In ja, this message translates to:
  /// **'タグをすべて解除'**
  String get tagsClearAll;

  /// No description provided for @newTagCreate.
  ///
  /// In ja, this message translates to:
  /// **'新しいタグを作成'**
  String get newTagCreate;

  /// No description provided for @newTag.
  ///
  /// In ja, this message translates to:
  /// **'新しいタグ'**
  String get newTag;

  /// No description provided for @remove.
  ///
  /// In ja, this message translates to:
  /// **'解除'**
  String get remove;

  /// No description provided for @newTagAdd.
  ///
  /// In ja, this message translates to:
  /// **'新しいタグを作成して追加'**
  String get newTagAdd;

  /// No description provided for @createAndAdd.
  ///
  /// In ja, this message translates to:
  /// **'作成して追加'**
  String get createAndAdd;

  /// No description provided for @selectTags.
  ///
  /// In ja, this message translates to:
  /// **'タグを選択'**
  String get selectTags;

  /// No description provided for @localFile.
  ///
  /// In ja, this message translates to:
  /// **'ローカルファイル'**
  String get localFile;

  /// No description provided for @backupAnalysis.
  ///
  /// In ja, this message translates to:
  /// **'BPM・キーなどの解析結果'**
  String get backupAnalysis;

  /// No description provided for @backupContents.
  ///
  /// In ja, this message translates to:
  /// **'バックアップの中身'**
  String get backupContents;

  /// No description provided for @backupRegions.
  ///
  /// In ja, this message translates to:
  /// **'AB 区間・1番'**
  String get backupRegions;

  /// No description provided for @backupMedia.
  ///
  /// In ja, this message translates to:
  /// **'動画・音声・字幕'**
  String get backupMedia;

  /// No description provided for @backupMemo.
  ///
  /// In ja, this message translates to:
  /// **'メモ・再生速度'**
  String get backupMemo;

  /// No description provided for @backupThumbs.
  ///
  /// In ja, this message translates to:
  /// **'サムネイル画像'**
  String get backupThumbs;

  /// No description provided for @appSettings.
  ///
  /// In ja, this message translates to:
  /// **'アプリの設定'**
  String get appSettings;

  /// No description provided for @backupExcluded.
  ///
  /// In ja, this message translates to:
  /// **'保存しない'**
  String get backupExcluded;

  /// No description provided for @backupSongs.
  ///
  /// In ja, this message translates to:
  /// **'曲の一覧'**
  String get backupSongs;

  /// No description provided for @backupIncluded.
  ///
  /// In ja, this message translates to:
  /// **'保存する'**
  String get backupIncluded;

  /// No description provided for @exportVerb.
  ///
  /// In ja, this message translates to:
  /// **'書き出す'**
  String get exportVerb;

  /// No description provided for @waveform.
  ///
  /// In ja, this message translates to:
  /// **'波形'**
  String get waveform;

  /// No description provided for @audioFormatsTitle.
  ///
  /// In ja, this message translates to:
  /// **'この曲にある音声（数字は最大値）'**
  String get audioFormatsTitle;

  /// No description provided for @audioFormatsLoading.
  ///
  /// In ja, this message translates to:
  /// **'調べています…'**
  String get audioFormatsLoading;

  /// No description provided for @audioFormatsFailed.
  ///
  /// In ja, this message translates to:
  /// **'調べられませんでした'**
  String get audioFormatsFailed;

  /// No description provided for @audioFormats256Found.
  ///
  /// In ja, this message translates to:
  /// **'256kbps: あり'**
  String get audioFormats256Found;

  /// No description provided for @audioFormats256Hidden.
  ///
  /// In ja, this message translates to:
  /// **'256kbps: 見えない（会員限定で隠れているだけの場合もあり）'**
  String get audioFormats256Hidden;

  /// No description provided for @hqLogEmpty.
  ///
  /// In ja, this message translates to:
  /// **'まだ記録がありません。YouTube の曲を再生してから見てください'**
  String get hqLogEmpty;

  /// No description provided for @logCopied.
  ///
  /// In ja, this message translates to:
  /// **'ログをコピーしました'**
  String get logCopied;

  /// No description provided for @hqLog.
  ///
  /// In ja, this message translates to:
  /// **'高音質のログ'**
  String get hqLog;

  /// No description provided for @copy.
  ///
  /// In ja, this message translates to:
  /// **'コピー'**
  String get copy;

  /// No description provided for @statsSongsValue.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲（YouTube: {yt} / ローカル: {local}）'**
  String statsSongsValue(int count, int yt, int local);

  /// No description provided for @statsMostValue.
  ///
  /// In ja, this message translates to:
  /// **'{title}（{count}回）'**
  String statsMostValue(String title, int count);

  /// No description provided for @countUnit.
  ///
  /// In ja, this message translates to:
  /// **'{count} 個'**
  String countUnit(int count);

  /// No description provided for @timesUnit.
  ///
  /// In ja, this message translates to:
  /// **'{count} 回'**
  String timesUnit(int count);

  /// No description provided for @statsTime.
  ///
  /// In ja, this message translates to:
  /// **'推定練習時間'**
  String get statsTime;

  /// No description provided for @statsMost.
  ///
  /// In ja, this message translates to:
  /// **'最多リピート'**
  String get statsMost;

  /// No description provided for @statsPlays.
  ///
  /// In ja, this message translates to:
  /// **'総再生回数'**
  String get statsPlays;

  /// No description provided for @statsOldest.
  ///
  /// In ja, this message translates to:
  /// **'最古の登録'**
  String get statsOldest;

  /// No description provided for @statsSongs.
  ///
  /// In ja, this message translates to:
  /// **'登録曲数'**
  String get statsSongs;

  /// No description provided for @stats.
  ///
  /// In ja, this message translates to:
  /// **'統計'**
  String get stats;

  /// No description provided for @imported.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」をインポートしました（{count}曲）'**
  String imported(String name, int count);

  /// No description provided for @abCount.
  ///
  /// In ja, this message translates to:
  /// **'{count} 個のAB区間'**
  String abCount(int count);

  /// No description provided for @shareReceived.
  ///
  /// In ja, this message translates to:
  /// **'プレイリストを受信'**
  String get shareReceived;

  /// No description provided for @import.
  ///
  /// In ja, this message translates to:
  /// **'インポート'**
  String get import;

  /// No description provided for @urlCopied2.
  ///
  /// In ja, this message translates to:
  /// **'URL をコピーしました'**
  String get urlCopied2;

  /// No description provided for @qrCode.
  ///
  /// In ja, this message translates to:
  /// **'QR コード'**
  String get qrCode;

  /// No description provided for @send.
  ///
  /// In ja, this message translates to:
  /// **'送る'**
  String get send;

  /// No description provided for @similarEmpty.
  ///
  /// In ja, this message translates to:
  /// **'解析済みの曲が他にありません'**
  String get similarEmpty;

  /// No description provided for @tempoKeyHint.
  ///
  /// In ja, this message translates to:
  /// **'自動検出は倍/半分のテンポや、長調/短調を取り違えることがあります。'**
  String get tempoKeyHint;

  /// No description provided for @numberPositive.
  ///
  /// In ja, this message translates to:
  /// **'1 以上の数字を入れてください'**
  String get numberPositive;

  /// No description provided for @numberRequired.
  ///
  /// In ja, this message translates to:
  /// **'数字を入れてください'**
  String get numberRequired;

  /// No description provided for @tempoKey.
  ///
  /// In ja, this message translates to:
  /// **'テンポ / キー'**
  String get tempoKey;

  /// No description provided for @tempoSections.
  ///
  /// In ja, this message translates to:
  /// **'テンポの区切り'**
  String get tempoSections;

  /// No description provided for @emptyIsUnset.
  ///
  /// In ja, this message translates to:
  /// **'空欄で未設定'**
  String get emptyIsUnset;

  /// No description provided for @keySections.
  ///
  /// In ja, this message translates to:
  /// **'キーの区切り'**
  String get keySections;

  /// No description provided for @reanalyze.
  ///
  /// In ja, this message translates to:
  /// **'再解析'**
  String get reanalyze;

  /// No description provided for @key.
  ///
  /// In ja, this message translates to:
  /// **'キー'**
  String get key;

  /// No description provided for @thumbSelect.
  ///
  /// In ja, this message translates to:
  /// **'サムネイル選択'**
  String get thumbSelect;

  /// No description provided for @thumbsGetting.
  ///
  /// In ja, this message translates to:
  /// **'サムネイルを取得中'**
  String get thumbsGetting;

  /// No description provided for @selectAllShort.
  ///
  /// In ja, this message translates to:
  /// **'全選択'**
  String get selectAllShort;

  /// No description provided for @saveTargetOffline.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内'**
  String get saveTargetOffline;

  /// No description provided for @saveTargetDevice.
  ///
  /// In ja, this message translates to:
  /// **'端末に書き出し'**
  String get saveTargetDevice;

  /// No description provided for @bulkStopped.
  ///
  /// In ja, this message translates to:
  /// **'やめました。'**
  String get bulkStopped;

  /// No description provided for @bulkSaved.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲を保存しました'**
  String bulkSaved(int count);

  /// No description provided for @bulkExported.
  ///
  /// In ja, this message translates to:
  /// **'{count} 曲を書き出しました'**
  String bulkExported(int count);

  /// No description provided for @bulkFailed.
  ///
  /// In ja, this message translates to:
  /// **'。失敗 {count} 曲: {names}'**
  String bulkFailed(int count, String names);

  /// No description provided for @bulkFailedMore.
  ///
  /// In ja, this message translates to:
  /// **'。失敗 {count} 曲: {names} ほか'**
  String bulkFailedMore(int count, String names);

  /// No description provided for @exportQuality360.
  ///
  /// In ja, this message translates to:
  /// **'360p（そのまま・速い）'**
  String get exportQuality360;

  /// No description provided for @saveAudioOnly.
  ///
  /// In ja, this message translates to:
  /// **'音声のみ'**
  String get saveAudioOnly;

  /// No description provided for @deleteAllReallyMessage.
  ///
  /// In ja, this message translates to:
  /// **'{items}件のアイテム、{playlists}件のプレイリスト、{tags}件のタグが完全に失われます。'**
  String deleteAllReallyMessage(int items, int playlists, int tags);

  /// No description provided for @backupRestoreMessage.
  ///
  /// In ja, this message translates to:
  /// **'アイテム {items}件・プレイリスト {playlists}件・タグ {tags}件で、今のデータをすべて置き換えます。'**
  String backupRestoreMessage(int items, int playlists, int tags);

  /// No description provided for @offlineVideosDeleteMessage.
  ///
  /// In ja, this message translates to:
  /// **'{count}件の保存済み動画と字幕を削除します。曲の登録やAB区間はそのまま残ります。'**
  String offlineVideosDeleteMessage(int count);

  /// No description provided for @deleteAllDataMessage.
  ///
  /// In ja, this message translates to:
  /// **'アイテム・プレイリスト・タグがすべて削除されます。\nこの操作は元に戻せません。'**
  String get deleteAllDataMessage;

  /// No description provided for @exportFailed.
  ///
  /// In ja, this message translates to:
  /// **'書き出しに失敗しました: {error}'**
  String exportFailed(String error);

  /// No description provided for @loadFailedWith.
  ///
  /// In ja, this message translates to:
  /// **'読み込みに失敗しました: {error}'**
  String loadFailedWith(String error);

  /// No description provided for @restoreFailed.
  ///
  /// In ja, this message translates to:
  /// **'復元に失敗しました: {error}'**
  String restoreFailed(String error);

  /// No description provided for @autoCacheClearMessage.
  ///
  /// In ja, this message translates to:
  /// **'次に再生したときにまた取得します。オフライン保存した曲は消えません。'**
  String get autoCacheClearMessage;

  /// No description provided for @offlineVideosDeleted.
  ///
  /// In ja, this message translates to:
  /// **'{count}件のオフライン動画を削除しました'**
  String offlineVideosDeleted(int count);

  /// No description provided for @remainingCount.
  ///
  /// In ja, this message translates to:
  /// **'残り {count} 件'**
  String remainingCount(int count);

  /// No description provided for @waveformsDeleteMessage.
  ///
  /// In ja, this message translates to:
  /// **'次に再生したときに音声を取得して作り直します。'**
  String get waveformsDeleteMessage;

  /// No description provided for @appliesToNewSaves.
  ///
  /// In ja, this message translates to:
  /// **'これから保存する動画から適用されます'**
  String get appliesToNewSaves;

  /// No description provided for @autoCacheCleared.
  ///
  /// In ja, this message translates to:
  /// **'自動キャッシュを空にしました'**
  String get autoCacheCleared;

  /// No description provided for @deletedAllData.
  ///
  /// In ja, this message translates to:
  /// **'すべてのデータを削除しました'**
  String get deletedAllData;

  /// No description provided for @offlineVideosNone.
  ///
  /// In ja, this message translates to:
  /// **'オフライン動画はありません'**
  String get offlineVideosNone;

  /// No description provided for @offlineVideosDeleteAll.
  ///
  /// In ja, this message translates to:
  /// **'オフライン動画をすべて削除'**
  String get offlineVideosDeleteAll;

  /// No description provided for @autoCacheClear.
  ///
  /// In ja, this message translates to:
  /// **'自動キャッシュを空にする'**
  String get autoCacheClear;

  /// No description provided for @backupExport.
  ///
  /// In ja, this message translates to:
  /// **'バックアップを書き出す'**
  String get backupExport;

  /// No description provided for @backupRestore.
  ///
  /// In ja, this message translates to:
  /// **'バックアップから復元'**
  String get backupRestore;

  /// No description provided for @autoCacheLimit.
  ///
  /// In ja, this message translates to:
  /// **'自動キャッシュの上限'**
  String get autoCacheLimit;

  /// No description provided for @waveformsDelete.
  ///
  /// In ja, this message translates to:
  /// **'保存済みの波形を削除'**
  String get waveformsDelete;

  /// No description provided for @deleteAllData.
  ///
  /// In ja, this message translates to:
  /// **'すべてのデータを削除'**
  String get deleteAllData;

  /// No description provided for @deleteAllReallyTitle.
  ///
  /// In ja, this message translates to:
  /// **'本当に削除しますか？'**
  String get deleteAllReallyTitle;

  /// No description provided for @backupSaveTitle.
  ///
  /// In ja, this message translates to:
  /// **'バックアップを保存'**
  String get backupSaveTitle;

  /// No description provided for @waveformsDeleted.
  ///
  /// In ja, this message translates to:
  /// **'波形を削除しました'**
  String get waveformsDeleted;

  /// No description provided for @exported.
  ///
  /// In ja, this message translates to:
  /// **'書き出しました'**
  String get exported;

  /// No description provided for @offlineVideos.
  ///
  /// In ja, this message translates to:
  /// **'オフライン動画'**
  String get offlineVideos;

  /// No description provided for @autoCache.
  ///
  /// In ja, this message translates to:
  /// **'自動キャッシュ'**
  String get autoCache;

  /// No description provided for @restored.
  ///
  /// In ja, this message translates to:
  /// **'復元しました'**
  String get restored;

  /// No description provided for @backup.
  ///
  /// In ja, this message translates to:
  /// **'バックアップ'**
  String get backup;

  /// No description provided for @replaceVerb.
  ///
  /// In ja, this message translates to:
  /// **'置き換える'**
  String get replaceVerb;

  /// No description provided for @deletePermanently.
  ///
  /// In ja, this message translates to:
  /// **'完全に削除'**
  String get deletePermanently;

  /// No description provided for @pausedState.
  ///
  /// In ja, this message translates to:
  /// **'一時停止中'**
  String get pausedState;

  /// No description provided for @keepOnDevice.
  ///
  /// In ja, this message translates to:
  /// **'端末に残す'**
  String get keepOnDevice;

  /// No description provided for @thumbnails.
  ///
  /// In ja, this message translates to:
  /// **'サムネイル'**
  String get thumbnails;

  /// No description provided for @clearVerb.
  ///
  /// In ja, this message translates to:
  /// **'空にする'**
  String get clearVerb;

  /// No description provided for @calculating.
  ///
  /// In ja, this message translates to:
  /// **'計算中…'**
  String get calculating;

  /// No description provided for @unlimited.
  ///
  /// In ja, this message translates to:
  /// **'無制限'**
  String get unlimited;

  /// No description provided for @storageUsed.
  ///
  /// In ja, this message translates to:
  /// **'使用量'**
  String get storageUsed;

  /// No description provided for @gettingState.
  ///
  /// In ja, this message translates to:
  /// **'取得中'**
  String get gettingState;

  /// No description provided for @notFetched.
  ///
  /// In ja, this message translates to:
  /// **'未取得'**
  String get notFetched;

  /// No description provided for @resume.
  ///
  /// In ja, this message translates to:
  /// **'再開'**
  String get resume;

  /// No description provided for @debugPerfOverlay.
  ///
  /// In ja, this message translates to:
  /// **'パフォーマンスオーバーレイ'**
  String get debugPerfOverlay;

  /// No description provided for @debugExit.
  ///
  /// In ja, this message translates to:
  /// **'デバッグモードを終了'**
  String get debugExit;

  /// No description provided for @debugBetaUpdates.
  ///
  /// In ja, this message translates to:
  /// **'テスト版も受け取る'**
  String get debugBetaUpdates;

  /// No description provided for @debugBeatError.
  ///
  /// In ja, this message translates to:
  /// **'拍ずれの表示'**
  String get debugBeatError;

  /// No description provided for @backupNotJson.
  ///
  /// In ja, this message translates to:
  /// **'バックアップファイルを読み取れません（JSONではありません）'**
  String get backupNotJson;

  /// No description provided for @backupBroken.
  ///
  /// In ja, this message translates to:
  /// **'バックアップの中身が壊れています: {error}'**
  String backupBroken(String error);

  /// No description provided for @backupBadFormat.
  ///
  /// In ja, this message translates to:
  /// **'バックアップファイルの形式が違います'**
  String get backupBadFormat;

  /// No description provided for @noMuxedStream.
  ///
  /// In ja, this message translates to:
  /// **'保存可能な音声付きストリームがありません（高解像度のみの動画）'**
  String get noMuxedStream;

  /// No description provided for @mergeFailedReason.
  ///
  /// In ja, this message translates to:
  /// **'映像と音声の結合に失敗しました（{reason}）'**
  String mergeFailedReason(String reason);

  /// No description provided for @qualityStreamFailed.
  ///
  /// In ja, this message translates to:
  /// **'この画質のストリームを取得できませんでした'**
  String get qualityStreamFailed;

  /// No description provided for @videoDownloadFailed.
  ///
  /// In ja, this message translates to:
  /// **'映像のダウンロードに失敗しました'**
  String get videoDownloadFailed;

  /// No description provided for @audioDownloadFailed.
  ///
  /// In ja, this message translates to:
  /// **'音声のダウンロードに失敗しました'**
  String get audioDownloadFailed;

  /// No description provided for @mergeFailed.
  ///
  /// In ja, this message translates to:
  /// **'映像と音声の結合に失敗しました'**
  String get mergeFailed;

  /// No description provided for @audioGetFailed.
  ///
  /// In ja, this message translates to:
  /// **'音声を取得できませんでした'**
  String get audioGetFailed;

  /// No description provided for @downloadFailed.
  ///
  /// In ja, this message translates to:
  /// **'ダウンロードに失敗しました'**
  String get downloadFailed;

  /// No description provided for @shareFailed.
  ///
  /// In ja, this message translates to:
  /// **'共有に失敗しました: {error}'**
  String shareFailed(String error);

  /// No description provided for @exportFailedShort.
  ///
  /// In ja, this message translates to:
  /// **'書き出し失敗: {error}'**
  String exportFailedShort(String error);

  /// No description provided for @exportEmptyRange.
  ///
  /// In ja, this message translates to:
  /// **'書き出す区間の長さがありません'**
  String get exportEmptyRange;

  /// No description provided for @savedToPhotos.
  ///
  /// In ja, this message translates to:
  /// **'フォトに保存しました'**
  String get savedToPhotos;

  /// No description provided for @exporting.
  ///
  /// In ja, this message translates to:
  /// **'書き出し中...'**
  String get exporting;

  /// No description provided for @saved.
  ///
  /// In ja, this message translates to:
  /// **'保存しました'**
  String get saved;

  /// No description provided for @exportNoResult.
  ///
  /// In ja, this message translates to:
  /// **'結果が返されませんでした'**
  String get exportNoResult;

  /// No description provided for @gettingVideoQuality.
  ///
  /// In ja, this message translates to:
  /// **'映像（{quality}）を取得中...'**
  String gettingVideoQuality(String quality);

  /// No description provided for @exportFallbackAudio.
  ///
  /// In ja, this message translates to:
  /// **'高音質の音声を取れなかったので 96kbps で書き出します'**
  String get exportFallbackAudio;

  /// No description provided for @exportFallbackHd.
  ///
  /// In ja, this message translates to:
  /// **'高画質で取れなかったので 360p で書き出します'**
  String get exportFallbackHd;

  /// No description provided for @exportFallbackNoHd.
  ///
  /// In ja, this message translates to:
  /// **'高画質の映像が無いので 360p で書き出します'**
  String get exportFallbackNoHd;

  /// No description provided for @exportFallbackNoAudio.
  ///
  /// In ja, this message translates to:
  /// **'音声を取れなかったので 360p で書き出します'**
  String get exportFallbackNoAudio;

  /// No description provided for @exportFallbackNoVideo.
  ///
  /// In ja, this message translates to:
  /// **'映像を取れなかったので 360p で書き出します'**
  String get exportFallbackNoVideo;

  /// No description provided for @exportFallbackMerge.
  ///
  /// In ja, this message translates to:
  /// **'結合に失敗したので 360p で書き出します'**
  String get exportFallbackMerge;

  /// No description provided for @videoAudioPrepareFailed.
  ///
  /// In ja, this message translates to:
  /// **'映像と音声を用意できませんでした'**
  String get videoAudioPrepareFailed;

  /// No description provided for @gettingHqAudio.
  ///
  /// In ja, this message translates to:
  /// **'高音質の音声を取得中...'**
  String get gettingHqAudio;

  /// No description provided for @gettingVideoInfo.
  ///
  /// In ja, this message translates to:
  /// **'映像の情報を取得中...'**
  String get gettingVideoInfo;

  /// No description provided for @mergingVideoAudio.
  ///
  /// In ja, this message translates to:
  /// **'映像と音声を結合中...'**
  String get mergingVideoAudio;

  /// No description provided for @videoGetFailed.
  ///
  /// In ja, this message translates to:
  /// **'動画の取得に失敗しました: {error}'**
  String videoGetFailed(String error);

  /// No description provided for @qualityGetFailed.
  ///
  /// In ja, this message translates to:
  /// **'画質の取得に失敗しました: {error}'**
  String qualityGetFailed(String error);

  /// No description provided for @joinedTitle.
  ///
  /// In ja, this message translates to:
  /// **'{title} ({count}区間)'**
  String joinedTitle(String title, int count);

  /// No description provided for @saveInAppYoutubeOnly.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内に保存できるのは YouTube の曲だけです'**
  String get saveInAppYoutubeOnly;

  /// No description provided for @savedInAppSubtitles.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内に保存しました（{detail}・字幕付き）'**
  String savedInAppSubtitles(String detail);

  /// No description provided for @sectionRange.
  ///
  /// In ja, this message translates to:
  /// **'区間 {range}'**
  String sectionRange(String range);

  /// No description provided for @saveFailed.
  ///
  /// In ja, this message translates to:
  /// **'保存失敗: {error}'**
  String saveFailed(String error);

  /// No description provided for @savedInApp.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内に保存しました（{detail}）'**
  String savedInApp(String detail);

  /// No description provided for @bulkNothing.
  ///
  /// In ja, this message translates to:
  /// **'保存する曲がありません（すべて保存済み）'**
  String get bulkNothing;

  /// No description provided for @exportNoSource.
  ///
  /// In ja, this message translates to:
  /// **'書き出せる動画ソースがありません'**
  String get exportNoSource;

  /// No description provided for @qualityNone.
  ///
  /// In ja, this message translates to:
  /// **'保存できる画質が見つかりません'**
  String get qualityNone;

  /// No description provided for @standardQualityFast.
  ///
  /// In ja, this message translates to:
  /// **'標準（96kbps・速い）'**
  String get standardQualityFast;

  /// No description provided for @bulkSaving.
  ///
  /// In ja, this message translates to:
  /// **'まとめて保存中...'**
  String get bulkSaving;

  /// No description provided for @preparingVideo.
  ///
  /// In ja, this message translates to:
  /// **'動画を準備中...'**
  String get preparingVideo;

  /// No description provided for @saveInApp.
  ///
  /// In ja, this message translates to:
  /// **'アプリ内に保存'**
  String get saveInApp;

  /// No description provided for @saving.
  ///
  /// In ja, this message translates to:
  /// **'保存中...'**
  String get saving;

  /// No description provided for @saveTo.
  ///
  /// In ja, this message translates to:
  /// **'保存先'**
  String get saveTo;

  /// No description provided for @highQuality.
  ///
  /// In ja, this message translates to:
  /// **'高音質'**
  String get highQuality;

  /// No description provided for @allRegionsJoined.
  ///
  /// In ja, this message translates to:
  /// **'全区間'**
  String get allRegionsJoined;

  /// No description provided for @saveKind.
  ///
  /// In ja, this message translates to:
  /// **'種類'**
  String get saveKind;

  /// No description provided for @videoQuality.
  ///
  /// In ja, this message translates to:
  /// **'画質'**
  String get videoQuality;

  /// No description provided for @audioQuality.
  ///
  /// In ja, this message translates to:
  /// **'音質'**
  String get audioQuality;

  /// No description provided for @saveRange.
  ///
  /// In ja, this message translates to:
  /// **'範囲'**
  String get saveRange;

  /// No description provided for @updateMessageBeta.
  ///
  /// In ja, this message translates to:
  /// **'v{version}（テスト版）が利用可能です。\nダウンロードしてインストールしますか？'**
  String updateMessageBeta(String version);

  /// No description provided for @updateMessage.
  ///
  /// In ja, this message translates to:
  /// **'v{version} が利用可能です。\nダウンロードしてインストールしますか？'**
  String updateMessage(String version);

  /// No description provided for @updateLatest.
  ///
  /// In ja, this message translates to:
  /// **'最新版です（v{version}）'**
  String updateLatest(String version);

  /// No description provided for @updateCheckFailed.
  ///
  /// In ja, this message translates to:
  /// **'更新を確認できませんでした'**
  String get updateCheckFailed;

  /// No description provided for @updateAvailable.
  ///
  /// In ja, this message translates to:
  /// **'アップデートがあります'**
  String get updateAvailable;

  /// No description provided for @download.
  ///
  /// In ja, this message translates to:
  /// **'ダウンロード'**
  String get download;

  /// No description provided for @later.
  ///
  /// In ja, this message translates to:
  /// **'あとで'**
  String get later;

  /// No description provided for @noPlayableStream.
  ///
  /// In ja, this message translates to:
  /// **'再生可能なストリームがありません'**
  String get noPlayableStream;

  /// No description provided for @preparing.
  ///
  /// In ja, this message translates to:
  /// **'準備中...'**
  String get preparing;

  /// No description provided for @loadingOffline.
  ///
  /// In ja, this message translates to:
  /// **'オフラインキャッシュを読み込み中...'**
  String get loadingOffline;

  /// No description provided for @loadingFromCache.
  ///
  /// In ja, this message translates to:
  /// **'キャッシュから読み込み中...'**
  String get loadingFromCache;

  /// No description provided for @loadingStreamInfo.
  ///
  /// In ja, this message translates to:
  /// **'ストリーム情報を解析中...'**
  String get loadingStreamInfo;

  /// No description provided for @preparingPlayer.
  ///
  /// In ja, this message translates to:
  /// **'プレーヤーを準備中...'**
  String get preparingPlayer;

  /// No description provided for @loadingMetadata.
  ///
  /// In ja, this message translates to:
  /// **'メタデータを取得中...'**
  String get loadingMetadata;

  /// No description provided for @playingNow.
  ///
  /// In ja, this message translates to:
  /// **'再生中'**
  String get playingNow;

  /// No description provided for @loadDone.
  ///
  /// In ja, this message translates to:
  /// **'読み込み完了'**
  String get loadDone;

  /// No description provided for @loadingTapCancel.
  ///
  /// In ja, this message translates to:
  /// **'読込中...（タップでキャンセル）'**
  String get loadingTapCancel;

  /// No description provided for @loadTimeout.
  ///
  /// In ja, this message translates to:
  /// **'読込タイムアウト。操作可能です。'**
  String get loadTimeout;

  /// No description provided for @waveformFailedShort.
  ///
  /// In ja, this message translates to:
  /// **'波形取得失敗'**
  String get waveformFailedShort;

  /// No description provided for @wholeSongRange.
  ///
  /// In ja, this message translates to:
  /// **'曲全体'**
  String get wholeSongRange;

  /// No description provided for @sortLastPlayed.
  ///
  /// In ja, this message translates to:
  /// **'聴いた日'**
  String get sortLastPlayed;

  /// No description provided for @groupByChannel.
  ///
  /// In ja, this message translates to:
  /// **'チャンネルごと'**
  String get groupByChannel;

  /// No description provided for @channelSingles.
  ///
  /// In ja, this message translates to:
  /// **'1 曲だけのチャンネル'**
  String get channelSingles;

  /// No description provided for @channelUnknown.
  ///
  /// In ja, this message translates to:
  /// **'チャンネル不明'**
  String get channelUnknown;

  /// No description provided for @channelRestoreName.
  ///
  /// In ja, this message translates to:
  /// **'元の名前に戻す'**
  String get channelRestoreName;

  /// No description provided for @channelName.
  ///
  /// In ja, this message translates to:
  /// **'チャンネル名'**
  String get channelName;

  /// No description provided for @channelFilling.
  ///
  /// In ja, this message translates to:
  /// **'名前を取得中 {done} / {total}'**
  String channelFilling(int done, int total);

  /// No description provided for @channelSelectedOf.
  ///
  /// In ja, this message translates to:
  /// **'{selected} / {count} 曲'**
  String channelSelectedOf(int selected, int count);

  /// No description provided for @unsorted.
  ///
  /// In ja, this message translates to:
  /// **'未整理'**
  String get unsorted;

  /// No description provided for @unsortedDone.
  ///
  /// In ja, this message translates to:
  /// **'最後の曲まで見ました'**
  String get unsortedDone;

  /// No description provided for @unsortedLeft.
  ///
  /// In ja, this message translates to:
  /// **'{count, plural, =0{未整理の曲はありません} other{残り {count} 曲}}'**
  String unsortedLeft(int count);

  /// No description provided for @untaggedOk.
  ///
  /// In ja, this message translates to:
  /// **'タグなしで OK'**
  String get untaggedOk;

  /// No description provided for @groupOpen.
  ///
  /// In ja, this message translates to:
  /// **'開く'**
  String get groupOpen;

  /// No description provided for @groupClose.
  ///
  /// In ja, this message translates to:
  /// **'閉じる'**
  String get groupClose;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
