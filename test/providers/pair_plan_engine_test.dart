import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:media_kit/media_kit.dart' show PlatformPlayer, Player, PlayerState;
import 'package:u2b_loop_app/core/audio/pair_planner.dart';
import 'package:u2b_loop_app/core/audio/sfx_library.dart';
import 'package:u2b_loop_app/core/audio/track_shape.dart';
import 'package:u2b_loop_app/core/audio/transition_effect.dart';
import 'package:u2b_loop_app/core/audio/wave_bands.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/loop_state.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/models/playlist_track.dart';
import 'package:u2b_loop_app/models/tag.dart';
import 'package:u2b_loop_app/providers/data_provider.dart';
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';
import 'package:u2b_loop_app/providers/playlist_player_provider.dart';
import 'package:u2b_loop_app/services/playback/playlist_engine.dart';
import 'package:u2b_loop_app/services/transition_sfx.dart';
import 'package:u2b_loop_app/services/waveform_cache.dart';

class _FakePlayer implements Player {
  PlayerState _s = const PlayerState();
  int plays = 0;

  void place(Duration d, {Duration position = Duration.zero, bool playing = false}) =>
      _s = PlayerState(duration: d, position: position, playing: playing, rate: 1.0, volume: 100);

  @override
  PlayerState get state => _s;
  @override
  PlatformPlayer? platform;
  @override
  Future<void> seek(Duration d, {bool synchronized = true}) async =>
      _s = _s.copyWith(position: d);
  @override
  Future<void> play({bool synchronized = true}) async {
    plays++;
    _s = _s.copyWith(playing: true);
  }

  @override
  Future<void> pause({bool synchronized = true}) async => _s = _s.copyWith(playing: false);
  @override
  Future<void> setVolume(double v, {bool synchronized = true}) async =>
      _s = _s.copyWith(volume: v);
  @override
  Future<void> setRate(double r, {bool synchronized = true}) async => _s = _s.copyWith(rate: r);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeLoop extends StateNotifier<LoopState> implements LoopNotifier {
  _FakeLoop(super.s);
  @override
  void Function()? onTrackEnd;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeSfx implements TransitionSfx {
  @override
  Future<void> load(List<SfxClip> clips) async {}
  @override
  Future<void> stop() async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// [level]（秒 → 0〜1）の鳴りの帯域の波形（3 帯域とも同じ大きさ）
WaveBands _bandsOf(int seconds, double Function(double sec) level) {
  const step = WaveBands.defaultStepMs;
  final n = seconds * 1000 ~/ step;
  final v = Uint8List.fromList([
    for (var i = 0; i < n; i++) (level(i * step / 1000).clamp(0.0, 1.0) * 255).round(),
  ]);
  return WaveBands(stepMs: step, low: v, mid: v, high: v);
}

/// 曲の形で決めるつなぎ（PairPlanner）をエンジンが使うか
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    Hive.registerAdapter(PlaylistAdapter());
    Hive.registerAdapter(TagAdapter());
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(AppBoxes.playlistsName, bytes: Uint8List(0));
    await Hive.openBox<Tag>(AppBoxes.tagsName, bytes: Uint8List(0));
  });
  tearDownAll(() => Hive.close());

  // 前の曲: 170 秒できっぱり終わる（後ろ 9.5 秒は無音）。次の曲: 12 秒の静かなイントロ
  final outBands = _bandsOf(180, (t) => t < 170 ? 0.8 : 0.0);
  final inBands = _bandsOf(200, (t) => t < 12 ? 0.3 : 0.8);
  late _FakePlayer outP, inP;
  late ProviderContainer container;
  late PlaylistEngine engine;
  late PlaylistTrack next;

  Future<void> setUpEngine({bool bands = true, LoopState loop = const LoopState()}) async {
    await AppBoxes.loopItems.clear();
    await AppBoxes.settings.clear();
    await AppBoxes.settings.put(SettingsKeys.crossfadeBeats, 16);
    final outItem = LoopItem(
        id: 'out',
        title: 'out',
        uri: 'u',
        sourceType: SourceTypes.local,
        durationMs: 180000,
        leadingSilenceMs: 0,
        trailingSilenceMs: 9500);
    final inItem = LoopItem(
        id: 'in',
        title: 'in',
        uri: 'u',
        sourceType: SourceTypes.local,
        durationMs: 200000,
        leadingSilenceMs: 0,
        trailingSilenceMs: 0);
    await AppBoxes.loopItems.put('out', outItem);
    await AppBoxes.loopItems.put('in', inItem);
    WaveformCache.debugSetBands('out', bands ? outBands : null);
    WaveformCache.debugSetBands('in', bands ? inBands : null);
    outP = _FakePlayer()..place(const Duration(seconds: 180));
    inP = _FakePlayer()..place(const Duration(seconds: 200));
    container = ProviderContainer(overrides: [
      playerAProvider.overrideWithValue(outP),
      playerBProvider.overrideWithValue(inP),
      playerCProvider.overrideWithValue(_FakePlayer()),
      transitionSfxProvider.overrideWithValue(_FakeSfx()),
      loopProvider.overrideWith((ref) => _FakeLoop(loop)),
    ]);
    addTearDown(() {
      WaveformCache.debugSetBands('out', null);
      WaveformCache.debugSetBands('in', null);
      container.dispose();
    });
    engine = container.read(playlistEngineProvider);
    container.read(playlistPlayerProvider.notifier).loadPlaylist([outItem, inItem]);
    next = PlaylistTrack(item: inItem, itemIndex: 1);
    container.read(loopItemsProvider);
  }

  final outShape = TrackShape.of(outBands, durationMs: 180000, introSkipMs: 0, outroSkipMs: 9500)!;
  final ring = (outShape.tailEndMs - outShape.exitMs)
      .clamp(PairPlanner.minRingMs, PairPlanner.maxRingMs);

  test('きっぱり終わる曲 → 静かなイントロ: 終わりを聴かせてから、次の曲を頭から', () async {
    await setUpEngine();
    expect(outShape.ending, EndingType.hard);
    final cutMs = engine.plannedCut()!.inMicroseconds / 1000;
    expect(cutMs, closeTo(outShape.exitMs + ring, 1));
    expect(engine.crossfadeDuration.inMicroseconds / 1000, closeTo(ring, 1));
    expect(engine.effectiveStart(next), Duration.zero);
    final r = engine.recipeFor(next);
    expect(r.name, PairKind.afterEnding.label);
    expect(r.effect, TransitionEffect.none);
    expect(r.beatMatch, isFalse);
  });

  test('帯域の波形が無い曲は今までの決め方', () async {
    await setUpEngine(bands: false);
    expect(engine.recipeFor(next).name, isNot(PairKind.afterEnding.label));
  });

  test('「出入り口を選ぶ」がオフなら今までの決め方', () async {
    await setUpEngine();
    container.read(smartEntryProvider.notifier).value = false;
    expect(engine.recipeFor(next).name, isNot(PairKind.afterEnding.label));
  });

  test('AB ループ中は B 点で切る（曲の形では決めない）', () async {
    await setUpEngine(
        loop: const LoopState(
            pointA: Duration.zero, pointB: Duration(seconds: 60), enabled: true));
    expect(engine.plannedCut(), const Duration(seconds: 60));
    expect(engine.recipeFor(next).name, isNot(PairKind.afterEnding.label));
  });

  testWidgets('交差中: 次の曲は最初から 100%、前の曲は余韻を直線で下げる', (tester) async {
    await tester.runAsync(() => setUpEngine());
    final start = Duration(microseconds: (outShape.exitMs * 1000).round());
    outP.place(const Duration(seconds: 180), position: start, playing: true);
    engine.armCrossfade(next);
    await tester.pump(const Duration(milliseconds: 150));
    expect(engine.isCrossfading, isTrue);
    // 次の監視で音量を当てる
    await tester.pump(const Duration(milliseconds: 150));
    expect(inP.state.volume, 100);
    expect(inP.plays, 1);
    // 半分まで進めると前の曲は半分
    outP.place(const Duration(seconds: 180),
        position: start + Duration(microseconds: (ring * 500).round()), playing: true);
    await tester.pump(const Duration(milliseconds: 150));
    expect(outP.state.volume, closeTo(50, 3));
    engine.disarmCrossfade();
    await tester.pump(const Duration(milliseconds: 500));
  });
}
