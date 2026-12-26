import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:media_kit/media_kit.dart'
    show PlatformPlayer, Playable, Player, PlayerState, PlayerStream;
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/loop_region.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/models/tag.dart';
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/providers/mini_player_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';
import 'package:u2b_loop_app/providers/playlist_player_provider.dart';
import 'package:u2b_loop_app/providers/practice_provider.dart';
import 'package:u2b_loop_app/screens/player_screen.dart';
import 'package:u2b_loop_app/services/playback/playlist_engine.dart';
import 'package:u2b_loop_app/widgets/player/single_more_sheet.dart';
import 'package:u2b_loop_app/widgets/player/single_player_bar.dart';

class _NoStream implements PlayerStream {
  @override
  dynamic noSuchMethod(Invocation i) => switch (i.memberName) {
        #playing || #completed || #buffering => const Stream<bool>.empty(),
        #position || #duration || #buffer => const Stream<Duration>.empty(),
        #error => const Stream<String>.empty(),
        #rate || #volume => const Stream<double>.empty(),
        _ => super.noSuchMethod(i),
      };
}

class _FakePlayer implements Player {
  bool playing = false;
  double rate = 1;

  @override
  PlatformPlayer? platform;
  @override
  PlayerState get state => PlayerState(
      playing: playing, rate: rate, duration: const Duration(minutes: 3));
  @override
  final PlayerStream stream = _NoStream();
  @override
  Future<void> open(Playable playable, {bool play = true}) async =>
      playing = play;
  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> playOrPause() async => playing = !playing;
  @override
  Future<void> stop() async => playing = false;
  @override
  Future<void> seek(Duration d) async {}
  @override
  Future<void> setRate(double r) async => rate = r;
  @override
  Future<void> setVolume(double volume) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// 再生画面を「戻る」で閉じた後（ミニプレイヤー中）も、通知・PiP のボタンとイヤホン抜けが効く。
///
/// 以前は dispose の中の ref が例外になり、受け口が閉じた画面のまま残っていた
/// （通知の一時停止が効かず、イヤホンを抜いてもスピーカーから鳴り続けた）
void main() {
  const channel = 'com.u2bloop/pip';
  const codec = StandardMethodCodec();
  late Directory dir;

  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('player_close');
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    Hive.registerAdapter(PlaylistAdapter());
    Hive.registerAdapter(TagAdapter());
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
    await Hive.openBox(AppBoxes.practiceName, bytes: Uint8List(0));
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(AppBoxes.playlistsName, bytes: Uint8List(0));
    await Hive.openBox<Tag>(AppBoxes.tagsName, bytes: Uint8List(0));
  });
  tearDownAll(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  late _FakePlayer player;
  late ProviderContainer container;
  late List<LoopItem> songs;
  late List<String> sent;
  final nav = GlobalKey<NavigatorState>();

  Future<void> start(WidgetTester tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (_) async => const StandardMessageCodec().encodeMessage([null]));
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => dir.path);
    sent = [];
    messenger.setMockMethodCallHandler(const MethodChannel(channel), (c) async {
      sent.add(c.method);
      return true;
    });
    songs = [];
    for (final id in ['a', 'b', 'c']) {
      final file = File('${dir.path}/$id.mp4')..writeAsBytesSync([0]);
      final item = LoopItem(
          id: id, title: id, uri: file.path, sourceType: SourceTypes.local)
        ..setRegions([
          LoopRegion(id: 'r', name: 'サビ', pointAMs: 1000, pointBMs: 9000),
        ]);
      await AppBoxes.loopItems.put(id, item);
      songs.add(item);
    }
    player = _FakePlayer();
    container = ProviderContainer(overrides: [
      playerAProvider.overrideWithValue(player),
      playerBProvider.overrideWithValue(_FakePlayer()),
      sfxPlayerProvider.overrideWithValue(_FakePlayer()),
      // 映像の出力先はテストでは作れない
      videoControllerProvider.overrideWith((ref) => throw UnimplementedError()),
    ]);
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(navigatorKey: nav, home: const Text('home')),
    ));
  }

  /// ファイルの有無などを本当に見に行く分だけ、実時間を進める
  Future<void> settle(WidgetTester tester, [int times = 12]) async {
    for (var i = 0; i < times; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  void push(Widget screen) => unawaited(nav.currentState!
      .push(MaterialPageRoute<void>(builder: (_) => screen)));

  /// 画面の組み立て・片付けで起きた例外（映像の出力先が作れない分は除く）
  final errors = <String>[];

  void testScreen(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        errors.clear();
        final original = FlutterError.onError;
        FlutterError.onError = (d) {
          if (d.exception is! UnimplementedError) {
            errors.add(d.exceptionAsString());
          }
        };
        try {
          await start(tester);
          await body(tester);
          await tester.pumpWidget(const SizedBox());
          // 曲が残っていると、コンテナの片付け中に再生時間を保存しようとして例外になる
          container.read(loopProvider.notifier).setCurrentItem(null);
          container.dispose();
        } finally {
          FlutterError.onError = original;
        }
        expect(errors, isEmpty);
      });

  /// Android から届く呼び出し。受け口の中の例外はここで失敗にする
  Future<Object?> native(WidgetTester tester, String method, [Object? arg]) async {
    Object? result;
    var answered = false;
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel, codec.encodeMethodCall(MethodCall(method, arg)), (reply) {
      answered = true;
      if (reply != null) result = codec.decodeEnvelope(reply);
    });
    expect(answered, isTrue);
    return result;
  }

  testScreen('画面を消している間にイヤホンが抜けたら止まり、戻っても鳴り出さない', (tester) async {
    push(PlayerScreen(item: songs[0]));
    await settle(tester);
    expect(player.playing, isTrue);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await native(tester, 'onAudioNoisy');
    expect(player.playing, isFalse);
    // 裏で止められたときに鳴らし直す処理（0.5 秒後）が働かない
    await tester.pump(const Duration(seconds: 1));
    expect(player.playing, isFalse);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(player.playing, isFalse);

    nav.currentState!.pop();
    await settle(tester);
  });

  testScreen('単体再生: 閉じた後も通知の一時停止とイヤホン抜けが効く', (tester) async {
    push(PlayerScreen(item: songs[0]));
    await settle(tester);
    expect(player.playing, isTrue);

    nav.currentState!.pop();
    await settle(tester);
    expect(errors, isEmpty);
    expect(find.byType(PlayerScreen), findsNothing);
    expect(container.read(miniPlayerProvider).active, isTrue);
    expect(player.playing, isTrue, reason: '閉じても鳴り続ける');

    expect(await native(tester, 'getPlayState'), isTrue);
    await native(tester, 'onPiPAction', 'playPause');
    expect(player.playing, isFalse);
    await native(tester, 'onPiPAction', 'playPause');
    expect(player.playing, isTrue);

    sent.clear();
    await native(tester, 'onAudioNoisy');
    expect(player.playing, isFalse);
    expect(sent, contains('updatePlaybackService'));

    // もう止まっていれば何も送らない（閉じた通知がまた出てしまう）
    sent.clear();
    await native(tester, 'onAudioNoisy');
    expect(sent, isEmpty);

    await native(tester, 'onPiPChanged', true);
    expect(container.read(pipModeProvider), isTrue);
    await native(tester, 'onPiPChanged', false);
    expect(container.read(pipModeProvider), isFalse);
    await native(tester, 'onAudioDeviceChanged', 'bluetooth');
    expect(container.read(audioDeviceProvider), 'bluetooth');
  });

  testScreen('プレイリスト: 閉じた後も通知の「次へ」で進む', (tester) async {
    push(PlayerScreen(
        item: songs[0],
        playlistItems: songs,
        playlistName: 'p',
        playlistId: 'p'));
    await settle(tester);
    nav.currentState!.pop();
    await settle(tester);
    expect(errors, isEmpty);

    // 先読みが済んでいなければ待ってから進むので、返事を待たずに時間を進める
    unawaited(native(tester, 'onPiPAction', 'next'));
    await settle(tester);
    expect(container.read(playlistPlayerProvider).currentTrackIndex, 1);
    expect(container.read(miniPlayerProvider).item?.id, 'b');

    // 進行役は画面が無くても動き続けるので、プレイリストを終わらせて止める
    container.read(playlistEngineProvider).endPlaylist();
    await settle(tester);
  });

  testScreen('「動画」のオフと練習モードは、閉じたら元に戻る', (tester) async {
    push(PlayerScreen(item: songs[0]));
    await settle(tester);
    tester.widget<SinglePlayerBar>(find.byType(SinglePlayerBar)).onMore();
    await settle(tester, 4);
    tester
        .widget<SingleMoreSheet>(find.byType(SingleMoreSheet))
        .onHideVideoChanged(true);
    nav.currentState!.pop();
    await settle(tester, 4);
    expect(container.read(practiceProvider.notifier).start('a'), isTrue);
    await settle(tester, 4);
    expect(container.read(videoHiddenProvider), isTrue);
    expect(player.rate, isNot(1));

    nav.currentState!.pop();
    await settle(tester);
    expect(errors, isEmpty);
    expect(container.read(videoHiddenProvider), isFalse);
    expect(container.read(practiceProvider), isNull);
    expect(player.rate, 1);
  });

  testScreen('閉じる動きの間に別の曲を開いても、前の画面が新しい再生を止めない', (tester) async {
    push(PlayerScreen(item: songs[0]));
    await settle(tester);
    nav.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    push(PlayerScreen(item: songs[1]));
    await settle(tester);
    expect(errors, isEmpty);
    expect(find.byType(PlayerScreen), findsOneWidget);
    expect(player.playing, isTrue);
    expect(container.read(loopProvider.notifier).currentItemId, 'b');
    await native(tester, 'onPiPAction', 'playPause');
    expect(player.playing, isFalse);

    // この画面も閉じて、ミニプレイヤーに引き渡せる
    await native(tester, 'onPiPAction', 'playPause');
    nav.currentState!.pop();
    await settle(tester);
    expect(container.read(miniPlayerProvider).item?.id, 'b');
    expect(player.playing, isTrue);
  });

  testScreen('「戻る」を通らずに画面が消えたら、止めて通知も消す', (tester) async {
    push(PlayerScreen(item: songs[0]));
    await settle(tester);
    sent.clear();
    unawaited(nav.currentState!.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const Text('other'))));
    await settle(tester);
    expect(errors, isEmpty);
    expect(player.playing, isFalse);
    expect(container.read(loopProvider.notifier).currentItemId, isNull);
    expect(sent, contains('stopPlaybackService'));
  });
}
