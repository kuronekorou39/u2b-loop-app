import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:media_kit/media_kit.dart'
    show Media, PlatformPlayer, Playable, Player, PlayerState, PlayerStream;
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';
import 'package:u2b_loop_app/widgets/player/triage_stage.dart';

class _NoStream implements PlayerStream {
  @override
  dynamic noSuchMethod(Invocation i) => i.isGetter
      ? switch (i.memberName) {
          #playing || #completed || #buffering => const Stream<bool>.empty(),
          #position || #duration || #buffer => const Stream<Duration>.empty(),
          #error => const Stream<String>.empty(),
          _ => super.noSuchMethod(i),
        }
      : super.noSuchMethod(i);
}

class _FakePlayer implements Player {
  final calls = <String>[];
  bool playing = false;

  @override
  PlatformPlayer? platform;
  @override
  PlayerState get state =>
      PlayerState(playing: playing, duration: const Duration(minutes: 3));
  @override
  final PlayerStream stream = _NoStream();
  @override
  Future<void> open(Playable playable, {bool play = true}) async =>
      calls.add('open ${(playable as Media).uri.split('/').last}');
  @override
  Future<void> play() async {
    playing = true;
    calls.add('play');
  }

  @override
  Future<void> pause() async {
    playing = false;
    calls.add('pause');
  }

  @override
  Future<void> stop() async {
    playing = false;
    calls.add('stop');
  }

  @override
  Future<void> seek(Duration d) async {}
  @override
  Future<void> setRate(double rate) async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// 未整理の画面の再生: 開いて鳴らす・続けて送った曲は開かない・閉じたら止まる
void main() {
  late Directory dir;
  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('triage');
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    Hive.registerAdapter(PlaylistAdapter());
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(AppBoxes.playlistsName, bytes: Uint8List(0));
  });
  tearDownAll(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  late _FakePlayer player;
  late ProviderContainer container;

  Future<void> show(WidgetTester tester, LoopItem? item) async {
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
            body: item == null
                ? const SizedBox()
                : SingleChildScrollView(child: TriageStage(item: item))),
      ),
    ));
  }

  Future<LoopItem> song(String id) async {
    final file = File('${dir.path}/$id.mp4')..writeAsBytesSync([0]);
    final item = LoopItem(
        id: id, title: id, uri: file.path, sourceType: SourceTypes.local);
    await AppBoxes.loopItems.put(id, item);
    return item;
  }

  void setUpPlayers(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (_) async => const StandardMessageCodec().encodeMessage([null]));
    player = _FakePlayer();
    container = ProviderContainer(overrides: [
      playerAProvider.overrideWithValue(player),
      playerBProvider.overrideWithValue(_FakePlayer()),
      sfxPlayerProvider.overrideWithValue(_FakePlayer()),
      // 映像の出力先はテストでは作れない
      videoControllerProvider.overrideWith((ref) => throw UnimplementedError()),
    ]);
  }

  /// ファイルの有無などを本当に見に行く分だけ、実時間を進める
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('開いて鳴らし、続けて送った曲は開かず、閉じたら止める', (tester) async {
    setUpPlayers(tester);
    final a = await song('a');
    final b = await song('b');
    final c = await song('c');
    await show(tester, a);
    await settle(tester);
    tester.takeException(); // 映像の出力先の分
    expect(player.calls, containsAllInOrder(['open a.mp4', 'play']));
    expect(container.read(loopProvider.notifier).currentItemId, 'a');

    player.calls.clear();
    await show(tester, b);
    await tester.pump(const Duration(milliseconds: 100));
    expect(player.calls, contains('stop'), reason: '前の曲はすぐ止める');
    await show(tester, c);
    await settle(tester);
    tester.takeException();
    expect(player.calls.where((e) => e.startsWith('open')), ['open c.mp4']);
    expect(container.read(loopProvider.notifier).currentItemId, 'c');

    player.calls.clear();
    await show(tester, null);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(player.calls, ['stop']);
    expect(container.read(loopProvider.notifier).currentItemId, isNull);
    container.dispose();
  });

  testWidgets('イヤホンが抜けたら一時停止', (tester) async {
    setUpPlayers(tester);
    await show(tester, await song('a'));
    await settle(tester);
    tester.takeException();
    expect(player.playing, isTrue);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'com.u2bloop/pip',
        const StandardMethodCodec()
            .encodeMethodCall(const MethodCall('onAudioNoisy')),
        (_) {});
    expect(player.playing, isFalse);
    await show(tester, null);
    container.dispose();
  });

  testWidgets('アプリが裏に回ったら一時停止', (tester) async {
    setUpPlayers(tester);
    await show(tester, await song('a'));
    await settle(tester);
    tester.takeException();
    player.calls.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(player.calls, ['pause']);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await show(tester, null);
    container.dispose();
  });
}
