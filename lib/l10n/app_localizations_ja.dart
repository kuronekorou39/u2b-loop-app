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

  @override
  String splitByBarsTitled(String title, int bpm) {
    return '$title。小節で分ける（BPM $bpm）';
  }

  @override
  String joinRegions(int count) {
    return '$count 区間をつなぐ';
  }

  @override
  String beatOffset(String ms) {
    return '拍ずれ ${ms}ms';
  }

  @override
  String regionSavedSwitch(String name) {
    return '「$name」を登録しました。\nこのプレイリストの現在のトラックを、登録した区間に切り替えますか？';
  }

  @override
  String splitOverLimit(int count) {
    return '区間が $count 個になり、上限を超えます。小節数を増やしてください';
  }

  @override
  String clearAbConfirm(String name) {
    return '「$name」の A・B を未設定に戻しますか？';
  }

  @override
  String regionsAddedLimitBars(int count) {
    return '$count 個の区間を追加しました（上限です。小節数を増やすと全部入ります）';
  }

  @override
  String removeFromPlaylistConfirm(String title) {
    return '「$title」をプレイリストから削除しますか？';
  }

  @override
  String get splitNoTempoUseEqual => 'テンポが分からないので小節では分けられません。「等分」を使ってください';

  @override
  String regionDeleteConfirm(String name) {
    return '区間「$name」を削除しますか？';
  }

  @override
  String splitByBarsBpm(int bpm) {
    return '小節で分ける（BPM $bpm）';
  }

  @override
  String splitNoTempoManual(String title) {
    return '$title。テンポも分からないので、区間は手で作ってください';
  }

  @override
  String removedTitle(String title) {
    return '「$title」を削除しました';
  }

  @override
  String get verseNotUsedWithRegion => '区間を選んだ曲は、その区間を流します（1番は使いません）';

  @override
  String splitEquallyOf(String name) {
    return '「$name」を等分';
  }

  @override
  String splitDone(int count) {
    return '$count 個の区間に分けました';
  }

  @override
  String regionEditing(String name) {
    return '$name（編集中）';
  }

  @override
  String get verseNoLocalAudio => 'この曲は音声が端末に無いので、今は重ねてつなぎます';

  @override
  String chapterRegionsAddedLimit(int count) {
    return '$count 件の区間を追加しました（上限です）';
  }

  @override
  String get splitNoTempo => 'テンポが分からないので小節では分けられません';

  @override
  String splitMeterBars(int meter, int bars) {
    return '$meter 拍子 · $bars 小節ずつ';
  }

  @override
  String get regionTooShortMore => 'この区間は短くて、これ以上分けられません';

  @override
  String regionsAdded(int count) {
    return '$count 個の区間を追加しました';
  }

  @override
  String chapterRegionsAdded(int count) {
    return '$count 件の区間を追加しました';
  }

  @override
  String get chaptersAlready => 'チャプターはもう取り込んであります';

  @override
  String get noPlayableRegion => 'A・B のそろった区間がありません';

  @override
  String get regionTooShort => 'この区間は短すぎて分けられません';

  @override
  String get videoInfoFailed => '動画の情報を取れませんでした';

  @override
  String get verseSaved => 'この曲の1番として覚えました';

  @override
  String get splitSongTooShort => '曲が短くて分けられません';

  @override
  String get chaptersChecking => 'チャプターを調べています';

  @override
  String get pipFailed => 'PiPに入れませんでした';

  @override
  String get pip => 'ピクチャーインピクチャー';

  @override
  String get regionsAlreadyExist => '同じ区間がもうあります';

  @override
  String get chaptersNone => 'チャプターがありません';

  @override
  String get verseAutoRestored => '1番を自動に戻しました';

  @override
  String get chaptersImport => 'チャプターを取り込む';

  @override
  String get splitWholeByBars => '曲全体を小節で分ける';

  @override
  String get removeFromPlaylist => 'プレイリストから削除';

  @override
  String get regionSaved => '区間を登録しました';

  @override
  String get regionAddHere => '今の位置から追加';

  @override
  String splitIntoN(int n) {
    return '$n つに分ける';
  }

  @override
  String get clearAb => 'A・B をクリア';

  @override
  String get skipToSong => 'この曲にスキップ';

  @override
  String get editAb => 'AB 区間を編集';

  @override
  String get regionNameHint => '区間名を入力';

  @override
  String get splitByBars => '小節で分ける';

  @override
  String get rename => '名前を変更';

  @override
  String get editTags => 'タグを編集';

  @override
  String get switchTo => '切り替える';

  @override
  String get undo => '取り消し';

  @override
  String get saveOnly => '登録のみ';

  @override
  String get regionName => '区間名';

  @override
  String get clear => 'クリア';

  @override
  String get wholeSong => '全体';

  @override
  String get splitEqually => '等分';

  @override
  String get delete => '削除';

  @override
  String get chainShort => '連続';

  @override
  String get regionShort => '区間';

  @override
  String get firstVerse => '1番';

  @override
  String setPointHere(String label) {
    return '今の位置を $label にする';
  }

  @override
  String get swapAb => 'A と B を入れ替え';

  @override
  String pointForward(String label) {
    return '$label を進める';
  }

  @override
  String pointBack(String label) {
    return '$label を戻す';
  }

  @override
  String get step => 'ステップ';

  @override
  String get menu => 'メニュー';

  @override
  String get notSet => '未設定';

  @override
  String volumeReduced(int db) {
    return '音量 −${db}dB';
  }

  @override
  String get waveformFailed => '波形を取得できませんでした';

  @override
  String get followPosition => '再生位置に追従する';

  @override
  String get waveformLoading => '波形を読込中...';

  @override
  String get refetching => '再取得中...';

  @override
  String get compactView => 'コンパクト表示';

  @override
  String get zoomOut => 'ズームアウト';

  @override
  String get zoomIn => 'ズームイン';

  @override
  String get retry2 => 'リトライ';

  @override
  String get waveformView => '波形表示';

  @override
  String get follow => '追従';

  @override
  String itemsCount(int count) {
    return '$count 件';
  }

  @override
  String get chainRegions => '区間を順に連続再生';

  @override
  String get regionLimit => '区間は上限です';

  @override
  String get renameDelete => 'リネーム・削除';

  @override
  String get listClose => '一覧を閉じる';

  @override
  String get abRegionsTitle => 'AB 区間';

  @override
  String get regionAdd => '区間を追加';

  @override
  String get add => '追加';

  @override
  String get limit => '上限';

  @override
  String get timeInputError => '「1:23.5」か秒数で入力してください';

  @override
  String get timeOrderError => 'B は A より後にしてください';

  @override
  String get timeEmptyHint => '空欄にすると未設定になります';

  @override
  String get timeHintA => '例: 0:10.5';

  @override
  String get timeHintB => '例: 0:45';

  @override
  String get cancel => 'キャンセル';

  @override
  String get save => '保存';

  @override
  String barsCount(int count) {
    return '$count小節';
  }

  @override
  String get listBeatLinesFull => 'プレイリストの波形に拍の線';

  @override
  String get mixDropAlign => 'ドロップに合わせる';

  @override
  String get sfxTiming => '効果音のタイミング';

  @override
  String get mixLevel => 'つなぎ方のレベル';

  @override
  String beatsCount(int count) {
    return '$count拍';
  }

  @override
  String get verseSearchRange => '1番を探す範囲';

  @override
  String get crossfade => 'クロスフェード';

  @override
  String get mixEntryPick => '出入り口を選ぶ';

  @override
  String get mixBandSwap => '帯域の入れ替え';

  @override
  String get mixEffectFull => '切り替えの演出';

  @override
  String get volumeLinesShow => '音量の線を表示';

  @override
  String get tempoMatch => 'テンポ合わせ';

  @override
  String get mixGroupEffects => '演出・効果音';

  @override
  String get sfxVolume => '効果音の音量';

  @override
  String get beatLinesShow => '拍の線を表示';

  @override
  String get timing => 'タイミング';

  @override
  String get custom => 'カスタム';

  @override
  String get autoMix => 'おまかせ';

  @override
  String get mixCurve => 'つなぎ方';

  @override
  String get mixDrop => 'ドロップ';

  @override
  String get mixEntry => '出入り口';

  @override
  String get beatMatch => '拍合わせ';

  @override
  String get mixSwap => '入れ替え';

  @override
  String get listBeatLines => '一覧の線';

  @override
  String get volumeLines => '音量の線';

  @override
  String get mixGroupTransition => 'つなぎ';

  @override
  String get tempo => 'テンポ';

  @override
  String get sfx => '効果音';

  @override
  String get beatLines => '拍の線';

  @override
  String get off => 'オフ';

  @override
  String get auto => '自動';

  @override
  String get mixEffect => '演出';

  @override
  String get verseSaveRange => 'この範囲で覚える';

  @override
  String get verseRangeManual => '手で直した範囲';

  @override
  String get verseAutoRange => '自動で探す範囲';

  @override
  String get verseRange => '1番の範囲';

  @override
  String get backToAuto => '自動に戻す';

  @override
  String get resetDefault => '既定に戻す';

  @override
  String get currentPosition => '今の位置';

  @override
  String get verseEnding => '終わり方';

  @override
  String get minusOneSec => '−1秒';

  @override
  String get plusOneSec => '+1秒';

  @override
  String get close => '閉じる';

  @override
  String get controlsUnpin => 'コントロールの固定を外す';

  @override
  String get controlsPin => 'コントロールを固定する';

  @override
  String get flipHUndo => '左右反転を戻す';

  @override
  String get flipVUndo => '上下反転を戻す';

  @override
  String get loopOff => 'ループ OFF';

  @override
  String get fullscreenExit => '全画面を解除';

  @override
  String get repeatOff => 'リピートなし';

  @override
  String get repeatAll => '全曲リピート';

  @override
  String get repeatOne => '1曲リピート';

  @override
  String get loopOn => 'ループ ON';

  @override
  String get listOpen => '一覧を開く';

  @override
  String get shuffle => 'シャッフル';

  @override
  String get flipH => '左右反転';

  @override
  String get flipV => '上下反転';

  @override
  String get export => '書き出し';

  @override
  String get regionAddShort => '区間追加';

  @override
  String get prevSong => '前の曲';

  @override
  String get nextSong => '次の曲';

  @override
  String get more => 'その他';

  @override
  String get edit => '編集';

  @override
  String get fineTune => '微調整';

  @override
  String get jogSave => '合わせた分をこの曲に保存';

  @override
  String get rangeWider => '範囲を広げる';

  @override
  String get rangeNarrower => '範囲を狭める';

  @override
  String get recenter => '真ん中に戻す';

  @override
  String nextTitle(String title) {
    return '次: $title';
  }

  @override
  String get next => '次';

  @override
  String get toAOrStart => 'A / 先頭へ';

  @override
  String setPointShort(String label) {
    return '今を$label';
  }

  @override
  String get pause => '一時停止';

  @override
  String get play => '再生';

  @override
  String songsProgress(int done, int total) {
    return '$done / $total 曲';
  }

  @override
  String get unmute => 'ミュート解除';

  @override
  String get volumeNormShort => '音量正規化';

  @override
  String get abRegions => 'AB区間';

  @override
  String get mute => 'ミュート';

  @override
  String get video => '動画';

  @override
  String get speed => '速度';

  @override
  String get stoppedByErrors => '連続でエラーが発生したため停止しました';

  @override
  String get skipToNext => '次の曲へスキップ';

  @override
  String get loadFailed => '読み込み失敗';

  @override
  String get retry => '再試行';

  @override
  String get back => '戻る';

  @override
  String get regionSaveNeedAb => 'A と B を決めると区間として登録できます';

  @override
  String get regionSaveThis => 'この A–B を区間として登録';

  @override
  String get editAbFinish => 'AB 区間の編集を終える';

  @override
  String get verseOnlyTip => '1番だけ（長押しで範囲）';

  @override
  String get tracksClose => 'トラックを閉じる';

  @override
  String get tracksOpen => 'トラックを開く';

  @override
  String get tracks => 'トラック';

  @override
  String get finish => '終了';

  @override
  String get beatFixed => 'この曲の拍を直しました';

  @override
  String get deckClose => 'デッキを閉じる';

  @override
  String get deckOpen => 'デッキを出す';

  @override
  String msEarlier(int ms) {
    return '${ms}ms 早く';
  }

  @override
  String msLater(int ms) {
    return '${ms}ms 遅く';
  }

  @override
  String get exportRegion => '区間を書き出し';

  @override
  String get exportWhole => '全体を書き出し';

  @override
  String get headphones => 'ヘッドホン';

  @override
  String get speaker => 'スピーカー';

  @override
  String get loopGap => 'ループの間';

  @override
  String get practice => '練習';

  @override
  String get audioOutput => '出力';

  @override
  String practiceRate(String rate) {
    return '練習 $rate';
  }

  @override
  String seekForwardTip(int sec) {
    return '$sec秒進める（長押しで秒数）';
  }

  @override
  String seekBackTip(int sec) {
    return '$sec秒戻す（長押しで秒数）';
  }

  @override
  String get editAbRevert => '元に戻す（編集を始めたときの A・B）';

  @override
  String get editAbSaveFinish => 'AB 区間を保存して編集を終える';

  @override
  String get regionsClose => 'AB 区間の一覧を閉じる';

  @override
  String get regionsOpen => 'AB 区間の一覧を開く';

  @override
  String get saveAndFinish => '保存して終了';

  @override
  String get practiceEnd => '練習を終える';

  @override
  String get toA => 'A へ';

  @override
  String get toStart => '先頭へ';

  @override
  String get subtitleSub => 'サブ（小さく表示）';

  @override
  String get subtitleLanguage => '字幕の言語';

  @override
  String get subtitleMain => 'メイン';

  @override
  String get none => 'なし';

  @override
  String subtitleTip(String name) {
    return '字幕: $name（タップで切替、長押しで言語）';
  }

  @override
  String get subtitleKaraoke => 'カラオケ';

  @override
  String get subtitleLyrics => '歌詞';

  @override
  String songCount(int count) {
    return '$count 曲';
  }

  @override
  String get videoEmpty => '動画を読み込んでください';

  @override
  String get fullscreen => '全画面';

  @override
  String countInBeats(int count) {
    return 'カウントイン: $count 拍';
  }

  @override
  String get countInTitle => 'カウントイン（見本なしの段階）';

  @override
  String get stageAudioHint => '映像を隠して、音だけ聞く';

  @override
  String get soloCue => '何も見ず、聞かずに弾く';

  @override
  String get countInOff => 'カウントイン: なし';

  @override
  String get practiceResetAll => '全部の区間をやり直す';

  @override
  String get practiceResetOne => 'この区間をやり直す';

  @override
  String get audioOnlyCue => '音だけを聞いて弾く';

  @override
  String get clickOn => 'クリック: オン';

  @override
  String get clickOff => 'クリック: オフ';

  @override
  String get stageModelHint => '映像も音も出す';

  @override
  String get stageSoloHint => '映像も音も消す';

  @override
  String get practiceMenu => '練習のメニュー';

  @override
  String get videoHidden => '動画は非表示';

  @override
  String beatsCountSpaced(int count) {
    return '$count 拍';
  }

  @override
  String get undoVerb => '取り消す';

  @override
  String get miss => 'ミス';

  @override
  String get stage => '段階';

  @override
  String get bandSwapNone => 'なし';

  @override
  String get bandSwapBass => '低音';

  @override
  String get bandSwapThree => '高・中・低';

  @override
  String get mixLevelGentle => '控えめ';

  @override
  String get mixLevelNormal => '普通';

  @override
  String get mixLevelPro => 'ガチ';

  @override
  String get curveEqualPower => '等パワー';

  @override
  String get curveNextFirst => '次曲先行';

  @override
  String get curveLinear => '直線';

  @override
  String get curveCut => 'カット';

  @override
  String get curveMelt => '溶かす';

  @override
  String get verseEndingOverlap => '重ねる';

  @override
  String get verseEndingEcho => 'エコー';

  @override
  String get verseEndingReverb => '残響';

  @override
  String get effectNone => 'なし';

  @override
  String get effectFilterSweep => 'フィルタースイープ';

  @override
  String get effectFilterIn => 'フィルターイン';

  @override
  String get effectEchoTail => 'エコーアウト';

  @override
  String get effectReverbTail => '残響で消す';

  @override
  String get effectReverseCymbal => 'リバースシンバル';

  @override
  String get effectCrash => 'クラッシュ';

  @override
  String get effectRiser => 'ライザー';

  @override
  String get effectRiserImpact => 'ライザー＋インパクト';

  @override
  String get effectImpact => 'インパクト';

  @override
  String get effectBrake => 'ブレーキ';

  @override
  String get effectSpinback => 'スピンバック';

  @override
  String get effectLoopRoll => 'ループロール';

  @override
  String get effectShortNone => 'なし';

  @override
  String get effectShortFilterSweep => 'スイープ';

  @override
  String get effectShortFilterIn => 'フィルタ入';

  @override
  String get effectShortEchoTail => 'エコー';

  @override
  String get effectShortReverbTail => '残響';

  @override
  String get effectShortReverseCymbal => '逆シンバル';

  @override
  String get effectShortCrash => 'クラッシュ';

  @override
  String get effectShortRiser => 'ライザー';

  @override
  String get effectShortRiserImpact => 'ライザー＋';

  @override
  String get effectShortImpact => 'インパクト';

  @override
  String get effectShortBrake => 'ブレーキ';

  @override
  String get effectShortSpinback => '逆回転';

  @override
  String get effectShortLoopRoll => 'ロール';

  @override
  String get sortUpdated => '更新日';

  @override
  String get sortCreated => '作成日';

  @override
  String get sortTitle => 'タイトル';

  @override
  String get sortPlayCount => '再生回数';

  @override
  String get qualityStandard => '標準 96kbps';

  @override
  String get qualityMissing => '音声を取得できません';

  @override
  String get qualityOffline => 'オフライン';

  @override
  String get qualityLocal => 'ローカル';

  @override
  String qualityHq(String detail) {
    return '高音質 $detail';
  }

  @override
  String get audioOnly => '音声専用';

  @override
  String regionDefaultName(int n) {
    return '区間 $n';
  }

  @override
  String chapterDefaultName(int n) {
    return 'チャプター $n';
  }

  @override
  String barName(int n) {
    return '$n小節';
  }

  @override
  String barRangeName(int from, int to) {
    return '$from-$to小節';
  }

  @override
  String get tempoUnsteady => 'テンポ不定';

  @override
  String charCount(int n, int max) {
    return '$n / $max 文字';
  }

  @override
  String get deleteConfirmTitle => '削除確認';

  @override
  String get errNetwork => 'ネットワークに接続できません';

  @override
  String get errTimeout => '時間内に応答がありませんでした（通信が遅いか、相手が混んでいます）';

  @override
  String get errPurchase => '購入が必要な動画です';

  @override
  String get errNotFound => '動画が見つかりません（非公開・削除・限定公開の可能性）';

  @override
  String get errRateLimit => 'YouTube へのアクセスが多すぎます。少し待ってからやり直してください';

  @override
  String get errTransient => 'YouTube が一時的に応答しませんでした。やり直してください';

  @override
  String get errFile => 'ファイルを読み書きできません';

  @override
  String get errFormat => 'データの形式が読めません';

  @override
  String get errUnknown => '不明なエラー';

  @override
  String get errAge => '年齢制限のある動画です。YouTube にログインしないと再生できないため、このアプリでは開けません';

  @override
  String get errBot => 'YouTube にボットと判定されました。少し時間をおいてやり直してください';

  @override
  String get errMembers => 'チャンネルのメンバー限定の動画です';

  @override
  String get errRegion => 'この地域では再生できない動画です（地域制限）';

  @override
  String get errPrivate => '非公開の動画です';

  @override
  String get errLive => 'ライブ配信中・配信前の動画は再生できません';

  @override
  String get errRemoved => '削除された動画です';

  @override
  String get errUnplayable => '再生できない動画です';

  @override
  String errUnplayableReason(String reason) {
    return '再生できない動画です（YouTube: $reason）';
  }

  @override
  String analysisDone(int count) {
    return '$count 曲を解析しました';
  }

  @override
  String withNote(String text, String note) {
    return '$text（$note）';
  }

  @override
  String get listSeparator => '、';

  @override
  String loudnessDone(int count) {
    return '$count 曲の音量を測りました';
  }

  @override
  String loudnessFailed(int count) {
    return '$count 曲は測れず';
  }

  @override
  String get fetchRateLimited => 'レート制限。しばらく待ってからリトライしてください';

  @override
  String analysisSkipped(int count, int min) {
    return '$count 曲は $min 分以上なので省略';
  }

  @override
  String analysisFailed(int count) {
    return '$count 曲は取得できず';
  }

  @override
  String get stopped => '中止';

  @override
  String minSecShort(int m, int s) {
    return '$m分$s秒';
  }

  @override
  String get sfxLow => '控えめ';

  @override
  String get sfxNormal => 'ふつう';

  @override
  String get sfxHigh => '大きめ';

  @override
  String secShort(int s) {
    return '$s秒';
  }

  @override
  String minShort(int m) {
    return '$m分';
  }

  @override
  String practiceRateDown(String from, String to) {
    return 'ミスが続いたので $from → $to';
  }

  @override
  String practiceRateUp(String from, String to) {
    return '速度アップ $from → $to';
  }

  @override
  String practiceLeft(int count) {
    return '成功 あと $count 回';
  }

  @override
  String get practiceAtTarget => '目標の速度で弾けています';

  @override
  String get stageWithModel => '見本あり';

  @override
  String get stageAudioOnly => '映像なし';

  @override
  String get stageSolo => '見本なし';

  @override
  String thumbFailed(int count) {
    return '$count 件のサムネイルを取得できませんでした';
  }

  @override
  String get thumbPaused => '一時停止しました。設定の「データ」から再開できます';

  @override
  String get thumbPausedFailing => 'サムネイルを続けて取得できないので一時停止しました';

  @override
  String thumbDone(int count) {
    return 'サムネイルを $count 件取得しました';
  }

  @override
  String get thumbStartFailed => 'サムネイルの取得を始められませんでした';

  @override
  String copyOf(String title) {
    return '$title (コピー)';
  }

  @override
  String get regionsPill => '区間';

  @override
  String range(String from, String to) {
    return '$from〜$to';
  }

  @override
  String get rangeMark => '〜';

  @override
  String get beatMatchShort => '拍合わせ';
}
