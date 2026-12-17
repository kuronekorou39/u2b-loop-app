import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../core/l10n.dart';
import '../core/app_navigation.dart';
import '../core/audio/energy_profile.dart';
import '../core/audio/loudness.dart';
import '../core/audio/mix_point_detector.dart';
import '../core/constants.dart';
import '../core/loop/region_edit_controller.dart';
import '../core/loop/region_sequence.dart';
import '../core/utils/app_errors.dart';
import '../core/utils/verse_detector.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/time_utils.dart';
import '../models/loop_item.dart';
import '../models/loop_state.dart';
import '../models/loop_region.dart';
import '../models/playlist_track.dart';
import '../models/video_source.dart';
import '../providers/data_provider.dart';
import '../providers/debug_mode_provider.dart';
import '../providers/loop_provider.dart';
import '../providers/loudness_scan_provider.dart';
import '../providers/mini_player_provider.dart';
import '../providers/player_provider.dart';
import '../services/playback/playlist_engine.dart';
import '../providers/playlist_player_provider.dart';
import '../services/save_flow.dart';
import '../services/playback/load_progress.dart';
import '../services/playback/mini_player_transport.dart';
import '../services/playback/pip_bridge.dart';
import '../services/playback/playlist_transport.dart';
import '../services/playback/player_loader.dart';
import '../services/playback/subtitle_loader.dart';
import '../services/playback/waveform_loader.dart';
import '../providers/subtitle_provider.dart';
import '../services/audio_analysis_service.dart';
import '../services/waveform_cache.dart';
import '../services/cache_service.dart';
import '../services/waveform_service.dart';
import '../widgets/lyrics_overlay.dart';
import '../widgets/item_tag_sheet.dart';
import '../widgets/loop/ab_edit_controls.dart';
import '../widgets/loop/ab_edit_panel.dart';
import '../widgets/loop/gap_countdown.dart';
import '../widgets/loop/loop_seekbar.dart';
import '../widgets/loop/region_panel.dart';
import '../widgets/player/dj_mix_sheet.dart';
import '../widgets/player/fullscreen_player_view.dart';
import '../widgets/player/now_playing_header.dart';
import '../widgets/player/player_wide_top_bar.dart';
import '../widgets/player/track_list.dart';
import '../widgets/player/player_more_sheet.dart';
import '../widgets/player/player_shell.dart';
import '../widgets/player/player_status_views.dart';
import '../widgets/player/playlist_bottom_bar.dart';
import '../widgets/player/playlist_seek_area.dart';
import '../widgets/player/single_more_sheet.dart';
import '../widgets/player/single_player_bar.dart';
import '../widgets/player/subtitle_language_sheet.dart';
import '../widgets/player/subtitle_toggle_button.dart';
import '../widgets/player/transition_stage.dart';
import '../widgets/player/video_player_widget.dart';
import '../widgets/practice/practice_overlay.dart';
import '../providers/practice_provider.dart';
import '../core/build_flavor.dart';
import '../core/practice/chapter_parser.dart';
import '../core/practice/region_splitter.dart';
import '../services/youtube_service.dart';
import '../core/ui/app_snack_bar.dart';
import '../core/storage/app_boxes.dart';
import '../core/utils/id_generator.dart';
import '../core/ui/app_dialogs.dart';
import '../core/ui/app_sheets.dart';
import '../core/audio/verse_ending.dart';
import '../services/tail_renderer.dart';
import '../widgets/player/first_verse_sheet.dart';

/// 汎用プレーヤー画面。単体再生・プレイリスト再生・PiP対応。
/// ミニプレイヤー中に通知・PiPから届くメディア操作の受け口。
/// PlayerScreen の dispose 後に呼ばれるため、ref や mounted に依存しないこと。
class PlayerScreen extends ConsumerStatefulWidget {
  final LoopItem item;
  final List<LoopItem>? playlistItems;
  final int initialIndex;
  final Map<String, List<String>>? regionSelections;
  final Set<String>? disabledItemIds;
  final String? playlistName;
  final String? playlistId;

  /// プレイリストの「再生」から開いたとき true。ミニプレイヤーで同じプレイリストが続いていても、
  /// スキップや区間の選び方が変わっていれば続きからではなく作り直す
  /// （ミニプレイヤーを広げたときは、途中で設定を変えていても続きのまま）
  final bool restartIfChanged;

  const PlayerScreen({
    super.key,
    required this.item,
    this.playlistItems,
    this.initialIndex = 0,
    this.regionSelections,
    this.disabledItemIds,
    this.playlistName,
    this.playlistId,
    this.restartIfChanged = false,
  });

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with WidgetsBindingObserver
    implements TransportHost {

  bool _loading = true;
  String? _loadError;

  /// 読み込みの進捗・曲を開く手順・波形は共通の部品。
  /// プレイリストの遷移（プリロード側）だけは PlaylistEngine.prepare
  final _progress = LoadProgress();
  late final _loader =
      PlayerLoader(ref, progress: _progress, isMounted: () => mounted);
  late final _waveform = WaveformLoader(ref, isMounted: () => mounted);

  /// 選んでいる区間（ミニプレイヤーから戻っても続くように provider が持つ）
  int get _activeRegionIdx => ref.read(activeRegionIndexProvider);
  set _activeRegionIdx(int index) =>
      ref.read(activeRegionIndexProvider.notifier).state = index;

  bool _compactSeekbar = false;

  // 全画面（ボタンで入る。横画面のレイアウトとは別）
  bool _isFullscreen = false;

  /// 高さに余裕のある横画面（タブレット）で、右の列の一覧を隠している
  bool _sideHidden = false;
  bool _showFullscreenOverlay = true;

  /// 全画面のシークバーを細いバーにしておくか（普段の画面の [_compactSeekbar] とは別）
  bool _fsCompactSeekbar = true;

  /// 全画面の波形の高さ（動画をなるべく隠さない）
  /// 全画面の下の板の波形と重ね表示の高さ
  static const _fullscreenSeekHeight = (wave: 72.0, mix: 120.0);
  bool _showRightDrawer = false;
  Timer? _overlayHideTimer;

  /// 全画面のコントロールを自動で隠さない（上の帯のピン。保存して次も同じ）
  bool _overlayPinned = AppBoxes.settings
      .get(SettingsKeys.fullscreenControlsPinned, defaultValue: false) as bool;
  bool _hideVideo = false;

  /// 中段パネル（プレイリスト: トラック一覧、単体: AB 区間）を開いているか。
  /// ふだんは閉じている
  bool _panelOpen = false;
  final _trackListController = ScrollController();

  /// AB 編集中。微調整の刻みは loopProvider の adjustStep
  bool _editMode = false;

  StreamSubscription<String>? _bandsSub;

  /// 帯域の波形が保存された: プレイリストの鳴っている曲か次の曲なら、ミックス点を探し直す
  void _onBandsSaved(String itemId) {
    if (!mounted || !_isPlaylist) return;
    final ps = ref.read(playlistPlayerProvider);
    final current = ps.currentTrack;
    final preloaded = _transport.preloadedIndex;
    final next = preloaded == null || preloaded >= ps.tracks.length
        ? null
        : ps.tracks[preloaded];
    for (final (track, preload) in [(current, false), (next, true)]) {
      if (track == null || track.item.id != itemId) continue;
      final waveform = _waveformCache[itemId] ??
          (preload ? null : ref.read(waveformDataProvider));
      if (waveform == null || waveform.isEmpty) continue;
      unawaited(_updateMixPoints(track, waveform, preload: preload));
    }
  }

  /// プレイリストの進行（先読み・自動遷移・手動の前後と選曲・1 番だけモードのフェード）
  late final _transport = PlaylistTransportController(
    deck: EngineTransportDeck(ref.read),
    host: this,
    isPlaylist: _isPlaylist,
  );

  // Waveform cache: itemId → waveform data
  final Map<String, List<double>> _waveformCache = {};

  LoopItem get _currentItem {
    if (_isPlaylist) {
      final track = ref.read(playlistPlayerProvider).currentTrack;
      if (track != null) return track.item;
    }
    return widget.item;
  }

  bool get _isPlaylist => widget.playlistItems != null;

  bool _wasPlayingBeforePause = false;

  /// ミニプレイヤー中（この画面の dispose 後）のプレイリスト進行と、通知・PiP のボタン。
  /// 画面と同じ PlaylistTransportController を、画面の無い受け口で動かす
  PlaylistTransportController? _miniTransport;

  /// 字幕の用意（オフライン SRT / YouTube 取得 / 言語の選び直し）
  late final _subtitles = SubtitleLoader(ref, isMounted: () => mounted);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    setPlayerScreenActive(true);
    // 帯域の波形はデコードの少しあとで保存される。鳴っている曲・次の曲のができたら、
    // 低音でミックス点を探し直す
    _bandsSub = WaveformCache.bandsChanged.listen(_onBandsSaved);
    ref.listenManual(loopProvider, (_, next) => _loopNewRegionWhenReady(next));

    // 画面表示中のネイティブからの呼び出し（PiP・通知のボタン、出力先、ヘッドホン抜き）
    PipBridge.listen(PipHandlers(
      onPiPChanged: (inPiP) =>
          ref.read(pipModeProvider.notifier).state = inPiP,
      onAction: (action) async {
        switch (action) {
          case PipAction.playPause:
            final player = ref.read(playerProvider);
            await player.playOrPause();
            // ユーザーの明示操作なので、復帰時の自動再開判定も追従させる
            _wasPlayingBeforePause = player.state.playing;
            _updatePiPPlayState();
          case PipAction.next:
            if (_isPlaylist) _transport.manualNext();
          case PipAction.prev:
            if (_isPlaylist) _transport.manualPrev();
        }
      },
      onAudioDeviceChanged: (device) =>
          ref.read(audioDeviceProvider.notifier).state = device,
      onAudioNoisy: () async {
        // ヘッドホン抜き/Bluetooth切断 → 一時停止
        final player = ref.read(playerProvider);
        if (player.state.playing) await player.pause();
        // 復帰時にスピーカーから鳴り出さないよう自動再開を無効化
        _wasPlayingBeforePause = false;
      },
      getPlayState: () => ref.read(playerProvider).state.playing,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scanPlaylistLoudness();
      // ミニプレイヤーからの復帰判定
      final miniState = ref.read(miniPlayerProvider);
      final isSameContext = miniState.item != null
          && miniState.item!.id == _currentItem.id
          && miniState.playlistId == widget.playlistId
          // スキップや区間の選び方を変えてから再生したら、続きではなく作り直す
          && (!_isPlaylist ||
              !widget.restartIfChanged ||
              ref.read(playlistPlayerProvider.notifier).matchesSource(
                  widget.playlistItems!,
                  regionSelections: widget.regionSelections,
                  disabledItemIds: widget.disabledItemIds));

      if (isSameContext) {
        // 同一コンテキスト: ロードスキップ、再生状態を復元
        final wasPlaying = miniState.wasPlaying;
        ref.read(miniPlayerProvider.notifier).clearRestoreInfo();
        // ミニプレイヤーの進行役から画面が引き継ぐ（予約済みのクロスフェードは使える）
        final engine = ref.read(playlistEngineProvider);
        engine.endSession(keepCrossfade: true);
        ref.read(loopProvider.notifier).setCurrentItem(_currentItem.id);
        _transport.setupCallbacks();
        PipBridge.setAutoPiP(
            enabled: true, isPlaylist: _isPlaylist, item: _currentItem);
        _updatePiPPlayState();
        // 進行役が先読みして予約した次曲（✓）があれば、そのまま引き継ぐ。
        // 捨てて読み直すと ✓ が消え、重ね表示も予約し直すまで前の組（1 手古い帯）になる
        final ps = ref.read(playlistPlayerProvider);
        final nextIdx = ps.peekNextTrackIndex();
        final armed = engine.armedTrack;
        final keep = _isPlaylist &&
            armed != null &&
            nextIdx != null &&
            ps.tracks[nextIdx].item.id == armed.item.id;
        if (keep) _transport.adoptPreloaded(nextIdx);
        _transport.startPreloadMonitor(keepPreload: keep);
        // iOS: トランジション中にmpvが自動pauseするため、遷移前の状態に基づいて復元
        if (wasPlaying) {
          ref.read(playerProvider).play();
        }
        setState(() {
          _loading = false;
          _loadError = null;
        });
        return;
      }

      // ミニプレイヤーが再生中: 停止してから新規ロード
      if (miniState.item != null || miniState.active) {
        ref.read(miniPlayerProvider.notifier).deactivate();
        stopAllPlayers(ref);
      }

      // 前のプレイリスト（ミニプレイヤーで続いていた分も）を打ち切る
      final engine = ref.read(playlistEngineProvider);
      _isPlaylist ? engine.endSession() : engine.endPlaylist();
      resetPlayerSlots(ref);
      ref.read(videoSourceProvider.notifier).state = null;
      ref.read(loopProvider.notifier).reset();
      ref.read(waveformDataProvider.notifier).state = null;
      ref.read(waveformLoadingProvider.notifier).state = false;
      ref.read(waveformErrorProvider.notifier).state = null;

      // Initialize playlist provider if in playlist mode
      if (_isPlaylist) {
        ref.read(playlistPlayerProvider.notifier).loadPlaylist(
              widget.playlistItems!,
              initialItemIndex: widget.initialIndex,
              regionSelections: widget.regionSelections,
              disabledItemIds: widget.disabledItemIds,
            );
      }

      _loadItem();
      // 自動PiPを有効化 + 現在の再生状態を送信
      PipBridge.setAutoPiP(
          enabled: true, isPlaylist: _isPlaylist, item: _currentItem);
      _updatePiPPlayState();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      // 画面オフ/バックグラウンド: 再生中だったら記録
      if (ref.read(playerProvider).state.playing) {
        _wasPlayingBeforePause = true;
      }
      // 画面オフでもすぐに再生再開（Foreground Serviceでプロセス保持）
      if (_wasPlayingBeforePause) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && _wasPlayingBeforePause &&
              !ref.read(playerProvider).state.playing) {
            ref.read(playerProvider).play();
          }
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      // フォアグラウンド復帰: まだ停止していたら再開
      if (_wasPlayingBeforePause && !ref.read(playerProvider).state.playing) {
        ref.read(playerProvider).play();
      }
      _wasPlayingBeforePause = false;
    }
  }

  /// 「動画」のオンオフ。PiP の小窓も同じにする（オフなら真っ黒）
  void _setHideVideo(bool hide) {
    setState(() => _hideVideo = hide);
    _publishHideVideo(hide);
  }

  void _publishHideVideo(bool hide) {
    ref.read(videoHiddenProvider.notifier).state = hide;
    if (Platform.isIOS) PipBridge.setVideoHidden(hide);
  }

  @override
  void dispose() {
    // 「動画」のオフはこの画面の間だけ（ミニプレイヤーや PiP に残さない）
    // 後始末の最中は provider を書き換えられないので、次の番に回す
    if (_hideVideo) {
      final hidden = ref.read(videoHiddenProvider.notifier);
      Future.microtask(() => hidden.state = false);
      if (Platform.isIOS) PipBridge.setVideoHidden(false);
    }
    // 練習モードは画面と一緒に終える（速度と消していた音を戻す。ミニプレイヤーへ続くときのため）
    try {
      if (ref.read(practiceProvider) != null) {
        ref.read(practiceProvider.notifier).stop();
        _transport.setBaseVolume(
            _normalizedVolume(_currentItem, ignorePractice: true));
      }
    } catch (_) {}
    WidgetsBinding.instance.removeObserver(this);
    _bandsSub?.cancel();
    setPlayerScreenActive(false);
    _progress.dispose();
    _overlayHideTimer?.cancel();
    if (_isFullscreen) {
      GestureBinding.instance.pointerRouter
          .removeGlobalRoute(_onFullscreenPointer);
    }
    _trackListController.dispose();
    _transport.dispose();
    // 全画面モード解除（バックジェスチャ等で全画面のまま離脱しても向きを戻す）
    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }

    // ミニプレイヤー有効時は再生状態を温存
    final miniActive = ref.read(miniPlayerProvider).active;

    // 自動PiP: ミニプレイヤー有効時は維持（PiP突入後にPlayerScreenに遷移する）
    if (!miniActive) {
      PipBridge.setAutoPiP(enabled: false);
      try {
        ref.read(loopProvider.notifier).setCurrentItem(null);
        stopAllPlayers(ref);
        ref.read(loopProvider.notifier).onBPointReached = null;
        ref.read(loopProvider.notifier).onTrackEnd = null;
        if (_isPlaylist) ref.read(playlistPlayerProvider.notifier).clear();
        ref.read(playlistEngineProvider).endSession();
        resetPlayerSlots(ref);
      } catch (_) {}
    }

    // dispose後もプロバイダーコンテナは生きているので、コントローラを先に捕まえておく
    final pipMode = ref.read(pipModeProvider.notifier);

    if (miniActive) {
      // ミニプレイヤー中のハンドラ。
      // PiP表示はアプリのルートが pipModeProvider を見て切り替えるので、
      // ここでは状態を伝えるだけでよい（以前はPiP突入後にPlayerScreenを
      // pushして映像に差し替えようとしていたが、PiPに入った後では手遅れで、
      // 一覧画面がそのままPiPに映っていた）。
      // 単体再生（プレイリストでない）では _miniTransport が無いので、
      // 再生/一時停止だけは直接プレイヤーを叩く
      final transport = _miniTransport;
      final engine = ref.read(playlistEngineProvider);
      final miniNotifier = ref.read(miniPlayerProvider.notifier);
      final audioDevice = ref.read(audioDeviceProvider.notifier);
      void notify() => PipBridge.notifyPlayState(
            playing: engine.activePlayer.state.playing,
            item: miniNotifier.currentState.item,
          );
      PipBridge.listen(PipHandlers(
        onPiPChanged: (inPiP) => pipMode.state = inPiP,
        onAction: (action) async {
          switch (action) {
            case PipAction.playPause:
              await engine.activePlayer.playOrPause();
              notify();
            case PipAction.next:
              await transport?.manualNext();
            case PipAction.prev:
              await transport?.manualPrev();
          }
        },
        onAudioDeviceChanged: (device) => audioDevice.state = device,
        onAudioNoisy: () async {
          // ヘッドホン抜き/Bluetooth切断 → 一時停止
          final player = engine.activePlayer;
          if (player.state.playing) await player.pause();
          notify();
        },
        getPlayState: () => engine.activePlayer.state.playing,
      ));
    } else {
      pipMode.state = false;
      PipBridge.stopListening();
    }
    _waveform.dispose();
    // ミニプレイヤー非アクティブならバックグラウンド再生停止
    if (!miniActive) {
      WakelockPlus.disable();
      PipBridge.stopPlaybackService();
    }
    super.dispose();
  }

  // =====================================================================
  // プレイリスト再生制御は PlaylistTransportController（services/playback/playlist_transport.dart）。
  // ここには画面にしか無いもの（映像・波形・字幕・区間）の受け口だけを置く
  // =====================================================================

  @override
  bool get initialLoading => _loading;

  @override
  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  bool reloadCurrent() {
    _loadItem();
    return true;
  }

  @override
  void loadTrackRegion(PlaylistTrack track) => _loadTrackRegion(track);

  @override
  void showSource(PlaylistTrack track, {String? openedUri}) {
    final item = track.item;
    ref.read(videoSourceProvider.notifier).state = VideoSource(
      type: item.isYouTube ? VideoSourceType.youtube : VideoSourceType.local,
      uri: openedUri ?? item.uri,
      title: item.title,
      videoId: item.videoId,
      thumbnailUrl: item.thumbnailUrl,
    );
  }

  /// 手元の波形（一覧からは消さない。前曲に戻ったとき、重ね表示で次曲の波形として使う）。
  /// 無ければ作る
  @override
  void showWaveform(PlaylistTrack track) {
    final item = track.item;
    final cachedWaveform = _waveformCache[item.id];
    ref.read(waveformErrorProvider.notifier).state = null;
    if (cachedWaveform != null) {
      ref.read(waveformDataProvider.notifier).state = cachedWaveform;
      ref.read(waveformLoadingProvider.notifier).state = false;
      return;
    }
    ref.read(waveformDataProvider.notifier).state = null;
    final source = ref.read(videoSourceProvider);
    if (source != null) _generateWaveform(source, item);
  }

  @override
  void endLoading() {
    if (mounted) setState(() => _loading = false);
  }

  /// 字幕（プレイリスト曲切替時）: キャッシュSRT優先、無ければネット取得
  @override
  void onTrackSwitched(PlaylistTrack track) => _subtitles.loadFor(track.item);

  @override
  void onPreloaded(PlaylistTrack track, Object? manifest,
      {required bool Function() stillCurrent}) {
    if (_waveformCache.containsKey(track.item.id)) return;
    _preloadWaveform(track, manifest as StreamManifest?, stillCurrent);
  }

  @override
  double normalizedVolume(LoopItem item) => _normalizedVolume(item);

  /// 重ね表示の次曲の波形。手元に無ければ保存済みの波形を読みに行く（1 曲につき 1 回）
  final _mixWaveformLoads = <String>{};
  List<double>? _mixWaveformFor(LoopItem item) {
    // 長い動画は波形を出さない（以前作った波形が残っていても位置がずれている）
    if (WaveformService.tooLongForWaveform(durationMs: item.durationMs)) return null;
    final cached = _waveformCache[item.id];
    if (cached != null) return cached;
    if (_mixWaveformLoads.add(item.id)) {
      WaveformCache.load(item.id).then((w) {
        if (w == null || w.isEmpty || !mounted) return;
        _waveformCache[item.id] = w;
        setState(() {});
      });
    }
    return null;
  }

  void _loadTrackRegion(PlaylistTrack track) {
    // 曲が変わったら前の曲の AB 編集は閉じる（1 番を直していたら覚える）
    if (_editMode) _rememberFirstVerse();
    _editMode = false;
    // AB区間の反映はミニプレイヤー側と共通（PlaylistEngine）
    ref.read(playlistEngineProvider).applyRegion(track);
    if (!track.hasRegion) {
      // 1番だけモード: 区間未設定のトラックに仮想B点を設定
      _applyFirstVerseCut(track);
    }
    if (track.startMs != null) {
      ref.read(playerProvider).seek(Duration(milliseconds: track.startMs!));
    }
    _transport.setupCallbacks();
    if (mounted) setState(() {});
  }

  /// 1番だけモード: この曲の 1 番の範囲を A/B にセット。
  /// 手で直した範囲（LoopItem.firstVerseAMs/BMs）があればそれを、無ければ波形から切断点を探す。
  /// AB設定済みの区間トラックには適用しない（_loadTrackRegionで分岐済み）
  void _applyFirstVerseCut(PlaylistTrack track, [int retryCount = 0]) {
    // フェードアウト監視のみキャンセル（フェードインは中断しない）
    _transport.cancelFadeOut();
    final plState = ref.read(playlistPlayerProvider);
    if (!plState.firstVerseMode) return;

    final durationMs =
        ref.read(playerProvider).state.duration.inMilliseconds;
    if (durationMs <= 0) {
      // duration未取得 → 少し待って再試行（最大5回）
      if (retryCount < 5) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _applyFirstVerseCut(track, retryCount + 1);
        });
      }
      return;
    }

    // 手で直した範囲（画面が持つ track.item は古いことがあるので保存済みの方を見る）
    final saved =
        ref.read(loopItemsProvider.notifier).byId(track.item.id) ?? track.item;
    if (saved.hasFirstVerse) {
      final a = Duration(milliseconds: saved.firstVerseAMs!);
      final notifier = ref.read(loopProvider.notifier);
      notifier.setPointA(a);
      notifier.setPointB(Duration(milliseconds: saved.firstVerseBMs!));
      if (!ref.read(loopProvider).enabled) notifier.toggleEnabled();
      // A が曲の頭でなければ A から聴かせる。交差で入ってきた曲は位置をエンジンが決めるので触らない
      final player = ref.read(playerProvider);
      if (a > Duration.zero &&
          player.state.position < a &&
          !ref.read(playlistEngineProvider).isCrossfading) {
        player.seek(a);
      }
      _transport.startFadeOutMonitor(saved.firstVerseBMs!);
      return;
    }

    // キャッシュ or プロバイダから波形を取得
    final waveform = _waveformCache[track.item.id] ??
        ref.read(waveformDataProvider);
    final range = ref.read(verseSearchRangeProvider);
    final cutMs = VerseDetector.findCutPoint(
      waveform: waveform,
      durationMs: durationMs,
      searchStartMs: range.startSec * 1000,
      searchEndMs: range.endSec * 1000,
    );

    if (cutMs != null) {
      final notifier = ref.read(loopProvider.notifier);
      notifier.setPointA(Duration.zero);
      notifier.setPointB(Duration(milliseconds: cutMs));
      if (!ref.read(loopProvider).enabled) notifier.toggleEnabled();
      _transport.startFadeOutMonitor(cutMs);
    }
  }

  /// 波形からミックス点（ドロップ / アウトロ）を求めて LoopItem に残す。
  /// 一度求めたものは使い回す（将来の手動上書きを壊さないため）。
  /// 次曲（[preload]）なら、決まった開始位置へプリロード側を取り直す
  Future<void> _updateMixPoints(PlaylistTrack track, List<double> waveform,
      {required bool preload}) async {
    final item = track.item;
    // 帯域の波形があれば低音で探す。全体の音量で探した曲は、帯域ができたら探し直す
    final bands = await WaveformCache.loadBands(item.id);
    final needPoints = (item.mixInMs == null && item.mixOutMs == null) ||
        (bands != null && item.mixPointsFromBass != true);
    // 音量の流れ（おまかせ用）と流れそのもの（入り口を選ぶ用）はミックス点より後から
    // 入ったので、点があっても無ければ求める
    final needEnergy = item.headDb == null || item.energyDb == null;
    if (!needPoints && !needEnergy) return;
    final engine = ref.read(playlistEngineProvider);
    final duration = (preload ? engine.preloadPlayer : engine.activePlayer)
        .state
        .duration;
    if (duration <= Duration.zero) return;
    // エンドカードなど、ほかの曲と共通の端は曲の音量の流れに入れない
    final songWave = item.withoutSharedEdges(waveform, duration.inMilliseconds);
    MixPoints points;
    if (needPoints) {
      points = MixPointDetector.fromWaveform(
        songWave,
        duration.inMilliseconds,
        leadingSilenceMs: item.introSkipMs,
        trailingSilenceMs: item.bodyOutroSkipMs,
      );
      if (bands != null) {
        points = MixPointDetector.withBass(bands, duration.inMilliseconds,
            fallback: points,
            leadingSilenceMs: item.introSkipMs,
            trailingSilenceMs: item.bodyOutroSkipMs);
      }
    } else {
      points = MixPoints(mixInMs: item.mixInMs, mixOutMs: item.mixOutMs);
    }
    final energy = needEnergy
        ? EnergyProfile.fromWaveform(
            songWave,
            duration.inMilliseconds,
            leadingSilenceMs: item.introSkipMs,
            trailingSilenceMs: item.bodyOutroSkipMs,
            mixInMs: points.mixInMs,
          )
        : null;
    final curve = needEnergy
        ? EnergyProfile.curve(songWave, duration.inMilliseconds)
        : null;
    if (points == MixPoints.none &&
        (energy == null || energy.isEmpty) &&
        (curve == null || curve.isEmpty)) {
      return;
    }
    await ref
        .read(loopItemsProvider.notifier)
        .saveMixPoints(item.id, points,
            energy: energy,
            energyCurve: curve,
            fromBass: needPoints ? bands != null : null);
    // Hive の box にあるのと同じインスタンスなので item 自体も更新されている
    debugPrint('[MixPoint] ${item.title}: $points ${energy ?? ''}');
    if (preload && needPoints) await engine.realignPreload(track);
  }

  /// 波形を先行生成してキャッシュに保存（fire-and-forget）
  Future<void> _preloadWaveform(PlaylistTrack track, StreamManifest? manifest,
      bool Function() stillCurrent) async {
    try {
      final item = track.item;
      final service = WaveformService();
      // プリロード側のプレイヤーは準備済みなので長さが分かる（0 なら不明として扱われる）
      final preloadDuration = ref.read(preloadPlayerProvider).state.duration;
      // 長い動画は波形を作らない
      if (WaveformService.tooLongForWaveform(
          durationMs: item.durationMs, playerDuration: preloadDuration)) {
        return;
      }
      // 解析と、帯域の波形（色の濃淡）がまだ無ければその分も PCM を受け取る
      final onPcm = await WaveformCache.pcmSinkWithBands(
          item.id,
          AudioAnalysisService.sinkFor(ref.read(loopItemsProvider.notifier), item,
              duration: preloadDuration == Duration.zero ? null : preloadDuration));
      List<double>? waveform;

      // 保存済みの波形は先に使う（重ね表示・切り替わった後の表示がデコードを待たない）。
      // 解析・帯域が要らない、またはこの起動中にもう試した曲は音声 DL ごと省く
      final saved = await WaveformCache.load(item.id);
      if (saved != null && saved.isNotEmpty) {
        // 波形は曲のものなので、世代が変わっても残す（重ね表示が使う）
        _waveformCache[item.id] = saved;
        if (stillCurrent()) {
          await _updateMixPoints(track, saved, preload: true);
        }
        if (onPcm == null || WaveformService.decodeTried(item.id)) return;
      }
      WaveformService.markDecodeTried(item.id);

      // 通信せずに使える音声（高音質の音声・自動キャッシュ・オフライン保存）があればそれで
      final localAudio = item.isYouTube && item.videoId != null
          ? await WaveformService.localAudioFor(item.videoId!,
              playingUri: CacheService.offlineVideoPath(item))
          : null;
      if (!item.isYouTube) {
        waveform =
            await service.generateForLocalFile(item.uri, 4000, onPcm: onPcm);
      } else if (localAudio != null) {
        waveform =
            await service.generateForLocalFile(localAudio, 4000, onPcm: onPcm);
      } else if (manifest != null) {
        // YouTube: 音声をダウンロードして波形生成
        final muxed = manifest.muxed.sortByVideoQuality();
        if (muxed.isNotEmpty) {
          final tempDir = await getTemporaryDirectory();
          final tempFile = File(
              '${tempDir.path}/u2b_waveform_preload_${item.id}.tmp');
          final ytService = ref.read(youtubeServiceProvider);
          final dataStream =
              ytService.yt.videos.streamsClient.get(muxed.first);
          final sink = tempFile.openWrite();
          var bytes = 0;
          final sub = dataStream.listen((chunk) {
            sink.add(chunk);
            bytes += chunk.length;
          });
          try {
            await sub.asFuture<void>().timeout(const Duration(seconds: 15));
          } on TimeoutException {
            // pass
          } finally {
            try { await sub.cancel().timeout(const Duration(seconds: 2)); } catch (_) {}
            try { await sink.flush().timeout(const Duration(seconds: 2)); } catch (_) {}
            try { await sink.close().timeout(const Duration(seconds: 2)); } catch (_) {}
          }
          if (!stillCurrent()) {
            try { await tempFile.delete(); } catch (_) {}
            return;
          }
          if (bytes > 100000) {
            try {
              waveform = await service.generateForLocalFile(tempFile.path, 4000,
                  onPcm: onPcm);
            } finally {
              try { await tempFile.delete(); } catch (_) {}
            }
          }
        } else if (item.videoId != null) {
          // 一体型が無い動画: 音声専用を落として使う
          final path = await service.prefetchAudio(
              manifest, ref.read(youtubeServiceProvider),
              videoId: item.videoId!);
          if (path != null) {
            waveform = await service.generateFromCachedAudio(path, onPcm: onPcm);
          }
        }
      }

      if (waveform != null && waveform.isNotEmpty) {
        await WaveformCache.save(item.id, waveform);
        _waveformCache[item.id] = waveform;
        if (stillCurrent()) {
          await _updateMixPoints(track, waveform, preload: true);
        }
      }
    } catch (_) {
      // 波形プリロード失敗は無視（再生時に再試行される）
    }
  }

  // --- Loading ---

  /// 曲を開く（手順は PlayerLoader）。
  /// オフライン保存があればそれを優先し、YouTube の波形用音声は裏で先読みする
  Future<void> _loadItem() async {
    _transport.cancelFade();
    _progress.begin();
    _awaitingNewRegionB = false;
    setState(() {
      _loading = true;
      _loadError = null;
      _activeRegionIdx = -1;
    });

    // Stop preload player to free resources
    try {
      ref.read(preloadPlayerProvider).stop();
    } catch (_) {}
    // 開き直すので前の曲との重ね表示も成り立たない（残していた前の曲も止める）
    ref.read(playlistEngineProvider).releaseParked();

    // Reset player state
    ref.read(videoSourceProvider.notifier).state = null;
    ref.read(loopProvider.notifier).reset();
    ref.read(waveformDataProvider.notifier).state = null;

    try {
      final item = _currentItem;
      final media = await _loader.load(item, onOpened: (m) {
        final manifest = m.manifest;
        if (manifest != null) {
          _waveform.prefetchThenGenerate(
              item, manifest, () => _generateWaveform(m.source, item));
        }
      });
      await _finishLoading(item, media.source);
    } on LoadAborted {
      // 画面を離れた
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = AppErrors.describe(e);
        });
        // プレイリストモード: 自動で次のトラックにスキップ（上限あり）
        if (_isPlaylist) {
          _transport.loadErrors++;
          if (_transport.loadErrors <
              PlaylistTransportController.maxLoadErrors) {
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted && _loadError != null) _transport.autoAdvance();
            });
          }
        }
      }
    }
  }

  /// 開けた後の画面側の仕上げ: 区間・コールバック・再生開始・字幕・波形
  Future<void> _finishLoading(LoopItem item, VideoSource source) async {
    final player = ref.read(playerProvider);

    // Setup regions / AB
    if (_isPlaylist) {
      final track = ref.read(playlistPlayerProvider).currentTrack;
      if (track != null) {
        _loadTrackRegion(track);
      }
    } else {
      _setupRegions(item);
    }

    // Setup playlist callbacks
    _transport.setupCallbacks();

    _loader.finish();
    setState(() => _loading = false);

    // 再生カウント: 現在のアイテムを設定
    ref.read(loopProvider.notifier).setCurrentItem(item.id);

    // 音量正規化（前に測ってあればこの時点で合う。無ければ波形ができたとき）
    _applyVolumeNorm(item);

    // Auto-play + バックグラウンド再生サービス開始
    player.play();
    WakelockPlus.enable();
    PipBridge.startPlaybackService(item);

    // フェードイン（自動遷移の開き直しから来た場合）と先読みの開始
    _transport.onItemLoaded();

    // Waveform（ローカルは即。YouTube は音声の先読みが済んでいれば）
    if (_waveform.shouldGenerateNow(source)) {
      _generateWaveform(source, item);
    }

    // 字幕: オフラインキャッシュがあればファイルから（通信不要）、無ければ取得
    _subtitles.loadFor(item);
  }

  /// 字幕ボタンの長押し: 言語を選ぶ（メイン / サブ）
  void _showSubtitleLanguagePicker() {
    showSubtitleLanguageSheet(
      context,
      tracks: ref.read(subtitleTracksProvider),
      mainLanguage: ref.read(subtitleLanguageProvider),
      subLanguage: ref.read(subtitleSubLanguageProvider),
      onMain: (track) =>
          _subtitles.fetch(_currentItem, language: track.languageCode),
      onSub: _subtitles.fetchSub,
      onClearSub: _subtitles.clearSub,
    );
  }

  /// 単体再生は 1 つ目の区間から（区間の登録・編集は「その他」→「AB区間」）
  void _setupRegions(LoopItem item) {
    final regions = item.effectiveRegions;
    if (regions.isEmpty) return;
    setState(() => _activeRegionIdx = 0);
    _loadRegion(regions.first);
  }

  /// 単体再生の AB 編集を始めたとき（区間を選び直したとき）の A/B。「元に戻す」で戻す先
  (Duration?, Duration?)? _singleEditStart;

  /// 単体再生の AB 編集に入る（今の A/B を「元に戻す」の戻り先として覚える）
  void _beginSingleEdit() {
    _stopPractice(); // 練習中の区間を動かすと進み具合と合わなくなる
    final loop = ref.read(loopProvider);
    _singleEditStart = (loop.pointA, loop.pointB);
    // 編集中に次の区間へ進むと、直している区間が変わってしまう
    if (loop.chainRegions) {
      ref.read(loopProvider.notifier).setChainRegions(false);
    }
    setState(() => _editMode = true);
  }

  /// 編集を始めたときの A/B に戻す（保存はしない。「保存して終了」で残る）
  void _revertSingleEdit() {
    final start = _singleEditStart;
    if (start == null) return;
    final notifier = ref.read(loopProvider.notifier);
    notifier.setPointA(start.$1);
    notifier.setPointB(start.$2);
  }

  void _loadRegion(LoopRegion region) {
    final notifier = ref.read(loopProvider.notifier);
    notifier.setPointA(region.pointAMs != null
        ? Duration(milliseconds: region.pointAMs!)
        : null);
    notifier.setPointB(region.pointBMs != null
        ? Duration(milliseconds: region.pointBMs!)
        : null);
    if (!ref.read(loopProvider).enabled && region.hasA && region.hasB) {
      notifier.toggleEnabled();
    }
  }

  void _selectRegion(int index) {
    final regions = _currentItem.effectiveRegions;
    if (index < 0 || index >= regions.length) return;
    _awaitingNewRegionB = false;
    _syncRegionFromLoop(); // 切替前に保存
    setState(() => _activeRegionIdx = index);
    _loadRegion(regions[index]);
    if (_editMode) _beginSingleEdit();
    // 練習中に選び直したら、その区間を練習する
    ref.read(practiceProvider.notifier).retarget();
    // Seek to region start
    if (regions[index].pointAMs != null) {
      ref
          .read(playerProvider)
          .seek(Duration(milliseconds: regions[index].pointAMs!));
    }
  }

  void _clearRegion() {
    _awaitingNewRegionB = false;
    _syncRegionFromLoop(); // 切替前に保存
    setState(() {
      _activeRegionIdx = -1;
      _editMode = false;
    });
    final notifier = ref.read(loopProvider.notifier);
    notifier.reset();
  }

  /// 追加した区間の A・B がそろうのを待っている（そろったらループをオンにする）
  bool _awaitingNewRegionB = false;

  void _loopNewRegionWhenReady(LoopState loop) {
    if (!_awaitingNewRegionB || !loop.hasBothPoints) return;
    if (loop.pointA! >= loop.pointB!) return;
    _awaitingNewRegionB = false;
    if (loop.enabled) return;
    // 値を変えている最中の通知なので、終わってから切り替える
    scheduleMicrotask(() {
      if (!mounted || ref.read(loopProvider).enabled) return;
      ref.read(loopProvider.notifier).toggleEnabled();
    });
  }

  /// 区間の連続再生の オン / オフ。オンにすると今の区間（無ければ最初の区間）から
  void _toggleRegionChain() {
    final notifier = ref.read(loopProvider.notifier);
    if (ref.read(loopProvider).chainRegions) {
      notifier.setChainRegions(false);
      return;
    }
    _syncRegionFromLoop();
    _saveRegions();
    final regions = _currentItem.effectiveRegions;
    final start = RegionSequence.startIndex(regions, _activeRegionIdx);
    if (start == null || !RegionSequence.canJoin(regions)) return;
    if (start == _activeRegionIdx) {
      _loadRegion(regions[start]);
    } else {
      _selectRegion(start);
    }
    notifier.setChainRegions(true);
  }

  // --- Region editing (single mode) ---

  static const _maxRegions = AppLimits.maxRegions;

  /// 区間一覧の編集ルール（RegionEditController）。状態は item の regions 本体と
  /// _activeRegionIdx で、操作のたびにこれを作って使う。
  /// その場で書き換えるので、表示用のコピー（effectiveRegions）ではなく本体リストを取る
  RegionEditController get _regionEditor => RegionEditController(
      regions: _currentItem.ensureRegions(), selected: _activeRegionIdx);

  /// 現在のループ状態を選択中の区間に同期
  void _syncRegionFromLoop() {
    if (_isPlaylist) return;
    final loop = ref.read(loopProvider);
    _regionEditor.syncFromLoop(loop.pointA, loop.pointB);
  }

  /// 区間の変更をLoopItemに保存（旧互換の pointA/B も合わせる）
  Future<void> _saveRegions() async {
    if (_isPlaylist) return;
    final item = _currentItem;
    item.setRegions(item.regions);
    await ref.read(loopItemsProvider.notifier).update(item);
  }

  void _addRegion() {
    if (_isPlaylist) return;
    _syncRegionFromLoop();
    final editor = _regionEditor;
    final position = ref.read(playerProvider).state.position;
    final region = editor.add(positionMs: position.inMilliseconds);
    if (region == null) return;

    setState(() => _activeRegionIdx = editor.selected);
    _loadRegion(region);
    _awaitingNewRegionB = true;
    _beginSingleEdit();
    _saveRegions();
  }

  /// 「追加」のメニュー
  void _showAddRegionMenu(BuildContext anchor) {
    // 先読みが済んでいれば数を出し、0 なら押せなくする（まだなら押してから調べる）
    final chapters = _knownChapters();
    AppSheets.actions(
      context,
      anchor: anchor,
      actions: [
        SheetAction(
          icon: Icons.add,
          label: context.l10n.regionAddHere,
          onTap: _addRegion,
        ),
        if (_currentItem.isYouTube && _currentItem.videoId != null)
          SheetAction(
            icon: Icons.format_list_numbered,
            label: chapters == null
                ? context.l10n.chaptersImport
                : context.l10n.chaptersImportCount(chapters.length),
            enabled: chapters == null || chapters.isNotEmpty,
            onTap: _importChapters,
          ),
        SheetAction(
          icon: Icons.view_week_outlined,
          label: context.l10n.splitWholeByBars,
          onTap: _showSongBarSplitMenu,
        ),
      ],
    );
  }

  /// 曲全体（最初の音から最後の音まで）を 1 つの区間とみなしたもの。長さが分からなければ null
  LoopRegion? _wholeSongRegion() {
    final item = _currentItem;
    final duration = ref.read(playerProvider).state.duration.inMilliseconds;
    final a = item.leadingSilenceMs ?? 0;
    final b = duration - (item.trailingSilenceMs ?? 0);
    if (duration <= 0 || b <= a) return null;
    return LoopRegion(
        id: IdGenerator.next(), name: context.l10n.wholeSong, pointAMs: a, pointBMs: b);
  }

  /// 曲全体を小節で分けて区間に足す、の選択肢（拍子 × 小節数）。
  /// [title] はチャプターが無かったときの案内に使う
  void _showSongBarSplitMenu({String? title}) {
    final whole = _wholeSongRegion();
    final tempo = whole == null ? null : _tempoForRegion(whole);
    if (whole == null || tempo == null) {
      AppToast.instance.show(AppSnackBar.info(title == null
          ? context.l10n.splitNoTempo
          : context.l10n.splitNoTempoManual(title)));
      return;
    }
    AppSheets.actions(
      context,
      title: context.l10n.splitByBarsTitled(title ?? context.l10n.wholeSong, tempo.bpm.round()),
      actions: [
        for (final meter in RegionSplitter.meters)
          for (final bars in RegionSplitter.barCounts)
            SheetAction(
              label: context.l10n.splitMeterBars(meter, bars),
              onTap: () => _addSongBars(whole, meter, bars),
            ),
      ],
    );
  }

  /// 曲全体を小節ごとに割って、区間の一覧に足す
  Future<void> _addSongBars(LoopRegion whole, int beatsPerBar, int bars) async {
    final tempo = _tempoForRegion(whole);
    if (tempo == null) return;
    final parts = RegionSplitter.bars(whole,
        periodMs: tempo.periodMs,
        beatOffsetMs: tempo.offsetMs,
        beatsPerBar: beatsPerBar,
        barsPerChunk: bars);
    if (parts.isEmpty) {
      AppToast.instance.show(AppSnackBar.info(context.l10n.splitSongTooShort));
      return;
    }
    _stopPractice();
    _syncRegionFromLoop();
    final editor = _regionEditor;
    final added = editor.addAll(parts);
    setState(() {});
    await _saveRegions();
    AppToast.instance.show(added == 0
        ? AppSnackBar.info(L10n.current.regionsAlreadyExist)
        : AppSnackBar.success(added < parts.length
            ? L10n.current.regionsAddedLimitBars(added)
            : L10n.current.regionsAdded(added)));
  }

  // --- チャプターの先読み（「追加」のメニューで数を出すため） ---

  /// 説明文を取りに行った動画。取りに行くのは動画ごとに 1 回（失敗しても先読みはやり直さない）
  String? _chapterVideoId;

  /// その動画の説明文。null = まだ・取れなかった
  String? _chapterDescription;

  /// 区間の一覧を出したときに、YouTube の曲なら説明文を裏で取っておく
  void _prefetchChapters() {
    final item = _currentItem;
    final videoId = item.videoId;
    if (_isPlaylist || !item.isYouTube || videoId == null) return;
    if (videoId == _chapterVideoId) return;
    _chapterVideoId = videoId;
    _chapterDescription = null;
    YouTubeService().getDescription(videoId).then((description) {
      if (_chapterVideoId == videoId) _chapterDescription = description;
    });
  }

  /// 先読みした説明文のチャプター。まだ・取れなかったなら null
  List<Chapter>? _knownChapters() {
    final description = _chapterDescription;
    if (description == null || _chapterVideoId != _currentItem.videoId) {
      return null;
    }
    return ChapterParser.parse(
      description,
      durationMs: ref.read(playerProvider).state.duration.inMilliseconds,
    );
  }

  /// 動画の説明文のチャプターを区間として足す（同じ A・B の区間がもうあれば足さない）
  Future<void> _importChapters() async {
    final item = _currentItem;
    final videoId = item.videoId;
    if (_isPlaylist || videoId == null) return;
    var description = _chapterVideoId == videoId ? _chapterDescription : null;
    if (description == null) {
      AppToast.instance.show(
        AppSnackBar.progress(context.l10n.chaptersChecking),
      );
      description = await YouTubeService().getDescription(videoId);
      if (!mounted || _currentItem.id != item.id) {
        AppToast.instance.hide();
        return;
      }
      if (description != null) {
        _chapterVideoId = videoId;
        _chapterDescription = description;
      }
    }
    if (description == null) {
      AppToast.instance.show(AppSnackBar.error(context.l10n.videoInfoFailed));
      return;
    }
    final chapters = ChapterParser.parse(description,
        durationMs: ref.read(playerProvider).state.duration.inMilliseconds);
    if (chapters.isEmpty) {
      // チャプターが無い動画: 代わりに小節で分ける選択肢を出す
      AppToast.instance.hide();
      _showSongBarSplitMenu(title: context.l10n.chaptersNone);
      return;
    }
    _stopPractice();
    _syncRegionFromLoop();
    final editor = _regionEditor;
    final added = editor.addAll([
      for (final c in chapters)
        LoopRegion(
          id: IdGenerator.next(),
          name: c.name,
          pointAMs: c.startMs,
          pointBMs: c.endMs,
        ),
    ]);
    setState(() {});
    await _saveRegions();
    AppToast.instance.show(added == 0
        ? AppSnackBar.info(L10n.current.chaptersAlready)
        : AppSnackBar.success(editor.canAdd
            ? L10n.current.chapterRegionsAdded(added)
            : L10n.current.chapterRegionsAddedLimit(added)));
  }

  /// 区間を同じ長さに割って置き換える
  void _splitRegion(int index, int count) => _replaceWithParts(
      index, (region) => RegionSplitter.equal(region, count),
      emptyMessage: context.l10n.regionTooShort);

  /// [index] の区間の頭で効くテンポ（1 拍の長さと、拍の格子の最初の拍）。分からなければ null。
  /// 格子が信用できない曲は拍の位置を使わず、長さだけ使う
  ({double periodMs, double? offsetMs, double bpm})? _tempoForRegion(
      LoopRegion region) {
    final a = region.pointAMs?.toDouble();
    final grid = _currentItem.beatGridAt(a);
    final bpm = grid?.bpm ?? _currentItem.bpmAt(a);
    if (bpm == null || bpm <= 0) return null;
    return (
      periodMs: 60000 / bpm,
      offsetMs: grid != null && grid.reliable ? grid.offsetMs : null,
      bpm: bpm,
    );
  }

  /// 区間を小節ごとに割って置き換える（[beatsPerBar] 拍子、[bars] 小節ずつ）
  void _splitRegionByBars(int index, int beatsPerBar, int bars) =>
      _replaceWithParts(index, (region) {
        final tempo = _tempoForRegion(region);
        if (tempo == null) return const [];
        return RegionSplitter.bars(region,
            periodMs: tempo.periodMs,
            beatOffsetMs: tempo.offsetMs,
            beatsPerBar: beatsPerBar,
            barsPerChunk: bars);
      }, emptyMessage: context.l10n.regionTooShortMore);

  void _replaceWithParts(
    int index,
    List<LoopRegion> Function(LoopRegion region) split, {
    required String emptyMessage,
  }) {
    if (index == _activeRegionIdx) _syncRegionFromLoop();
    final editor = _regionEditor;
    if (index < 0 || index >= editor.regions.length) return;
    final parts = split(editor.regions[index]);
    if (parts.isEmpty) {
      AppToast.instance.show(AppSnackBar.info(emptyMessage));
      return;
    }
    _stopPractice();
    if (!editor.replace(index, parts)) {
      AppToast.instance.show(AppSnackBar.info(
          context.l10n.splitOverLimit(parts.length)));
      return;
    }
    _awaitingNewRegionB = false;
    setState(() => _activeRegionIdx = editor.selected);
    // 選んでいた区間を割ったら、最初の 1 つをループする
    if (index == editor.selected) _loadRegion(parts.first);
    _saveRegions();
    AppToast.instance
        .show(AppSnackBar.success(context.l10n.splitDone(parts.length)));
  }

  /// 「小節で分ける」の選択肢（拍子 × 小節数）。テンポが分からない曲は理由を出す
  void _showBarSplitMenu(int index, BuildContext anchor) {
    final regions = _currentItem.effectiveRegions;
    if (index < 0 || index >= regions.length) return;
    final tempo = _tempoForRegion(regions[index]);
    if (tempo == null) {
      AppToast.instance.show(
          AppSnackBar.info(context.l10n.splitNoTempoUseEqual));
      return;
    }
    AppSheets.actions(
      context,
      anchor: anchor,
      title: context.l10n.splitByBarsBpm(tempo.bpm.round()),
      actions: [
        for (final meter in RegionSplitter.meters)
          for (final bars in RegionSplitter.barCounts)
            SheetAction(
              label: context.l10n.splitMeterBars(meter, bars),
              onTap: () => _splitRegionByBars(index, meter, bars),
            ),
      ],
    );
  }

  /// [index] の区間（と、その手前に続けて置いた区間）を手本に、後ろを曲の終わりまで同じ長さで分ける。
  /// 切れ目は音の立ち上がりに寄せる（帯域の波形があれば）。後ろにもう区間があれば、確かめてから置き換える
  Future<void> _splitFollowing(int index) async {
    if (index == _activeRegionIdx) _syncRegionFromLoop();
    final editor = _regionEditor;
    if (index < 0 || index >= editor.regions.length) return;
    final refs = RegionSplitter.referenceChain(editor.regions, index);
    final whole = _wholeSongRegion();
    if (refs.isEmpty || whole == null) return;
    final base = refs.last;
    final bands = WaveformCache.cachedBands(_currentItem.id);
    final period = _tempoForRegion(base)?.periodMs;
    // 後ろの区間（手本より後ろで始まるもの）は分け直す分に置き換える
    final later = [
      for (final r in editor.regions)
        if (!refs.contains(r) &&
            r.pointAMs != null &&
            r.pointAMs! > base.pointAMs!)
          r,
    ];
    final kept = editor.regions.length - later.length;
    final parts = RegionSplitter.follow(
      refs,
      endMs: whole.pointBMs!,
      windowMs: period == null ? 150 : (period / 4).clamp(60.0, 200.0),
      riseNear: bands?.riseNear,
      name: (i) => RegionEditController.defaultName(kept + i),
    );
    if (parts.isEmpty) {
      AppToast.instance.show(AppSnackBar.info(context.l10n.splitFollowNothing));
      return;
    }
    if (later.isNotEmpty) {
      final ok = await AppDialogs.confirm(
        context,
        title: context.l10n.splitFollow,
        message: context.l10n.splitFollowReplace(later.length),
        confirmLabel: context.l10n.replaceVerb,
      );
      if (!ok || !mounted) return;
    }
    _stopPractice();
    for (var i = editor.regions.length - 1; i >= 0; i--) {
      if (later.contains(editor.regions[i])) editor.delete(i);
    }
    final added = editor.addAll(parts);
    _awaitingNewRegionB = false;
    setState(() => _activeRegionIdx = editor.selected);
    final current = editor.current;
    if (current != null) _loadRegion(current);
    await _saveRegions();
    AppToast.instance.show(
      AppSnackBar.success(
        added < parts.length
            ? L10n.current.chapterRegionsAddedLimit(added)
            : L10n.current.regionsAdded(added),
      ),
    );
  }

  void _renameRegion(int index) async {
    final regions = _currentItem.effectiveRegions;
    if (index < 0 || index >= regions.length) return;
    final name = await _showRegionNameDialog(regions[index].name);
    if (name == null) return;
    setState(() => _regionEditor.rename(index, name));
    _saveRegions();
  }

  /// 削除（最後の 1 つも消せる。区間なし = 全体を再生）
  void _deleteRegion(int index) async {
    final regions = _currentItem.effectiveRegions;
    if (index < 0 || index >= regions.length) return;
    final ok = await AppDialogs.confirmDelete(context,
        message: context.l10n.regionDeleteConfirm(regions[index].name));
    if (!ok || !mounted) return;
    _stopPractice();
    final editor = _regionEditor;
    if (!editor.delete(index)) return;
    _awaitingNewRegionB = false;
    setState(() {
      _activeRegionIdx = editor.selected;
      if (editor.current == null) _editMode = false;
    });
    final current = editor.current;
    if (current != null) {
      _loadRegion(current);
    } else {
      ref.read(loopProvider.notifier).reset();
    }
    _saveRegions();
  }

  Future<String?> _showRegionNameDialog(String initial) =>
      AppDialogs.prompt(context,
          title: context.l10n.regionName,
          initialValue: initial,
          hintText: context.l10n.regionNameHint,
          maxLength: AppLimits.regionNameMaxLength);

  /// 区間の行の ⋮・長押しから。行の脇（[anchor]）に出す
  void _showRegionMenu(int index, BuildContext anchor) {
    final regions = _currentItem.effectiveRegions;
    if (index < 0 || index >= regions.length) return;
    AppSheets.actions(
      context,
      anchor: anchor,
      title: regions[index].name,
      actions: [
        SheetAction(
          icon: Icons.edit,
          label: context.l10n.rename,
          onTap: () => _renameRegion(index),
        ),
        if (RegionSequence.isPlayable(regions[index]))
          SheetAction(
            icon: Icons.splitscreen_outlined,
            label: context.l10n.splitEqually,
            onTap: () => AppSheets.actions(
              context,
              anchor: anchor,
              title: context.l10n.splitEquallyOf(regions[index].name),
              actions: [
                for (final n in RegionSplitter.counts)
                  SheetAction(
                    label: context.l10n.splitIntoN(n),
                    onTap: () => _splitRegion(index, n),
                  ),
              ],
            ),
          ),
        if (RegionSequence.isPlayable(regions[index]))
          SheetAction(
            icon: Icons.view_week_outlined,
            label: context.l10n.splitByBars,
            onTap: () => _showBarSplitMenu(index, anchor),
          ),
        if (RegionSequence.isPlayable(regions[index]))
          SheetAction(
            icon: Icons.east,
            label: context.l10n.splitFollow,
            onTap: () => _splitFollowing(index),
          ),
        SheetAction(
          icon: Icons.clear,
          label: context.l10n.clearAb,
          onTap: () => _clearRegionPoints(index),
        ),
        SheetAction(
          icon: Icons.delete_outline,
          label: context.l10n.delete,
          destructive: true,
          onTap: () => _deleteRegion(index),
        ),
      ],
    );
  }

  /// 区間の A・B を未設定に戻す（区間そのものは残す）
  Future<void> _clearRegionPoints(int index) async {
    final regions = _currentItem.effectiveRegions;
    if (index < 0 || index >= regions.length) return;
    final ok = await AppDialogs.confirm(context,
        title: context.l10n.clearAb,
        message: context.l10n.clearAbConfirm(regions[index].name),
        confirmLabel: context.l10n.clear,
        destructive: true);
    if (!ok || !mounted) return;
    _stopPractice();
    if (index == _activeRegionIdx) {
      ref.read(loopProvider.notifier).reset();
      _syncRegionFromLoop();
    } else {
      final region = _currentItem.ensureRegions()[index];
      region.pointAMs = null;
      region.pointBMs = null;
    }
    setState(() {});
    _saveRegions();
  }

  /// 編集モード終了時にAB値を保存
  void _finishEdit() {
    _awaitingNewRegionB = false;
    _syncRegionFromLoop();
    _saveRegions();
    _rememberFirstVerse();
    setState(() => _editMode = false);
  }

  // --- PiP ---

  void _enterPiP() async {
    _updatePiPPlayState();
    try {
      if (await PipBridge.enterPiP(_currentItem)) return;
    } catch (e) {
      debugPrint('enterPiP failed: $e');
    }
    if (mounted) {
      AppToast.instance.show(
        AppSnackBar.info(context.l10n.pipFailed),
      );
    }
  }

  void _updatePiPPlayState() =>
      PipBridge.updatePlayState(ref.read(playerProvider).state.playing);

  // --- Export ---

  /// 保存シート（アプリ内に保存 / 端末に書き出し）。AB があれば区間か曲全体かを選べる。
  /// 単体再生・全画面・プレイリスト再生中（今の曲）で共通
  Future<void> _showExportDialog({bool fullTrack = false}) async {
    final item = _currentItem;
    final loop = ref.read(loopProvider);
    final hasRange = !fullTrack && loop.hasBothPoints;
    String? rangeText;
    if (hasRange) {
      final durationSec =
          (loop.pointB!.inMilliseconds - loop.pointA!.inMilliseconds).abs() /
              1000;
      rangeText = '${TimeUtils.formatShort(loop.pointA!)}'
          ' - ${TimeUtils.formatShort(loop.pointB!)}'
          ' (${durationSec.toStringAsFixed(1)}s)';
    }
    // 全区間をつなぐのは単体再生だけ
    if (!_isPlaylist) _syncRegionFromLoop();
    final regions = _isPlaylist ? const <LoopRegion>[] : item.effectiveRegions;
    final joinedText = RegionSequence.canJoin(regions)
        ? '${context.l10n.joinRegions(RegionSequence.ranges(regions).length)}'
            ' (${TimeUtils.formatShort(Duration(milliseconds: RegionSequence.totalMs(regions)))})'
        : null;
    final choice = await SaveFlow.showSheet(context,
        title: item.title,
        rangeText: rangeText,
        joinedText: joinedText,
        offline: SaveFlow.canSaveOffline(item));
    if (choice == null || !mounted) return;
    if (choice.joinRegions) {
      await SaveFlow.runJoined(
        context,
        item: item,
        choice: choice,
        ranges: RegionSequence.ranges(regions),
        playingUri: ref.read(videoSourceProvider)?.uri,
      );
      return;
    }
    final duration = ref.read(playerProvider).state.duration.inMilliseconds;
    final whole = choice.wholeTrack || !hasRange;
    await SaveFlow.run(
      context,
      ref,
      item: item,
      choice: choice,
      startMs: whole ? 0 : loop.pointA!.inMilliseconds,
      endMs: whole
          ? (duration > 0 ? duration : null)
          : loop.pointB!.inMilliseconds,
      playingUri: ref.read(videoSourceProvider)?.uri,
    );
  }

  // --- Waveform ---

  void _retryWaveform() {
    final source = ref.read(videoSourceProvider);
    if (source != null) _generateWaveform(source, _currentItem);
  }

  /// 波形を作って provider に流し（手順は WaveformLoader）、
  /// できたら 1 番だけモードの切断点・ミックス点・音量正規化を更新する。
  /// [item] は開いたときの曲（先読みが終わる頃には次の曲に進んでいることがある）
  Future<void> _generateWaveform(VideoSource source, LoopItem item) async {
    final waveform = await _waveform.generate(source, item);
    if (waveform == null || !mounted) return;
    _waveformCache[item.id] = waveform;
    if (_isPlaylist) {
      final track = ref.read(playlistPlayerProvider).currentTrack;
      if (track != null && !track.hasRegion) {
        _applyFirstVerseCut(track);
      }
      if (track != null) {
        unawaited(_updateMixPoints(track, waveform, preload: false));
      }
    }
    // 波形を作ったときに曲の大きさも測って保存される。まだこの曲なら音量に反映する
    final nowPlaying = _isPlaylist
        ? ref.read(playlistPlayerProvider).currentTrack?.item.id == item.id
        : _currentItem.id == item.id;
    if (nowPlaying) _applyVolumeNorm(item);
  }

  /// 音量正規化がオンなら、その曲の大きさ（保存されている最新の値）に合わせた音量。オフなら 100
  double _normalizedVolume(LoopItem item, {bool ignorePractice = false}) {
    // 練習モードの「見本なし」: 再生は続けたまま音だけ消す（B の検出をそのまま使う）
    if (!ignorePractice && (ref.read(practiceProvider)?.mutes ?? false)) {
      return 0;
    }
    final user = ref.read(userVolumeProvider);
    if (!ref.read(volumeNormProvider)) return user;
    final latest = ref.read(loopItemsProvider.notifier).byId(item.id) ?? item;
    return Loudness.volumeFor(latest.loudnessDb, base: user);
  }

  /// [_normalizedVolume] を今のプレイヤーに反映する（フェード中は上限だけ更新）
  void _applyVolumeNorm(LoopItem item) =>
      _transport.setBaseVolume(_normalizedVolume(item));



  // --- Track context menu ---

  /// トラックの行の ⋮・長押しから。行の脇（[anchor]）に出す
  void _showTrackMenu(int trackIndex, PlaylistTrack track, BuildContext anchor) {
    final isCurrent =
        ref.read(playlistPlayerProvider).currentTrackIndex == trackIndex;
    AppSheets.actions(
      context,
      anchor: anchor,
      title: track.displayName,
      actions: [
        if (!isCurrent)
          SheetAction(
            icon: Icons.play_arrow,
            label: context.l10n.skipToSong,
            onTap: () => _transport.selectTrack(trackIndex),
          ),
        SheetAction(
          icon: Icons.label_outline,
          label: context.l10n.editTags,
          onTap: () => ItemTagSheet.show(context, ref, track.item),
        ),
        if (widget.playlistId != null)
          SheetAction(
            icon: Icons.playlist_remove,
            label: context.l10n.removeFromPlaylist,
            destructive: true,
            onTap: () => _removeTrackFromPlaylist(trackIndex, track),
          ),
      ],
    );
  }

  void _removeTrackFromPlaylist(int trackIndex, PlaylistTrack track) async {
    // プレイリスト詳細のスワイプ削除と同じく確認してから
    final ok = await AppDialogs.confirmDelete(context,
        message: context.l10n.removeFromPlaylistConfirm(track.item.title));
    if (!ok || !mounted) return;
    final isCurrent =
        ref.read(playlistPlayerProvider).currentTrackIndex == trackIndex;

    final removed = ref
        .read(playlistPlayerProvider.notifier)
        .removeTrack(trackIndex);
    if (!removed) return;

    // プリロード状態をリセット（インデックスがずれるため）
    _transport.cancelPreload();

    if (widget.playlistId != null) {
      await ref
          .read(playlistsProvider.notifier)
          .removeItem(widget.playlistId!, track.item.id);
    }

    // 再生中トラックを削除した場合: 次のトラックにスキップ
    if (isCurrent) {
      final newTrack = ref.read(playlistPlayerProvider).currentTrack;
      if (newTrack != null) {
        _transport.cancelFade();
        _loadItem();
      }
    }

    if (mounted) {
      AppToast.instance.show(
        AppSnackBar.success(context.l10n.removedTitle(track.item.title)),
      );
    }
  }

  // --- Playlist panel (inline) ---

  /// 曲リストの中身（TrackList）。[dense] は全画面ドロワー用（行を詰め、送らない）
  Widget _buildTrackList({bool dense = false, double bottomInset = 0}) {
    return TrackList(
      controller: dense ? null : _trackListController,
      dense: dense,
      bottomInset: bottomInset,
      preloadingIndex: _transport.preloadingIndex,
      preloadedIndex: _transport.preloadedIndex,
      playlistId: widget.playlistId,
      onSelect: _transport.selectTrack,
      onMenu: _showTrackMenu,
    );
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    // 再生状態の同期: PiP + 通知コントローラー
    ref.listen(playingProvider, (_, next) {
      PipBridge.notifyPlayState(
          playing: next.valueOrNull ?? false, item: _currentItem);
    });
    // 音量のスライダー・ミュート: 今の曲の正規化をかけてプレイヤーへ（フェード中は上限だけ）
    ref.listen(userVolumeProvider, (_, _) => _applyVolumeNorm(_currentItem));
    ref.listen(practiceProvider.select((s) => s?.mutes ?? false),
        (_, _) => _applyVolumeNorm(_currentItem));
    // 鳴っている曲の大きさが裏で測れたら、すぐ合わせる
    ref.listen(
        loopItemsProvider.select((l) =>
            l.where((i) => i.id == _currentItem.id).firstOrNull?.loudnessDb),
        (_, _) => _applyVolumeNorm(_currentItem));
    // プレイリストの曲が決まったら（開いたとき・曲が増えたとき）、残りを測る
    ref.listen(playlistPlayerProvider.select((s) => s.tracks.length),
        (_, _) => _scanPlaylistLoudness());

    // 全画面のまま次の曲へ進んで、動画の縦横が替わったとき
    ref.listen(videoIsPortraitProvider, (_, _) {
      if (_isFullscreen) _lockFullscreenOrientation();
    });

    // PiP中は映像をアプリのルートが描くので、ここでは何も描かない。
    // Videoウィジェットを2つ積むと media_kit のコントローラを取り合うため。
    // （この画面自体は Offstage で生かされたままなので状態は失われない）
    if (ref.watch(pipModeProvider)) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    // Watch playlist provider for reactivity
    final plState = _isPlaylist ? ref.watch(playlistPlayerProvider) : null;
    final displayTitle = _isPlaylist
        ? (plState?.currentTrack?.displayName ?? _currentItem.title)
        : _currentItem.title;

    // 再生中はガラス風: AppBar を透明にして背景を上まで通し、
    // 曲名は動画の下に出すので AppBar にはプレイリスト名だけ（単体は空）。
    // 全画面と横レイアウトは AppBar を置かない（横は PlayerShell の topBar がその代わり）
    final glassLook = !_isFullscreen;
    final showAppBar = !_isFullscreen && !(isLandscape && glassLook);

    return PopScope(
      // 全画面中の「戻る」は全画面の解除（画面は閉じない）
      canPop: !_isFullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          // 単体再生で AB を編集中に戻ったら、「保存して終了」と同じく残す
          if (_editMode && !_isPlaylist) _finishEdit();
          _activateMiniPlayer();
        } else if (_isFullscreen) {
          _exitFullscreen();
        }
      },
      child: Scaffold(
      extendBodyBehindAppBar: glassLook,
      appBar: !showAppBar
          ? null
          : AppBar(
        backgroundColor: glassLook ? Colors.transparent : null,
        surfaceTintColor: glassLook ? Colors.transparent : null,
        centerTitle: glassLook,
        title: glassLook
            ? Text(
                widget.playlistName ?? '',
                style: textTheme.labelMedium!
                    .copyWith(color: textTheme.bodySmall!.color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isPlaylist && widget.playlistName != null)
              Text(
                widget.playlistName!,
                style: textTheme.labelSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Text(
              displayTitle,
              style: textTheme.bodyLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: _buildAppBarActions(),
      ),
      // 読み込み中も失敗時も画面は再生画面のまま。動画枠だけが状態を映す（[_stageStatus]）
      body: _buildPlayerView(bottomInset),
    ),
    );
  }

  /// 動画枠に出す待ち状態。読み込み中は進捗、失敗なら再試行。どちらでもなければ null
  Widget? get _stageStatus {
    if (_loading) {
      return PlayerLoadingStage(
        item: _currentItem,
        progress: _progress.progress,
        status: _progress.status,
      );
    }
    if (_loadError != null) {
      return PlayerErrorView(
        message: _loadError!,
        stoppedByRepeatedErrors:
            _isPlaylist &&
                _transport.loadErrors >= PlaylistTransportController.maxLoadErrors,
        onRetry: () {
          _transport.loadErrors = 0;
          _loadItem();
        },
        onSkip: _isPlaylist
            ? () {
                _transport.loadErrors = 0;
                _transport.autoAdvance();
              }
            : null,
      );
    }
    return null;
  }

  void _activateMiniPlayer() {
    final item = _currentItem;
    final plState = _isPlaylist ? ref.read(playlistPlayerProvider) : null;
    ref.read(miniPlayerProvider.notifier).activate(
      item: item,
      playlistItems: widget.playlistItems,
      initialIndex: plState?.currentTrackIndex ?? widget.initialIndex,
      regionSelections: widget.regionSelections,
      disabledItemIds: widget.disabledItemIds,
      playlistName: widget.playlistName,
      playlistId: widget.playlistId,
    );

    // プレイリストモード: dispose 後も動く進行役を立てる（画面側のコールバックと置き換わる）。
    // ref.read は dispose 後に使えないので、provider コンテナに生き続けるものをここで渡す
    if (_isPlaylist) {
      // 先読み済みの次曲（✓）は進行役に引き継ぐ（読み直さない）。読み込み中の分は
      // 画面と一緒に止まるので、進行役が自分で読みに行く
      _miniTransport = startMiniTransport(
        ProviderScope.containerOf(context, listen: false).read,
        preloadedIndex: _transport.preloadedIndex,
      );
    }
  }

  // =====================================================================
  // 横画面レイアウト
  // =====================================================================

  /// 全画面の向き。縦長の動画は縦のまま（横にすると小さくしか映らない）
  void _lockFullscreenOrientation() =>
      SystemChrome.setPreferredOrientations(ref.read(videoIsPortraitProvider)
          ? const [DeviceOrientation.portraitUp]
          : const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]);

  /// 全画面に入る（動画の全画面ボタンから）。動画に合う向きに固定して没入表示にする。
  /// 端末を横に回しただけでは入らない（横画面は [PlayerShell] の横レイアウト）
  void _enterFullscreen() {
    _lockFullscreenOrientation();
    setState(() {
      _isFullscreen = true;
      _showFullscreenOverlay = true;
    });
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _resetOverlayTimer();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onFullscreenPointer);
  }

  /// 全画面で画面のどこか（デッキの板も含む）に触れている間は、コントロールを隠さない。
  /// デッキの板は Overlay に出るので、画面の木の Listener では拾えない
  void _onFullscreenPointer(PointerEvent e) {
    if (e is PointerDownEvent && _showFullscreenOverlay) _resetOverlayTimer();
  }

  /// 全画面を解除する（解除ボタン・ダブルタップ・戻る）。向きの固定を外すだけなので、
  /// 端末を横に持ったままなら横レイアウト、縦に戻せば縦レイアウトになる
  void _exitFullscreen() {
    if (!_isFullscreen) return;
    setState(() {
      _isFullscreen = false;
      _showRightDrawer = false;
    });
    _overlayHideTimer?.cancel();
    GestureBinding.instance.pointerRouter
        .removeGlobalRoute(_onFullscreenPointer);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _toggleFullscreenOverlay() {
    setState(() => _showFullscreenOverlay = !_showFullscreenOverlay);
    if (_showFullscreenOverlay) _resetOverlayTimer();
  }

  void _resetOverlayTimer() {
    _overlayHideTimer?.cancel();
    if (_overlayPinned) return;
    _overlayHideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showFullscreenOverlay = false);
    });
  }

  /// 全画面のコントロールのピン: 留めると自動で消えない（タップで隠すことはできる）
  void _toggleOverlayPin() {
    setState(() => _overlayPinned = !_overlayPinned);
    AppBoxes.settings.put(SettingsKeys.fullscreenControlsPinned, _overlayPinned);
    _resetOverlayTimer();
  }

  /// 全画面の右ドロワー（モード別）。一覧と最小限の操作だけ。
  /// AB 編集はここではせず、全画面を解除して横レイアウト（縦と同じ部品）で行う
  Widget _buildFullscreenDrawer(double bottomInset) {
    if (_isPlaylist) {
      final plState = ref.watch(playlistPlayerProvider);
      return Column(
        children: [
          FullscreenPlaylistControls(
            onShuffle: _transport.isPreloading ? null : _toggleShuffle,
            onRepeat: _cycleRepeatMode,
            onPrev: plState.hasPrev && !_transport.trackLoading
                ? _transport.manualPrev
                : null,
            onNext: plState.hasNext && !_transport.trackLoading
                ? _transport.manualNext
                : null,
            onMore: _showMoreSheet,
          ),
          Expanded(child: _buildTrackList(dense: true, bottomInset: bottomInset)),
        ],
      );
    }

    // 単体再生: ループ ON/OFF・編集・書出しの行 + 区間の一覧
    ref.watch(activeRegionIndexProvider);
    final regions = _currentItem.effectiveRegions;
    final hasSource = ref.watch(videoSourceProvider) != null;
    return FullscreenRegionDrawer(
      regions: regions,
      activeIndex: _activeRegionIdx,
      loop: ref.watch(loopProvider),
      durationMs: ref.watch(durationProvider).valueOrNull?.inMilliseconds,
      waveform: ref.watch(waveformDataProvider),
      bottomInset: bottomInset,
      onToggleLoop:
          hasSource ? ref.read(loopProvider.notifier).toggleEnabled : null,
      onToggleChain: hasSource && RegionSequence.canJoin(regions)
          ? _toggleRegionChain
          : null,
      // 編集・区間追加は全画面では出さない（押すと全画面が解除されて編集の板が出ていた）
      onExport: SaveFlow.canSave(_currentItem)
          ? ({required fullTrack}) => _showExportDialog(fullTrack: fullTrack)
          : null,
      onSelectAll: _clearRegion,
      onSelect: _selectRegion,
      onMenu: _showRegionMenu,
    );
  }

  /// 全画面（FullscreenPlayerView）。コントロールの表示とドロワーの開閉はこの State が持つ
  Widget _buildFullscreenView(double bottomInset) {
    // 練習中の全画面: 画面いっぱいの動画に練習の表示だけを重ねる（叩くとミス。
    // ふだんのコントロールは出さず、再生・全画面の解除は右上のボタン）
    final practice = _isPlaylist ? null : ref.watch(practiceProvider);
    if (practice != null) {
      return ColoredBox(
        color: Colors.black,
        child: PracticeOverlay(
          session: practice,
          fullscreen: true,
          inset: MediaQuery.viewPaddingOf(context),
          onToggleFullscreen: _exitFullscreen,
          video: _hideVideo
              ? null
              : const VideoPlayerWidget(useAspectRatio: false),
        ),
      );
    }
    final plState = _isPlaylist ? ref.watch(playlistPlayerProvider) : null;
    final idx = plState?.currentTrackIndex;
    final subParts = <String>[
      ..._currentItem.musicInfoParts,
      if (plState != null)
        idx != null ? '${idx + 1} / ${plState.trackCount}' : '- / ${plState.trackCount}',
    ];
    return FullscreenPlayerView(
      title: _isPlaylist
          ? (plState?.currentTrack?.displayName ?? _currentItem.title)
          : _currentItem.title,
      subtitle: subParts.join('  ·  '),
      isPlaylist: _isPlaylist,
      onPrev: plState != null && plState.hasPrev && !_transport.trackLoading
          ? _transport.manualPrev
          : null,
      onNext: plState != null && plState.hasNext && !_transport.trackLoading
          ? _transport.manualNext
          : null,
      bottomInset: bottomInset,
      showOverlay: _showFullscreenOverlay,
      overlayPinned: _overlayPinned,
      onToggleOverlayPin: _toggleOverlayPin,
      drawerOpen: _showRightDrawer,
      drawer: _buildFullscreenDrawer(bottomInset),
      onToggleOverlay: _toggleFullscreenOverlay,
      onToggleDrawer: () =>
          setState(() => _showRightDrawer = !_showRightDrawer),
      onExit: _exitFullscreen,
      onSubtitleLongPress: _showSubtitleLanguagePicker,
      onRetryWaveform: _retryWaveform,
      onMore: _isPlaylist ? _showMoreSheet : _showSingleMoreSheet,
      // 普段と同じシークバー（時刻の行で波形の開閉・DJ）。全画面は低めの波形
      seekbar: _isPlaylist
          ? _playlistSeekArea(_fullscreenSeekHeight, fullscreen: true)
          : _singleSeekbar(_fullscreenSeekHeight.wave, fullscreen: true),
    );
  }

  /// 縦の AppBar と横レイアウトの topBar で同じ操作: 字幕切替・PiP
  List<Widget> _buildAppBarActions() => [
        // 字幕モード切替（タップ: OFF→カラオケ→リリクス→OFF、長押し: 言語選択）
        SubtitleToggleButton(onLongPress: _showSubtitleLanguagePicker),
        if (Platform.isAndroid || Platform.isIOS)
          IconButton(
            icon: const Icon(Icons.picture_in_picture_alt,
                size: AppIconSizes.ml),
            onPressed: _enterPiP,
            tooltip: context.l10n.pip,
          ),
      ];

  /// 横レイアウトで AppBar の代わりに動画の上へ出す 1 行（プレイリスト名 + 同じ操作）
  Widget _buildWideTopBar() => PlayerWideTopBar(
        title: widget.playlistName ?? '',
        actions: _buildAppBarActions(),
      );

  /// 横レイアウトの AB 編集の板（動画の上）。縦ではコントローラーの中に出す同じ部品
  Widget _buildWideEditPanel(Widget controls, {String? subtitle}) {
    return AbEditPanel(
      key: const ValueKey('abEditPanel'),
      title: context.l10n.editAb,
      subtitle: subtitle,
      child: controls,
    );
  }

  /// 波形（wave）と重ね表示（mix）の高さ。重ね表示は 2 曲ぶんなので波形より高く
  /// （波形の上は空いている）。縦は 120 / 180（プレイリスト）。横は右の列の高さが
  /// 足りないので、画面の高さに合わせて低くする（コントローラーがスクロールしないように。
  /// 詰めたコントローラーはシーク領域を除いて 140、時刻行と細いバーで 60 ほど）
  ({double wave, double mix}) _seekHeight(bool wide) {
    if (!wide) return (wave: 120, mix: 180);
    final h = MediaQuery.sizeOf(context).height;
    if (h < 380) return (wave: 64, mix: 104);
    if (h < 440) return (wave: 84, mix: 132);
    if (h < 560) return (wave: 104, mix: 160);
    return (wave: 120, mix: 180);
  }

  /// シークバーの開閉（細いバー ⇄ 波形）。全画面は別に覚える（細いバーで始める）
  void _toggleCompactSeekbar(bool fullscreen) => setState(() {
        if (fullscreen) {
          _fsCompactSeekbar = !_fsCompactSeekbar;
        } else {
          _compactSeekbar = !_compactSeekbar;
        }
      });

  /// プレイリストのシークバー（波形・重ね表示・DJ）。縦横の画面と全画面で同じもの
  Widget _playlistSeekArea(({double wave, double mix}) height,
      {bool fullscreen = false}) {
    return PlaylistSeekArea(
      compact: fullscreen ? _fsCompactSeekbar : _compactSeekbar,
      waveHeight: height.wave,
      mixHeight: height.mix,
      // 全画面でコントロールが隠れている間はデッキも隠す
      hideDeck: _isFullscreen && !_showFullscreenOverlay,
      onToggleCompact: () => _toggleCompactSeekbar(fullscreen),
      onRetryWaveform: _retryWaveform,
      onReplayPrevious: _transport.replayPreviousFrom,
      waveformFor: _mixWaveformFor,
      titleFor: (item) => item.title,
    );
  }

  /// 単体再生のシークバー（波形・追従）。縦横の画面と全画面で同じもの
  Widget _singleSeekbar(double height, {bool fullscreen = false}) {
    final item = _currentItem;
    return LoopSeekbar(
      compact: fullscreen ? _fsCompactSeekbar : _compactSeekbar,
      onToggleCompact: () => _toggleCompactSeekbar(fullscreen),
      allowMarkerDrag: _editMode,
      onRetryWaveform: _retryWaveform,
      barHeight: height,
      // 保存された最新の曲（開いたあとに裏で解析が終わっても線が出るように）
      beatItem: ref.watch(loopItemsProvider
              .select((l) => l.where((i) => i.id == item.id).firstOrNull)) ??
          item,
    );
  }

  Widget _buildPlayerView(double bottomInset) {
    // 全画面はボタンで入る別物。端末の向きだけでは入らない
    if (_isFullscreen) return _buildFullscreenView(bottomInset);
    final wide =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    // プレイリスト・単体とも同じ骨組み（PlayerShell。横画面は左右に分かれる）。
    // 違うのは曲名行のチップ・中段のパネル・コントローラーの中身だけ。
    // 横画面では AB 編集ブロックをコントローラーに入れず（高さが足りない）、
    // パネルと同じ場所（動画の上）に板で出す
    // 高さに余裕のある横画面（タブレット）は、一覧を右の列に出したままにする
    final roomy = wide && PlayerShell.isRoomyWide(MediaQuery.sizeOf(context));
    // 右の列の一覧は、一覧のボタンで隠せる（動画とコントローラーが画面の幅いっぱいに広がる）
    final panelOpen = roomy ? !_sideHidden : _panelOpen;
    void toggleList() => roomy
        ? setState(() => _sideHidden = !_sideHidden)
        : _setPanelOpen(!panelOpen);
    void openList() =>
        roomy ? setState(() => _sideHidden = false) : _setPanelOpen(true);
    if (_isPlaylist) {
      final plState = ref.watch(playlistPlayerProvider);
      final nextIdx = _transport.upcomingIndex;
      // AB 編集（「その他」→「AB区間を編集」）用
      final plLoop = ref.watch(loopProvider);
      final plNotifier = ref.read(loopProvider.notifier);
      final plHasSource = ref.watch(videoSourceProvider) != null;
      final item = plState.currentTrack?.item;
      final currentIdx = plState.currentTrackIndex;
      final subParts = <String>[
        ...?item?.musicInfoParts,
        currentIdx != null
            ? '${currentIdx + 1} / ${plState.trackCount}'
            : '- / ${plState.trackCount}',
      ];
      final plEditBlock = AbEditControls(
        loop: plLoop,
        step: plLoop.adjustStep,
        onStepChanged: plNotifier.setStep,
        onSeek: _seekTo,
        onPointA: plNotifier.setPointA,
        onPointB: plNotifier.setPointB,
        onSwap: plNotifier.swapPoints,
        onSetA: plHasSource
            ? () => plNotifier.setPointA(ref.read(playerProvider).state.position)
            : null,
        onSetB: plHasSource
            ? () => plNotifier.setPointB(ref.read(playerProvider).state.position)
            : null,
      );
      final nextChip = nextIdx != null
          ? NextTrackChip(
              track: plState.tracks[nextIdx],
              onTap: openList,
            )
          : null;
      return PlayerShell(
        item: _currentItem,
        wide: wide,
        topBar: wide ? _buildWideTopBar() : null,
        video: _stageStatus ??
            (_hideVideo
                ? null
                : TransitionStage(
                    currentItem: _currentItem,
                    onFullscreen: _enterFullscreen,
                  )),
        // 次の曲: 縦は曲名の下の行の右、横は右の列の上
        header: NowPlayingHeader(
          title: plState.currentTrack?.displayName ?? '',
          subtitle: subParts.join('  ·  '),
          chip: wide ? null : nextChip,
        ),
        wideChip: wide && !roomy ? nextChip : null,
        side: roomy ? _buildTrackListPanel() : null,
        sideHidden: _sideHidden,
        panel: _panelOpen && !roomy
            ? _buildTrackListPanel()
            : wide && _editMode
                ? _buildWideEditPanel(plEditBlock,
                    subtitle: plState.currentTrack?.displayName)
                : null,
        controller: PlaylistBottomBar(
          seekbar: _playlistSeekArea(_seekHeight(wide)),
          listOpen: panelOpen,
          shuffle: plState.shuffle,
          onShuffle: _transport.isPreloading ? null : _toggleShuffle,
          repeatMode: plState.repeatMode,
          onRepeat: _cycleRepeatMode,
          onPrev: plState.hasPrev && !_transport.trackLoading
              ? _transport.manualPrev
              : null,
          onNext: plState.hasNext && !_transport.trackLoading
              ? _transport.manualNext
              : null,
          onMore: _showMoreSheet,
          onToggleList: toggleList,
          firstVerse: plState.firstVerseMode,
          onToggleFirstVerse: _toggleFirstVerseMode,
          onEditFirstVerse: _editFirstVerse,
          editing: _editMode,
          onFinishEdit: _finishEdit,
          onSetA: plHasSource
              ? () => plNotifier.setPointA(ref.read(playerProvider).state.position)
              : null,
          onSetB: plHasSource
              ? () => plNotifier.setPointB(ref.read(playerProvider).state.position)
              : null,
          onRegister: plLoop.hasBothPoints
              ? () => _saveCurrentAbAsRegion(
                  plLoop.pointA!.inMilliseconds, plLoop.pointB!.inMilliseconds)
              : null,
          editBlock: wide ? null : plEditBlock,
        ),
      );
    }

    // 単体再生: 区間チップ・区間パネル・単体用コントローラー
    ref.watch(activeRegionIndexProvider);
    final loop = ref.watch(loopProvider);
    final notifier = ref.read(loopProvider.notifier);
    final hasSource = ref.watch(videoSourceProvider) != null;
    final regions = _currentItem.effectiveRegions;
    final activeRegion =
        _activeRegionIdx >= 0 && _activeRegionIdx < regions.length
            ? regions[_activeRegionIdx]
            : null;
    final item = _currentItem;
    final practice = ref.watch(practiceProvider);
    final duration = ref.watch(durationProvider).valueOrNull;
    final subParts = <String>[
      ...item.musicInfoParts,
      if (duration != null && duration > Duration.zero)
        TimeUtils.formatShort(duration),
    ];
    final String regionText;
    if (activeRegion == null) {
      regionText = context.l10n.wholeSong;
    } else if (_editMode) {
      regionText = context.l10n.regionEditing(activeRegion.name);
    } else {
      final playable = RegionSequence.playableIndexes(regions);
      final order = loop.chainRegions
          ? '${playable.indexOf(_activeRegionIdx) + 1}/${playable.length}  '
          : '';
      regionText =
          '$order${activeRegion.name}  ${TimeUtils.formatShortNullable(loop.pointA)} - ${TimeUtils.formatShortNullable(loop.pointB)}';
    }

    final regionChip = HeaderChip(
      leading: Icon(
        activeRegion == null
            ? Icons.all_inclusive
            : loop.chainRegions
                ? Icons.playlist_play
                : Icons.repeat,
        size: AppIconSizes.s,
        color: AppTheme.accentGreen,
      ),
      label: loop.chainRegions ? context.l10n.chainShort : context.l10n.regionShort,
      text: regionText,
      onTap: openList,
    );

    final editBlock = AbEditControls(
      loop: loop,
      step: loop.adjustStep,
      onStepChanged: notifier.setStep,
      onSeek: _seekTo,
      onPointA: notifier.setPointA,
      onPointB: notifier.setPointB,
      onSwap: notifier.swapPoints,
      onSetA: hasSource
          ? () => notifier.setPointA(ref.read(playerProvider).state.position)
          : null,
      onSetB: hasSource
          ? () => notifier.setPointB(ref.read(playerProvider).state.position)
          : null,
    );

    return PlayerShell(
      item: item,
      wide: wide,
      topBar: wide ? _buildWideTopBar() : null,
      video: _stageStatus ??
          _practiceStage(
            practice,
            _hideVideo
                ? null
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      VideoPlayerWidget(
                        item: item,
                        useAspectRatio: false,
                        onFullscreen: _enterFullscreen,
                      ),
                      const LyricsOverlay(),
                      // 練習中は練習の表示の側が出す（映像を隠す覆いの上に）
                      if (practice == null) const GapCountdown(),
                    ],
                  ),
          ),
      // いまの区間: 縦は曲名の下の行の右、横は右の列の上
      header: NowPlayingHeader(
        title: item.title,
        subtitle: subParts.join('  ·  '),
        chip: wide ? null : regionChip,
      ),
      wideChip: wide && !roomy ? regionChip : null,
      side: roomy ? _buildRegionPanel(regions) : null,
      sideHidden: _sideHidden,
      panel: _panelOpen && !roomy
          ? _buildRegionPanel(regions)
          : wide && _editMode
              ? _buildWideEditPanel(editBlock, subtitle: activeRegion?.name)
              : null,
      controller: SinglePlayerBar(
        seekbar: _singleSeekbar(wide ? _seekHeight(true).wave : 72),
        regionsOpen: panelOpen,
        loop: loop,
        onToggleLoop: notifier.toggleEnabled,
        editing: _editMode,
        canEdit: activeRegion != null,
        practicing: practice != null,
        onStopPractice: _stopPractice,
        onToggleRegions: toggleList,
        onEdit: _beginSingleEdit,
        onFinishEdit: _finishEdit,
        // 編集を始めたときから A/B を動かしていれば「元に戻す」
        onRevert: _singleEditStart != null &&
                (_singleEditStart!.$1 != loop.pointA ||
                    _singleEditStart!.$2 != loop.pointB)
            ? _revertSingleEdit
            : null,
        onMore: _showSingleMoreSheet,
        onSetA: hasSource
            ? () => notifier.setPointA(ref.read(playerProvider).state.position)
            : null,
        onSetB: hasSource
            ? () => notifier.setPointB(ref.read(playerProvider).state.position)
            : null,
        editBlock: wide ? null : editBlock,
      ),
    );
  }

  /// 単体再生の「その他」シート
  void _showSingleMoreSheet() {
    SingleMoreSheet.show(
      context,
      SingleMoreSheet(
        onExport: SaveFlow.canSave(_currentItem)
            ? () => _showExportDialog(
                fullTrack: !ref.read(loopProvider).hasBothPoints)
            : null,
        hideVideo: _hideVideo,
        onHideVideoChanged: _setHideVideo,
        showPractice: !BuildFlavor.store && ref.read(debugModeProvider),
        practicing: ref.read(practiceProvider) != null,
        onTogglePractice: RegionSequence.playableIndexes(
                    _currentItem.effectiveRegions)
                .isNotEmpty
            ? _togglePractice
            : null,
      ),
    );
  }

  // --- 練習モード（単体再生） ---

  /// 練習中は動画枠を練習の表示で包む（枠全体がミスのタップ領域）。
  /// 動画を非表示にしていても、叩く場所が要るので枠は出す
  Widget? _practiceStage(PracticeSession? practice, Widget? video) =>
      practice == null
          ? video
          : PracticeOverlay(
              session: practice,
              video: video,
              onToggleFullscreen: _enterFullscreen,
            );

  void _stopPractice() => ref.read(practiceProvider.notifier).stop();

  Future<void> _togglePractice() async {
    final practice = ref.read(practiceProvider.notifier);
    if (ref.read(practiceProvider) != null) {
      practice.stop();
      return;
    }
    // いまの A・B を区間に保存してから（練習は保存された区間を読む）
    _awaitingNewRegionB = false;
    _syncRegionFromLoop();
    await _saveRegions();
    if (!mounted) return;
    if (_editMode) setState(() => _editMode = false);
    if (!practice.start(_currentItem.id)) {
      AppToast.instance.show(AppSnackBar.info(context.l10n.noPlayableRegion));
    }
  }

  /// 開閉できる AB 区間の一覧（共通部品）。行: 全体 / 各区間
  Widget _buildRegionPanel(List<LoopRegion> regions) {
    _prefetchChapters();
    return RegionPanel(
      key: const ValueKey('regionPanel'),
      regions: regions,
      selectedIndex: _activeRegionIdx,
      showAll: true,
      onSelectAll: _clearRegion,
      onSelect: _selectRegion,
      onMenu: _showRegionMenu,
      onAdd: regions.length < _maxRegions ? _addRegion : null,
      onAddMenu: _showAddRegionMenu,
      durationMs: ref.watch(durationProvider).valueOrNull?.inMilliseconds,
      waveform: ref.watch(waveformDataProvider),
      chainOn: ref.watch(loopProvider).chainRegions,
      onToggleChain: ref.watch(videoSourceProvider) != null &&
              RegionSequence.canJoin(regions)
          ? _toggleRegionChain
          : null,
    );
  }

  /// 中段パネル（プレイリスト: トラック一覧、単体: AB 区間）の開閉。
  /// トラック一覧は開いたら再生中の曲が上の方に来るように送る
  void _setPanelOpen(bool open) {
    if (open == _panelOpen) return;
    setState(() => _panelOpen = open);
    if (!open || !_isPlaylist) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_trackListController.hasClients) return;
      final idx = ref.read(playlistPlayerProvider).currentTrackIndex ?? 0;
      final target = ((idx - 1) * TrackList.rowHeight)
          .clamp(0.0, _trackListController.position.maxScrollExtent);
      _trackListController.jumpTo(target);
    });
  }

  /// 開閉できるトラック一覧（動画の上に重ねるガラス板）
  Widget _buildTrackListPanel() => TrackListPanel(list: _buildTrackList());

  void _showMoreSheet() {
    PlayerMoreSheet.show(
      context,
      PlayerMoreSheet(
        onToggleVolumeNorm: _toggleVolumeNorm,
        // AB 編集の UI は全画面には無い（横レイアウトの板）ので、全画面なら解除してから
        onEditAb: () {
          _exitFullscreen();
          _startPlaylistAbEdit();
        },
        onDjMix: () => DjMixSheet.show(context),
        onSave: SaveFlow.canSave(_currentItem) ? _showExportDialog : null,
        hideVideo: _hideVideo,
        onHideVideoChanged: _setHideVideo,
      ),
    );
  }

  void _toggleShuffle() {
    ref.read(playlistPlayerProvider.notifier).toggleShuffle();
    _transport.onShuffleToggled();
  }

  void _cycleRepeatMode() {
    ref.read(playlistPlayerProvider.notifier).cycleRepeatMode();
    // プリロード済みの次曲が変わった場合のみ捨てる（読み直しは定期チェックで）
    _transport.onRepeatChanged();
  }

  void _toggleFirstVerseMode() {
    ref.read(playlistPlayerProvider.notifier).toggleFirstVerseMode();
    final plState = ref.read(playlistPlayerProvider);
    final track = plState.currentTrack;
    if (track != null && !track.hasRegion) {
      if (plState.firstVerseMode) {
        _applyFirstVerseCut(track);
      } else {
        _transport.cancelFade();
        ref.read(loopProvider.notifier).reset();
      }
    }
  }

  /// 音量正規化がオンなら、プレイリストのまだ測っていない曲の大きさを裏で測る
  void _scanPlaylistLoudness() {
    if (!_isPlaylist || !ref.read(volumeNormProvider)) return;
    ref.read(loudnessScanProvider.notifier).start(
        ref.read(playlistPlayerProvider).tracks.map((t) => t.item));
  }

  void _toggleVolumeNorm() {
    final current = ref.read(volumeNormProvider);
    ref.read(volumeNormProvider.notifier).value = !current;
    if (current) {
      ref.read(loudnessScanProvider.notifier).stop();
    } else {
      _scanPlaylistLoudness();
    }
    final item = _isPlaylist
        ? ref.read(playlistPlayerProvider).currentTrack?.item
        : _currentItem;
    if (item == null) return;
    // オン: 測ってあれば即反映、無ければ波形を作り直して測る（できたときに反映）。
    // オフ: 100 に戻す（_normalizedVolume がオフなら 100 を返す）
    _applyVolumeNorm(item);
    if (!current && _normalizedVolume(item) == 100.0 && item.loudnessDb == null) {
      final source = ref.read(videoSourceProvider);
      if (source != null) _generateWaveform(source, item);
    }
  }

  void _seekTo(Duration time) => ref.read(playerProvider).seek(time);

  /// プレイリストモード（縦）: コントローラーに AB 編集ブロックを出す。
  /// 変更は即ループに反映され、「区間として登録」で LoopItem に残せる。
  /// B が無いときは曲末を B にして始める（ダイアログ時代と同じ）
  void _startPlaylistAbEdit() {
    final loop = ref.read(loopProvider);
    final notifier = ref.read(loopProvider.notifier);
    if (!loop.hasA) notifier.setPointA(Duration.zero);
    if (!loop.hasB) {
      final total = ref.read(playerProvider).state.duration;
      if (total > Duration.zero) notifier.setPointB(total);
    }
    final started = ref.read(loopProvider);
    _editStartPoints = (started.pointA, started.pointB);
    _editTrack = ref.read(playlistPlayerProvider).currentTrack;
    setState(() {
      _editMode = true;
      _panelOpen = false;
    });
  }

  /// AB 編集を始めたときの A/B（閉じたときに直したかどうかを見る）
  (Duration?, Duration?)? _editStartPoints;

  /// AB 編集を始めた曲（閉じる前に次の曲へ進んでも、直した曲に覚えさせる）
  PlaylistTrack? _editTrack;

  /// 1番モード中に AB を直して閉じたら、この曲の 1 番として覚える（次回からそれを使う）。
  /// 区間として登録すると 1 番モードでないふつうの再生まで狭まるので、それとは別に持つ
  void _rememberFirstVerse() {
    final start = _editStartPoints;
    final track = _editTrack;
    _editStartPoints = null;
    _editTrack = null;
    if (!_isPlaylist) return;
    if (!ref.read(playlistPlayerProvider).firstVerseMode ||
        track == null ||
        track.hasRegion) {
      return;
    }
    final loop = ref.read(loopProvider);
    if (!loop.hasBothPoints) return;
    if (start != null && start.$1 == loop.pointA && start.$2 == loop.pointB) return;

    final items = ref.read(loopItemsProvider.notifier);
    final id = track.item.id;
    final before = items.byId(id);
    final prevA = before?.firstVerseAMs, prevB = before?.firstVerseBMs;
    final b = loop.pointB!.inMilliseconds;
    unawaited(items.saveFirstVerse(id,
        aMs: loop.pointA!.inMilliseconds, bMs: b));
    final stillCurrent =
        ref.read(playlistPlayerProvider).currentTrack?.item.id == id;
    if (stillCurrent) _transport.startFadeOutMonitor(b);
    AppToast.instance.show(AppSnackBar.action(
      context.l10n.verseSaved,
      label: context.l10n.undo,
      onPressed: () async {
        await items.saveFirstVerse(id, aMs: prevA, bMs: prevB);
        if (!mounted) return;
        final current = ref.read(playlistPlayerProvider).currentTrack;
        if (current?.item.id == id) _applyFirstVerseCut(current!);
      },
    ));
  }

  /// 「1番」の長押し: 今の曲の 1 番の終わりを波形の上で直す（自動で探す範囲もここで変えられる）。
  /// 覚えたら 1 番モードも入れる
  Future<void> _editFirstVerse() async {
    final track = ref.read(playlistPlayerProvider).currentTrack;
    if (track == null) return;
    if (track.hasRegion) {
      AppToast.instance.show(
          AppSnackBar.info(context.l10n.verseNotUsedWithRegion));
      return;
    }
    final player = ref.read(playerProvider);
    final durationMs = player.state.duration.inMilliseconds;
    if (durationMs <= 0) return;
    final items = ref.read(loopItemsProvider.notifier);
    final saved = items.byId(track.item.id) ?? track.item;
    final rangeBefore = ref.read(verseSearchRangeProvider);
    final result = await FirstVerseSheet.show(
      context,
      title: saved.title,
      waveform: _waveformCache[saved.id] ?? ref.read(waveformDataProvider),
      durationMs: durationMs,
      startMs: saved.firstVerseAMs ?? 0,
      manualEndMs: saved.firstVerseBMs,
      positionMs: player.state.position.inMilliseconds,
      ending: saved.verseEnding,
      onEnding: ref.read(crossfadeProvider) > 0
          ? (ending) => unawaited(_saveVerseEnding(saved, ending))
          : null,
    );
    if (!mounted) return;
    final firstVerse = ref.read(playlistPlayerProvider).firstVerseMode;
    switch (result) {
      case FirstVerseSave(:final endMs):
        await items.saveFirstVerse(saved.id,
            aMs: saved.firstVerseAMs ?? 0, bMs: endMs);
        if (!mounted) return;
        if (firstVerse) {
          _applyFirstVerseCut(track);
        } else {
          _toggleFirstVerseMode();
        }
        AppToast.instance
            .show(AppSnackBar.success(context.l10n.verseSaved));
      case FirstVerseReset():
        await _resetFirstVerse();
      case null:
        // 自動で探す範囲だけ変えたなら、自動の曲は探し直す
        if (firstVerse &&
            !saved.hasFirstVerse &&
            ref.read(verseSearchRangeProvider) != rangeBefore) {
          _applyFirstVerseCut(track);
        }
    }
  }

  /// この曲の 1 番の終わり方を保存する。エコー・残響は端末にある音声から作るので、
  /// 無い曲はふだんの重ね方になることを知らせる
  Future<void> _saveVerseEnding(LoopItem item, VerseEnding ending) async {
    await ref.read(loopItemsProvider.notifier).saveVerseEnding(item.id, ending);
    if (ending.effect == null || await TailRenderer.sourceFor(item) != null) return;
    AppToast.instance.show(
        AppSnackBar.info(L10n.current.verseNoLocalAudio));
  }

  /// この曲の 1 番を自動（波形から探す）に戻す
  Future<void> _resetFirstVerse() async {
    final track = ref.read(playlistPlayerProvider).currentTrack;
    if (track == null) return;
    await ref
        .read(loopItemsProvider.notifier)
        .saveFirstVerse(track.item.id);
    if (!mounted) return;
    // 自動では切る位置が無い曲（曲全体が 1 番）もあるので、手で決めた A/B を先に消す
    if (!track.hasRegion && ref.read(playlistPlayerProvider).firstVerseMode) {
      ref.read(loopProvider.notifier).reset();
    }
    _applyFirstVerseCut(track);
    AppToast.instance
        .show(AppSnackBar.success(context.l10n.verseAutoRestored));
  }

  /// 現在のAB区間をLoopItemのリージョンとして保存
  Future<void> _saveCurrentAbAsRegion(int aMs, int bMs) async {
    final track = ref.read(playlistPlayerProvider).currentTrack;
    if (track == null) return;

    final item = track.item;
    final name = await _showRegionNameDialog(context.l10n.firstVerse);
    if (name == null) return;

    final region = LoopRegion(
      id: IdGenerator.child(item.id, 'r'),
      name: name,
      pointAMs: aMs,
      pointBMs: bMs,
    );
    // 旧 AB 値しか無い曲なら先にそれを区間へ昇格させてから足す（他の画面と同じ経路）
    item.setRegions([...item.ensureRegions(), region]);
    await ref.read(loopItemsProvider.notifier).update(item);
    if (!mounted) return;

    // 現在のトラックをこの区間に切り替えるか確認
    final replace = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.regionSaved),
        content: Text(context.l10n.regionSavedSwitch(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.saveOnly),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.switchTo),
          ),
        ],
      ),
    );

    if (replace == true && mounted) {
      // 現在のトラックのAB区間を登録した区間に切り替え
      final notifier = ref.read(loopProvider.notifier);
      notifier.setPointA(Duration(milliseconds: aMs));
      notifier.setPointB(Duration(milliseconds: bMs));
      if (!notifier.currentState.enabled) notifier.toggleEnabled();
      ref.read(playerProvider).seek(Duration(milliseconds: aMs));
    }
  }

}
