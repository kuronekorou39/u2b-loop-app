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
  String chaptersImportCount(int count) {
    return 'チャプターを取り込む（$count）';
  }

  @override
  String get splitWholeByBars => '曲全体を小節で分ける';

  @override
  String get removeFromPlaylist => 'プレイリストから削除';

  @override
  String get regionSaved => '区間を登録しました';

  @override
  String get regionAddHere => '今の再生位置から追加';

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
  String get splitFollow => 'これを手本に続きを分ける';

  @override
  String get splitFollowNothing => '後ろに分けるところがありません';

  @override
  String splitFollowReplace(int count) {
    return '後ろにある区間 $count 個を、新しく分けたものに置き換えます';
  }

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
  String get videoFitWidth => '横幅に合わせる（上下に動かせます）';

  @override
  String get videoFitWhole => '全体を表示';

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

  @override
  String analysisDoneUnsteady(String key) {
    return '解析完了: テンポ不定（一定の拍がない曲）$key';
  }

  @override
  String analysisDoneWith(String result) {
    return '解析完了: $result';
  }

  @override
  String offlineDeleteConfirm(String title) {
    return '「$title」のオフライン保存した動画と字幕を削除しますか？\n（曲の設定は残ります）';
  }

  @override
  String get sortedByMatch => '相性順に並べ替えました';

  @override
  String sortedByMatchUnknown(int count) {
    return '相性順に並べ替えました（未解析の $count 曲は末尾）';
  }

  @override
  String quoted(String name) {
    return '「$name」';
  }

  @override
  String get song => '曲';

  @override
  String get playlist => 'プレイリスト';

  @override
  String get playlists => 'プレイリスト';

  @override
  String get songs => '曲';

  @override
  String get tags => 'タグ';

  @override
  String removedFromPlaylist(String what) {
    return '$whatをプレイリストから外しました';
  }

  @override
  String viewLabel(String name) {
    return '表示: $name';
  }

  @override
  String songsSelected(int count) {
    return '$count 曲を選択';
  }

  @override
  String get newPlaylist => '新しいプレイリスト';

  @override
  String get nameSeparator => '・';

  @override
  String playlistsCount(int count) {
    return 'プレイリスト $count 件';
  }

  @override
  String playlistsDeleteConfirm(String name) {
    return '$nameを削除しますか？（曲は残ります）';
  }

  @override
  String tagQuoted(String name) {
    return 'タグ「$name」';
  }

  @override
  String tagsCount(int count) {
    return 'タグ $count 件';
  }

  @override
  String deleteConfirm(String name) {
    return '$nameを削除しますか？';
  }

  @override
  String tagsDeleteUsedConfirm(String name, int count) {
    return '$nameを削除しますか？\n$count 曲からこのタグが外れます（曲は残ります）';
  }

  @override
  String colorOf(String name) {
    return '「$name」の色';
  }

  @override
  String colorOfCount(int count) {
    return '$count 件の色';
  }

  @override
  String get viewList => 'リスト';

  @override
  String get viewGridLarge => 'グリッド大';

  @override
  String get viewGridSmall => 'グリッド小';

  @override
  String get viewListLarge => 'リスト大';

  @override
  String get viewListSmall => 'リスト小';

  @override
  String etaHours(int h, int m) {
    return '約$h時間$m分';
  }

  @override
  String etaMinutes(int m) {
    return '約$m分';
  }

  @override
  String get etaUnderMinute => '1分未満';

  @override
  String remaining(String time) {
    return '残り $time';
  }

  @override
  String get baseLabel => '基準';

  @override
  String get search => '検索';

  @override
  String get invalidShareUrl => '無効な共有URLです';

  @override
  String analyzeTooLong(int min) {
    return '$min 分以上の曲は解析しません。タップして手入力できます';
  }

  @override
  String get analyzeNotMusic => '曲ではないと判定しました（拍が見つかりません）。タップして手入力できます';

  @override
  String get analyzeNotDetected => 'テンポ/キーを検出できませんでした。タップして手入力できます';

  @override
  String get unplayableSkipped => '再生できない動画（プレイリストでは飛ばします）';

  @override
  String get analyzeAfterThumb => 'サムネイルの取得が終わってから解析してください';

  @override
  String deleteTitleConfirm(String title) {
    return '「$title」を削除しますか？';
  }

  @override
  String abTimeOf(String name) {
    return '$name の AB 時間';
  }

  @override
  String playCountPlays(int count) {
    return '$count 回再生';
  }

  @override
  String tagRemoved(String name) {
    return 'タグ「$name」を外しました';
  }

  @override
  String get exportRegionHint => 'この区間を音声 / 動画で端末に書き出す';

  @override
  String addedTo(String name) {
    return '「$name」に追加しました';
  }

  @override
  String saveOf(String name) {
    return '$name を保存';
  }

  @override
  String get analyzeFailed => 'テンポ/キーを解析できませんでした';

  @override
  String createdAndAdded(String name) {
    return '「$name」を作って追加しました';
  }

  @override
  String get needBothAb => 'A・B両方の地点を設定してください';

  @override
  String get thumbGetFailed => 'サムネイルを取得できませんでした';

  @override
  String get analyzingInBulk => 'まとめて解析でこの曲を解析中です';

  @override
  String get savedTapToDelete => 'アプリ内に保存済み。タップで削除';

  @override
  String get urlCopyTip => 'URL をコピー（長押しで開く）';

  @override
  String get discardMessage => '保存していない変更があります。';

  @override
  String get addToNewPlaylist => '新しいプレイリストを作って追加';

  @override
  String get offlineDeleted => 'オフラインデータを削除しました';

  @override
  String get playlistsEmpty => 'プレイリストがありません';

  @override
  String get offlineDelete => 'オフラインデータを削除';

  @override
  String get urlCopied => 'URLをコピーしました';

  @override
  String get dataNotFound => 'データが見つかりません';

  @override
  String get discardTitle => '変更を破棄しますか？';

  @override
  String get removeInAppSave => 'アプリ内の保存を削除';

  @override
  String get addToPlaylist => 'プレイリストに追加';

  @override
  String get thumbGet => 'サムネイルを取得';

  @override
  String get editAbTime => 'AB 時間を編集';

  @override
  String get similarSongs => 'つなぎやすい曲';

  @override
  String get playlistName => 'プレイリスト名';

  @override
  String get saveExport => '保存・書き出し';

  @override
  String get plusTag => '+ タグを追加';

  @override
  String get tryAgain => 'もう一度試す';

  @override
  String get duplicated => '複製しました';

  @override
  String get memoHint => '練習メモなど';

  @override
  String get notDetected => '検出できず';

  @override
  String get notMusic => '曲ではない';

  @override
  String get analyzing => '解析中…';

  @override
  String get revert => '元に戻す';

  @override
  String get plusAdd => '+ 追加';

  @override
  String get notAnalyzed => '未解析';

  @override
  String get discard => '破棄';

  @override
  String get create => '作成';

  @override
  String get details => '詳細';

  @override
  String get duplicate => '複製';

  @override
  String get memo => 'メモ';

  @override
  String addedCountTo(int count, String name) {
    return '$count件を「$name」に追加しました';
  }

  @override
  String addToPlaylistCount(int count) {
    return 'プレイリストに追加（$count件）';
  }

  @override
  String unplayableWith(String reason) {
    return '再生できない（$reason）';
  }

  @override
  String othersCount(int count) {
    return '他$count件';
  }

  @override
  String playCountShort(int count) {
    return '$count回';
  }

  @override
  String regionsCount(int count) {
    return '区間 $count';
  }

  @override
  String get fetchFailedTap => '取得失敗（タップで操作）';

  @override
  String get fetchingData => 'データ取得中...';

  @override
  String get fetchingInfo => '情報を取得中...';

  @override
  String get fetching => '取得中...';

  @override
  String get fetchFailed => '取得失敗';

  @override
  String get tag => 'タグ';

  @override
  String songCountDup(int count, int dup) {
    return '$count 曲 · $dup 曲は登録済み';
  }

  @override
  String get importMixFailed => 'ミックスリストを取得できませんでした（YouTube 側の制限の可能性）';

  @override
  String importFailed(String error) {
    return '取得に失敗しました: $error';
  }

  @override
  String addSongs(int count) {
    return '追加（$count 曲）';
  }

  @override
  String importNewOnly(int count) {
    return '新規のみ $count';
  }

  @override
  String loadingCount(int count) {
    return '読み込み中… $count 曲';
  }

  @override
  String importAll(int count) {
    return 'すべて $count';
  }

  @override
  String get importEmpty => 'プレイリストに動画がありません';

  @override
  String get importPlaylist => 'プレイリストを追加';

  @override
  String get importWhole => 'プレイリスト全体';

  @override
  String get loading => '読み込み中…';

  @override
  String get importWhat => '追加するもの';

  @override
  String get importVideoOnly => 'この動画だけ';

  @override
  String get otherTag => 'ほかのタグ…';

  @override
  String get importSongs => '追加する曲';

  @override
  String get pickTag => 'タグを選ぶ';

  @override
  String get pickSongs => '曲を選ぶ';

  @override
  String get noTag => '付けない';

  @override
  String get pickEllipsis => '選ぶ…';

  @override
  String duplicatedCount(int count) {
    return '$count 件を複製しました';
  }

  @override
  String get plusToCreate => '＋ ボタンで新規作成';

  @override
  String get createPlaylist => 'プレイリストを作成';

  @override
  String get tagsEmpty => 'タグがありません';

  @override
  String get createFromTags => 'タグから作る';

  @override
  String get createEmpty => '空で作る';

  @override
  String selectedOf(int total, int count) {
    return '$total件中 $count件選択';
  }

  @override
  String addCount(int count) {
    return '追加 ($count)';
  }

  @override
  String get selectAllLong => 'すべて選択';

  @override
  String get clearAll => 'すべて解除';

  @override
  String get alreadyAdded => '登録済み';

  @override
  String get tagFilter => 'タグフィルター';

  @override
  String get filterByTag => 'タグで絞り込み';

  @override
  String get untagged => '未分類';

  @override
  String get filterInclude => '含む';

  @override
  String get filterExclude => '除外';

  @override
  String get tagSelectHint => 'タップか長押しで選択。並べ替えは右上の ⇅ から';

  @override
  String get tagOrderHint => '上から並べた順に、曲のタグも並びます';

  @override
  String get thumbAuto => '自動に戻す（よく再生する曲）';

  @override
  String get plusToCreate2 => '＋ ボタンで作成';

  @override
  String get pickThumb => 'サムネを選ぶ';

  @override
  String get exampleArtist => 'アーティスト';

  @override
  String get createTag => 'タグを作成';

  @override
  String get deleteTag => 'タグを削除';

  @override
  String get renameTag => 'タグ名変更';

  @override
  String get changeColor => '色を変更';

  @override
  String get exampleGenre => 'ジャンル';

  @override
  String get exampleAlbum => 'アルバム';

  @override
  String get tagName => 'タグ名';

  @override
  String addedFrom(String title, int count) {
    return '「$title」から$count曲を追加しました';
  }

  @override
  String addedThumbs(int count) {
    return '$count件追加しました（サムネイル取得中...）';
  }

  @override
  String get urlHint => 'YouTube URL / 共有URL';

  @override
  String get addedFetching => '追加しました（情報を取得中...）';

  @override
  String get invalidYoutubeUrl => '無効なYouTube URLです';

  @override
  String get loadingFile => 'ファイルを読み込み中...';

  @override
  String get pickLocalFile => 'ローカルファイルを選択';

  @override
  String get files => 'ファイル';

  @override
  String get or => 'または';

  @override
  String get photos => '写真';

  @override
  String selectedCount(int count) {
    return '$count 件選択';
  }

  @override
  String deleteSelectedConfirm(int count) {
    return '選択した $count 件を削除しますか？';
  }

  @override
  String get changeFilter => 'フィルターを変更してください';

  @override
  String get infoFailed => '情報を取得できませんでした';

  @override
  String get noMatch => '該当するデータがありません';

  @override
  String get stillFetching => 'データ取得中です...';

  @override
  String get noData => 'データがありません';

  @override
  String get plusToAdd => '＋ ボタンで追加';

  @override
  String get reorderDone => '並べ替えを終える';

  @override
  String get changeView => '表示の切り替え';

  @override
  String get toGridView => 'グリッド表示へ';

  @override
  String get toListView => 'リスト表示へ';

  @override
  String get searchClose => '検索を閉じる';

  @override
  String get selectionClear => '選択をやめる';

  @override
  String get sort => '並び替え';

  @override
  String get reorder => '並べ替え';

  @override
  String get addToPlShort => 'PL追加';

  @override
  String get selectAll => '全選択';

  @override
  String get order => '順序';

  @override
  String get ascending => '昇順';

  @override
  String get descending => '降順';

  @override
  String get color => '色';

  @override
  String get stop => '中止';

  @override
  String shareTooLarge(int count, int chars) {
    return '共有データが大きすぎます（$count曲/$chars文字）。目安150曲以下に減らしてください。';
  }

  @override
  String regionsOf(int count, int total) {
    return '$count/$total 区間';
  }

  @override
  String savePlaylist(String name, int count) {
    return '$name（$count 曲）を保存';
  }

  @override
  String analyzingProgress(int done, int total) {
    return '解析中 $done / $total';
  }

  @override
  String analyzeAllHint(int count) {
    return '未解析・要更新 $count 曲を順に解析';
  }

  @override
  String trackIncluded(String title) {
    return '「$title」を再生に含めます';
  }

  @override
  String trackSkipped(String title) {
    return '「$title」をスキップします';
  }

  @override
  String regionsSkipped(int total) {
    return '0/$total 区間（スキップ）';
  }

  @override
  String addedCount(int count) {
    return '$count件を追加しました';
  }

  @override
  String get trackSkipHint => 'プレイリストには残したまま飛ばします';

  @override
  String get saveAllHint => 'アプリ内に保存 / 端末に書き出し';

  @override
  String get sortByMatchHint => 'テンポとキーが近い曲が続くように';

  @override
  String get analyzingOther => 'ほかのプレイリストを解析中です';

  @override
  String get needTwoAnalyzed => '解析済みの曲が2曲以上必要です';

  @override
  String get noYoutube => 'YouTube動画がありません';

  @override
  String get busyThumbs => 'サムネイルの取得中は使えません';

  @override
  String get autoTagOff => 'タグでの自動追加をやめました';

  @override
  String songsJoined(int count) {
    return '$count 曲が入りました';
  }

  @override
  String get playlistNotFound => 'プレイリストが見つかりません';

  @override
  String get thumbDefault => 'デフォルトに戻す（1曲目）';

  @override
  String get analyzeAll => 'テンポ/キーをまとめて解析';

  @override
  String get unplayableWillSkip => '再生できないので飛ばします';

  @override
  String get trackSkip => '再生から外す（スキップ）';

  @override
  String get analyzingTempoKey => 'テンポ/キーを解析中…';

  @override
  String get playWholeHint => '区間を使わず全体を再生';

  @override
  String get takeOutOfPlaylist => 'プレイリストから外す';

  @override
  String get analyzingTempoKey2 => 'テンポ/キーを解析中';

  @override
  String get renamePlaylist => 'プレイリスト名変更';

  @override
  String get allAnalyzedMsg => 'すべて解析済みです';

  @override
  String get tagsSet => 'タグを設定しました';

  @override
  String get deletePlaylist => 'プレイリストを削除';

  @override
  String get sortByAdded => '追加した順に並べ替え';

  @override
  String get sortByTitleNumber => '曲名の順に並べ替え';

  @override
  String get sorted => '並べ替えました';

  @override
  String get offlinePlayable => '通信なしで聴ける曲';

  @override
  String get createFromOffline => '通信なしで聴ける曲から作る';

  @override
  String get offlineEmpty => '通信なしで聴ける曲がまだありません';

  @override
  String get sortByMatch => '相性順に並べ替え';

  @override
  String get pickThumbLong => 'サムネイルを選ぶ';

  @override
  String get stoppingAfterThis => 'この曲で止めます';

  @override
  String get allAnalyzed => 'すべて解析済み';

  @override
  String get linkTags => 'タグを紐づける';

  @override
  String get songsEmpty => '曲がありません';

  @override
  String get trackInclude => '再生に含める';

  @override
  String get saveAll => 'まとめて保存';

  @override
  String get hasAb => 'AB設定あり';

  @override
  String get moveToTop => '先頭に移動';

  @override
  String get pickRegions => '区間を選択';

  @override
  String get addSong => '曲を追加';

  @override
  String get change => '変更';

  @override
  String get share => '共有';

  @override
  String regionsInclWhole(int count) {
    return '$count 区間（全体含む）';
  }

  @override
  String get autoAddByTagHint => 'タグの付いた曲が入り、後からタグを付けた曲も入る';

  @override
  String get pickFromListHint => '検索・タグで絞り込んで曲ごとに選ぶ';

  @override
  String get noSongsToAdd => '追加できる曲がありません';

  @override
  String get noSongMatch => '該当する曲がありません';

  @override
  String get autoAddByTag => 'タグで自動追加';

  @override
  String get regionsCollapse => '区間を閉じる';

  @override
  String get pickFromList => '一覧から選択';

  @override
  String get regionsExpand => '区間を開く';

  @override
  String get selectSongs => '曲を選択';

  @override
  String get alreadyIn => '追加済み';

  @override
  String get nothingSelected => '選択なし';

  @override
  String get deselectAll => '全解除';

  @override
  String tagsClearAllConfirm(int count) {
    return '選んだ $count 件からタグをすべて外しますか？';
  }

  @override
  String tagsApplyTo(int count) {
    return 'タグ（$count件に適用）';
  }

  @override
  String get tagsClearAll => 'タグをすべて解除';

  @override
  String get newTagCreate => '新しいタグを作成';

  @override
  String get newTag => '新しいタグ';

  @override
  String get remove => '解除';

  @override
  String get newTagAdd => '新しいタグを作成して追加';

  @override
  String get createAndAdd => '作成して追加';

  @override
  String get selectTags => 'タグを選択';

  @override
  String get localFile => 'ローカルファイル';

  @override
  String get backupAnalysis => 'BPM・キーなどの解析結果';

  @override
  String get backupContents => 'バックアップの中身';

  @override
  String get backupRegions => 'AB 区間・1番';

  @override
  String get backupMedia => '動画・音声・字幕';

  @override
  String get backupMemo => 'メモ・再生速度';

  @override
  String get backupThumbs => 'サムネイル画像';

  @override
  String get appSettings => 'アプリの設定';

  @override
  String get backupExcluded => '保存しない';

  @override
  String get backupSongs => '曲の一覧';

  @override
  String get backupIncluded => '保存する';

  @override
  String get exportVerb => '書き出す';

  @override
  String get waveform => '波形';

  @override
  String get audioFormatsTitle => 'この曲にある音声（数字は最大値）';

  @override
  String get audioFormatsLoading => '調べています…';

  @override
  String get audioFormatsFailed => '調べられませんでした';

  @override
  String get audioFormats256Found => '256kbps: あり';

  @override
  String get audioFormats256Hidden => '256kbps: 見えない（会員限定で隠れているだけの場合もあり）';

  @override
  String get hqLogEmpty => 'まだ記録がありません。YouTube の曲を再生してから見てください';

  @override
  String get logCopied => 'ログをコピーしました';

  @override
  String get hqLog => '高音質のログ';

  @override
  String get copy => 'コピー';

  @override
  String statsSongsValue(int count, int yt, int local) {
    return '$count 曲（YouTube: $yt / ローカル: $local）';
  }

  @override
  String statsMostValue(String title, int count) {
    return '$title（$count回）';
  }

  @override
  String countUnit(int count) {
    return '$count 個';
  }

  @override
  String timesUnit(int count) {
    return '$count 回';
  }

  @override
  String get statsTime => '推定練習時間';

  @override
  String get statsMost => '最多リピート';

  @override
  String get statsPlays => '総再生回数';

  @override
  String get statsOldest => '最古の登録';

  @override
  String get statsSongs => '登録曲数';

  @override
  String get stats => '統計';

  @override
  String imported(String name, int count) {
    return '「$name」をインポートしました（$count曲）';
  }

  @override
  String abCount(int count) {
    return '$count 個のAB区間';
  }

  @override
  String get shareReceived => 'プレイリストを受信';

  @override
  String get import => 'インポート';

  @override
  String get urlCopied2 => 'URL をコピーしました';

  @override
  String get qrCode => 'QR コード';

  @override
  String get send => '送る';

  @override
  String get similarEmpty => '解析済みの曲が他にありません';

  @override
  String get tempoKeyHint => '自動検出は倍/半分のテンポや、長調/短調を取り違えることがあります。';

  @override
  String get numberPositive => '1 以上の数字を入れてください';

  @override
  String get numberRequired => '数字を入れてください';

  @override
  String get tempoKey => 'テンポ / キー';

  @override
  String get tempoSections => 'テンポの区切り';

  @override
  String get emptyIsUnset => '空欄で未設定';

  @override
  String get keySections => 'キーの区切り';

  @override
  String get reanalyze => '再解析';

  @override
  String get key => 'キー';

  @override
  String get thumbSelect => 'サムネイル選択';

  @override
  String get thumbsGetting => 'サムネイルを取得中';

  @override
  String get selectAllShort => '全選択';

  @override
  String get saveTargetOffline => 'アプリ内';

  @override
  String get saveTargetDevice => '端末に書き出し';

  @override
  String get bulkStopped => 'やめました。';

  @override
  String bulkSaved(int count) {
    return '$count 曲を保存しました';
  }

  @override
  String bulkExported(int count) {
    return '$count 曲を書き出しました';
  }

  @override
  String bulkFailed(int count, String names) {
    return '。失敗 $count 曲: $names';
  }

  @override
  String bulkFailedMore(int count, String names) {
    return '。失敗 $count 曲: $names ほか';
  }

  @override
  String get exportQuality360 => '360p（そのまま・速い）';

  @override
  String get saveAudioOnly => '音声のみ';

  @override
  String deleteAllReallyMessage(int items, int playlists, int tags) {
    return '$items件のアイテム、$playlists件のプレイリスト、$tags件のタグが完全に失われます。';
  }

  @override
  String backupRestoreMessage(int items, int playlists, int tags) {
    return 'アイテム $items件・プレイリスト $playlists件・タグ $tags件で、今のデータをすべて置き換えます。';
  }

  @override
  String offlineVideosDeleteMessage(int count) {
    return '$count件の保存済み動画と字幕を削除します。曲の登録やAB区間はそのまま残ります。';
  }

  @override
  String get deleteAllDataMessage => 'アイテム・プレイリスト・タグがすべて削除されます。\nこの操作は元に戻せません。';

  @override
  String exportFailed(String error) {
    return '書き出しに失敗しました: $error';
  }

  @override
  String loadFailedWith(String error) {
    return '読み込みに失敗しました: $error';
  }

  @override
  String restoreFailed(String error) {
    return '復元に失敗しました: $error';
  }

  @override
  String get autoCacheClearMessage => '次に再生したときにまた取得します。オフライン保存した曲は消えません。';

  @override
  String offlineVideosDeleted(int count) {
    return '$count件のオフライン動画を削除しました';
  }

  @override
  String remainingCount(int count) {
    return '残り $count 件';
  }

  @override
  String get waveformsDeleteMessage => '次に再生したときに音声を取得して作り直します。';

  @override
  String get appliesToNewSaves => 'これから保存する動画から適用されます';

  @override
  String get autoCacheCleared => '自動キャッシュを空にしました';

  @override
  String get deletedAllData => 'すべてのデータを削除しました';

  @override
  String get offlineVideosNone => 'オフライン動画はありません';

  @override
  String get offlineVideosDeleteAll => 'オフライン動画をすべて削除';

  @override
  String get autoCacheClear => '自動キャッシュを空にする';

  @override
  String get backupExport => 'バックアップを書き出す';

  @override
  String get backupRestore => 'バックアップから復元';

  @override
  String get autoCacheLimit => '自動キャッシュの上限';

  @override
  String get waveformsDelete => '保存済みの波形を削除';

  @override
  String get deleteAllData => 'すべてのデータを削除';

  @override
  String get deleteAllReallyTitle => '本当に削除しますか？';

  @override
  String get backupSaveTitle => 'バックアップを保存';

  @override
  String get waveformsDeleted => '波形を削除しました';

  @override
  String get exported => '書き出しました';

  @override
  String get offlineVideos => 'オフライン動画';

  @override
  String get autoCache => '自動キャッシュ';

  @override
  String get restored => '復元しました';

  @override
  String get backup => 'バックアップ';

  @override
  String get replaceVerb => '置き換える';

  @override
  String get deletePermanently => '完全に削除';

  @override
  String get pausedState => '一時停止中';

  @override
  String get keepOnDevice => '端末に残す';

  @override
  String get thumbnails => 'サムネイル';

  @override
  String get clearVerb => '空にする';

  @override
  String get calculating => '計算中…';

  @override
  String get unlimited => '無制限';

  @override
  String get storageUsed => '使用量';

  @override
  String get gettingState => '取得中';

  @override
  String get notFetched => '未取得';

  @override
  String get resume => '再開';

  @override
  String get debugPerfOverlay => 'パフォーマンスオーバーレイ';

  @override
  String get debugExit => 'デバッグモードを終了';

  @override
  String get debugBetaUpdates => 'テスト版も受け取る';

  @override
  String get debugBeatError => '拍ずれの表示';

  @override
  String get backupNotJson => 'バックアップファイルを読み取れません（JSONではありません）';

  @override
  String backupBroken(String error) {
    return 'バックアップの中身が壊れています: $error';
  }

  @override
  String get backupBadFormat => 'バックアップファイルの形式が違います';

  @override
  String get noMuxedStream => '保存可能な音声付きストリームがありません（高解像度のみの動画）';

  @override
  String mergeFailedReason(String reason) {
    return '映像と音声の結合に失敗しました（$reason）';
  }

  @override
  String get qualityStreamFailed => 'この画質のストリームを取得できませんでした';

  @override
  String get videoDownloadFailed => '映像のダウンロードに失敗しました';

  @override
  String get audioDownloadFailed => '音声のダウンロードに失敗しました';

  @override
  String get mergeFailed => '映像と音声の結合に失敗しました';

  @override
  String get audioGetFailed => '音声を取得できませんでした';

  @override
  String get downloadFailed => 'ダウンロードに失敗しました';

  @override
  String shareFailed(String error) {
    return '共有に失敗しました: $error';
  }

  @override
  String exportFailedShort(String error) {
    return '書き出し失敗: $error';
  }

  @override
  String get exportEmptyRange => '書き出す区間の長さがありません';

  @override
  String get savedToPhotos => 'フォトに保存しました';

  @override
  String get exporting => '書き出し中...';

  @override
  String get saved => '保存しました';

  @override
  String get exportNoResult => '結果が返されませんでした';

  @override
  String gettingVideoQuality(String quality) {
    return '映像（$quality）を取得中...';
  }

  @override
  String get exportFallbackAudio => '高音質の音声を取れなかったので 96kbps で書き出します';

  @override
  String get exportFallbackHd => '高画質で取れなかったので 360p で書き出します';

  @override
  String get exportFallbackNoHd => '高画質の映像が無いので 360p で書き出します';

  @override
  String get exportFallbackNoAudio => '音声を取れなかったので 360p で書き出します';

  @override
  String get exportFallbackNoVideo => '映像を取れなかったので 360p で書き出します';

  @override
  String get exportFallbackMerge => '結合に失敗したので 360p で書き出します';

  @override
  String get videoAudioPrepareFailed => '映像と音声を用意できませんでした';

  @override
  String get gettingHqAudio => '高音質の音声を取得中...';

  @override
  String get gettingVideoInfo => '映像の情報を取得中...';

  @override
  String get mergingVideoAudio => '映像と音声を結合中...';

  @override
  String videoGetFailed(String error) {
    return '動画の取得に失敗しました: $error';
  }

  @override
  String qualityGetFailed(String error) {
    return '画質の取得に失敗しました: $error';
  }

  @override
  String joinedTitle(String title, int count) {
    return '$title ($count区間)';
  }

  @override
  String get saveInAppYoutubeOnly => 'アプリ内に保存できるのは YouTube の曲だけです';

  @override
  String savedInAppSubtitles(String detail) {
    return 'アプリ内に保存しました（$detail・字幕付き）';
  }

  @override
  String sectionRange(String range) {
    return '区間 $range';
  }

  @override
  String saveFailed(String error) {
    return '保存失敗: $error';
  }

  @override
  String savedInApp(String detail) {
    return 'アプリ内に保存しました（$detail）';
  }

  @override
  String get bulkNothing => '保存する曲がありません（すべて保存済み）';

  @override
  String get exportNoSource => '書き出せる動画ソースがありません';

  @override
  String get qualityNone => '保存できる画質が見つかりません';

  @override
  String get standardQualityFast => '標準（96kbps・速い）';

  @override
  String get bulkSaving => 'まとめて保存中...';

  @override
  String get preparingVideo => '動画を準備中...';

  @override
  String get saveInApp => 'アプリ内に保存';

  @override
  String get saving => '保存中...';

  @override
  String get saveTo => '保存先';

  @override
  String get highQuality => '高音質';

  @override
  String get allRegionsJoined => '全区間';

  @override
  String get saveKind => '種類';

  @override
  String get videoQuality => '画質';

  @override
  String get audioQuality => '音質';

  @override
  String get saveRange => '範囲';

  @override
  String updateMessageBeta(String version) {
    return 'v$version（テスト版）が利用可能です。\nダウンロードしてインストールしますか？';
  }

  @override
  String updateMessage(String version) {
    return 'v$version が利用可能です。\nダウンロードしてインストールしますか？';
  }

  @override
  String updateLatest(String version) {
    return '最新版です（v$version）';
  }

  @override
  String get updateCheckFailed => '更新を確認できませんでした';

  @override
  String get updateAvailable => 'アップデートがあります';

  @override
  String get download => 'ダウンロード';

  @override
  String get later => 'あとで';

  @override
  String get noPlayableStream => '再生可能なストリームがありません';

  @override
  String get preparing => '準備中...';

  @override
  String get loadingOffline => 'オフラインキャッシュを読み込み中...';

  @override
  String get loadingFromCache => 'キャッシュから読み込み中...';

  @override
  String get loadingStreamInfo => 'ストリーム情報を解析中...';

  @override
  String get preparingPlayer => 'プレーヤーを準備中...';

  @override
  String get loadingMetadata => 'メタデータを取得中...';

  @override
  String get playingNow => '再生中';

  @override
  String get loadDone => '読み込み完了';

  @override
  String get loadingTapCancel => '読込中...（タップでキャンセル）';

  @override
  String get loadTimeout => '読込タイムアウト。操作可能です。';

  @override
  String get waveformFailedShort => '波形取得失敗';

  @override
  String get wholeSongRange => '曲全体';

  @override
  String get sortLastPlayed => '聴いた日';

  @override
  String get groupByChannel => 'チャンネルごと';

  @override
  String get channelSingles => '1 曲だけのチャンネル';

  @override
  String get channelUnknown => 'チャンネル不明';

  @override
  String get channelRestoreName => '元の名前に戻す';

  @override
  String get channelName => 'チャンネル名';

  @override
  String channelFilling(int done, int total) {
    return '名前を取得中 $done / $total';
  }

  @override
  String channelSelectedOf(int selected, int count) {
    return '$selected / $count 曲';
  }

  @override
  String get unsorted => '未整理';

  @override
  String get unsortedDone => '最後の曲まで見ました';

  @override
  String unsortedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り $count 曲',
      zero: '未整理の曲はありません',
    );
    return '$_temp0';
  }

  @override
  String get untaggedOk => 'タグなしで OK';

  @override
  String get groupOpen => '開く';

  @override
  String get groupClose => '閉じる';
}
