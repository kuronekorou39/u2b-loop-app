import 'package:hive/hive.dart';

import '../../models/loop_item.dart';
import '../../models/playlist.dart';
import '../../models/tag.dart';

/// Hive の box 名と型付きアクセサ。
///
/// 以前は `Hive.box<LoopItem>('loop_items')` のようなベタ書きが50箇所以上あり、
/// 名前と型の組み合わせを間違えても実行時まで気づけなかった。
/// 新しい box を足すときはここに追加し、呼び出し側は文字列を書かないこと。
class AppBoxes {
  AppBoxes._();

  static const loopItemsName = 'loop_items';
  static const playlistsName = 'playlists';
  static const tagsName = 'tags';
  static const settingsName = 'settings';
  static const practiceName = 'practice';

  static Box<LoopItem> get loopItems => Hive.box<LoopItem>(loopItemsName);
  static Box<Playlist> get playlists => Hive.box<Playlist>(playlistsName);
  static Box<Tag> get tags => Hive.box<Tag>(tagsName);
  static Box<dynamic> get settings => Hive.box(settingsName);

  /// 練習モードの進み具合。キーは曲の ID、値は PracticeItemState.toMap()
  static Box<dynamic> get practice => Hive.box(practiceName);

  /// アプリ起動時に全boxを開く
  static Future<void> openAll() async {
    await Hive.openBox<LoopItem>(loopItemsName);
    await Hive.openBox<Playlist>(playlistsName);
    await Hive.openBox<Tag>(tagsName);
    await Hive.openBox(settingsName);
    await Hive.openBox(practiceName);
    await clearUnplayableOnce();
  }

  /// 聴いた日を記録し始めた日（初めて読んだときに決まる）。
  /// それより前に聴いた曲は、いつ聴いたか分からない
  static DateTime get playTrackingSince {
    final saved = settings.get(SettingsKeys.playTrackingSince) as int?;
    if (saved != null) return DateTime.fromMillisecondsSinceEpoch(saved);
    final now = DateTime.now();
    settings.put(SettingsKeys.playTrackingSince, now.millisecondsSinceEpoch);
    return now;
  }

  /// 印を消したときの版。上げると、もう一度だけ全部消す
  /// （1: v1.160.1 ボット確認、2: v1.161.0 子ども向けの動画が MWEB で開けるようになった）
  static const _unplayableResetVersion = 2;

  /// 曲に残っている「再生できない」の印を一度だけ全部消す（v1.160.1、v1.161.0）。
  ///
  /// YouTube がボット確認のページを返したのを、ライブラリが「動画が無い」と判断し、
  /// アプリがそれをずっと再生できない理由として曲に残していた。まとめて解析の最中など、
  /// 問い合わせが続くと起きやすく、プレイリストの曲が次々に飛ばされていた。
  /// 本当に再生できない曲は、次に開いたときにまた印が付く
  static Future<void> clearUnplayableOnce() async {
    if (settings.get(SettingsKeys.unplayableReset) == _unplayableResetVersion) {
      return;
    }
    for (final item in loopItems.values.toList()) {
      if (item.unplayableReason == null) continue;
      item.unplayableReason = null;
      await loopItems.put(item.id, item);
    }
    await settings.put(SettingsKeys.unplayableReset, _unplayableResetVersion);
  }
}

/// settings box のキー。散らばると綴り間違いに気づけないためここに集約する。
class SettingsKeys {
  SettingsKeys._();

  static const darkMode = 'dark_mode';
  static const appLanguage = 'app_language';
  static const seekStep = 'seek_step';
  static const crossfadeSeconds = 'crossfade_seconds'; // v1.94 まで（秒）。拍への移行判定にだけ使う
  static const crossfadeBeats = 'crossfade_beats';
  static const tempoMatch = 'tempo_match';
  static const mixPointAlign = 'mix_point_align';
  static const smartEntry = 'smart_entry';
  static const crossfadeCurve = 'crossfade_curve';
  static const bassSwap = 'bass_swap'; // v1.158 まで（オンオフ）。帯域の入れ替えへの移行判定にだけ使う
  static const bandSwap = 'band_swap';
  static const transitionEffect = 'transition_effect';
  static const sfxLevelDb = 'sfx_level_db';
  static const sfxOffsetMs = 'sfx_offset_ms';
  static const autoMix = 'auto_mix';
  static const djPro = 'dj_pro';
  static const volumeNorm = 'volume_norm';
  static const userVolume = 'user_volume';
  static const beatMatch = 'beat_match';
  static const showBeatLines = 'show_beat_lines';
  static const playlistBeatLines = 'playlist_beat_lines';
  static const showMixCurves = 'show_mix_curves';
  static const verseSearchStartSec = 'verse_search_start_sec';
  static const verseSearchEndSec = 'verse_search_end_sec';
  static const perfOverlay = 'perf_overlay';
  static const cacheToDocuments = 'cache_to_documents';
  static const thumbnailQueuePending = 'thumbnail_queue_pending';
  static const thumbnailQueuePaused = 'thumbnail_queue_paused';
  static const thumbnailFailedIds = 'thumbnail_failed_ids';
  static const glassBlur = 'glass_blur';
  static const tagThumbs = 'tag_thumbs';
  static const hqAudio = 'hq_audio';
  /// 映像と音声がずれたときの記録（AvSyncLog）
  static const avSyncLog = 'av_sync_log';
  static const exportQuality = 'export_quality';
  // 保存シート（SaveFlow）の前回の選択
  static const saveTarget = 'save_target';
  static const saveAudioOnly = 'save_audio_only';
  static const saveHqAudio = 'save_hq_audio';
  static const mediaCacheLimitMb = 'media_cache_limit_mb';
  static const homeItemView = 'home_item_view';

  /// 曲一覧をチャンネルごとにまとめる
  static const homeGroupByChannel = 'home_group_by_channel';

  /// 聴いた日を記録し始めた時刻（ミリ秒。[AppBoxes.playTrackingSince]）
  static const playTrackingSince = 'play_tracking_since';
  /// 旧: タグをグリッドで出すか（bool）。[homeTagView] が無いときだけ読む
  static const homeTagGrid = 'home_tag_grid';
  static const homeTagView = 'home_tag_view';
  static const homePlaylistGrid = 'home_playlist_grid';
  /// プレイリスト詳細の曲の一覧をリスト小（曲名だけ）で出すか
  static const playlistDetailCompact = 'playlist_detail_compact';
  static const tagOrderHintSeen = 'tag_order_hint_seen';
  /// 全画面のコントロールを出したままにする（上の帯のピン）
  static const fullscreenControlsPinned = 'fullscreen_controls_pinned';

  /// 解析済みの曲どうしの端（エンドカードなど）を一度見比べたか
  static const sharedEdgesScanned = 'shared_edges_scanned';

  /// 誤って残った「再生できない」の印を一度消したか（[AppBoxes.clearUnplayableOnce]）
  static const unplayableReset = 'unplayable_reset_1_160_1';

  /// デバッグモード（設定のバージョン行を 5 回タップ）と、その中のテスト版の受け取り
  static const debugMode = 'debug_mode';
  static const betaUpdates = 'beta_updates';
  static const showBeatError = 'show_beat_error';
  static const skipTrailingSilence = 'skip_trailing_silence';
}
