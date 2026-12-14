import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart'
    show PlatformPlayer, Player, PlayerState, PlayerStream;
import 'package:u2b_loop_app/providers/loop_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';

class _FakeStream implements PlayerStream {
  final ended = StreamController<bool>.broadcast(sync: true);

  @override
  Stream<bool> get completed => ended.stream;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakePlayer implements Player {
  final _stream = _FakeStream();
  final calls = <String>[];

  @override
  PlatformPlayer? platform;
  @override
  PlayerState get state => const PlayerState(
      position: Duration(seconds: 60), duration: Duration(seconds: 60));
  @override
  PlayerStream get stream => _stream;
  @override
  Future<void> seek(Duration d, {bool synchronized = true}) async =>
      calls.add('seek ${d.inSeconds}');
  @override
  Future<void> play({bool synchronized = true}) async => calls.add('play');
  @override
  Future<void> pause({bool synchronized = true}) async => calls.add('pause');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);

  void finish() => _stream.ended.add(true);
}

void main() {
  late _FakePlayer player;
  late ProviderContainer c;
  late LoopNotifier loop;

  setUp(() {
    player = _FakePlayer();
    c = ProviderContainer(
        overrides: [playerProvider.overrideWithValue(player)]);
    addTearDown(c.dispose);
    loop = c.read(loopProvider.notifier);
  });

  test('全体（A も B も無い）でもループがオンなら先頭へ戻る', () {
    loop.toggleEnabled();
    player.finish();
    expect(player.calls, ['seek 0', 'play']);
  });

  test('ループがオフなら終わりで止まったまま', () {
    player.finish();
    expect(player.calls, isEmpty);
  });

  test('プレイリストでは先頭へ戻さず次へ進む', () {
    var ends = 0;
    loop
      ..onTrackEnd = (() => ends++)
      ..toggleEnabled();
    player.finish();
    expect(ends, 1);
    expect(player.calls, isEmpty);
  });

  test('A だけの区間も、プレイリストの判断が先', () {
    loop
      ..setPointA(const Duration(seconds: 10))
      ..onBPointReached = (() => true)
      ..toggleEnabled();
    player.finish();
    player.finish();
    expect(player.calls, isEmpty);
  });

  test('B が曲の終わりの区間も A へ戻る', () {
    loop
      ..setPointA(const Duration(seconds: 10))
      ..setPointB(const Duration(seconds: 60))
      ..toggleEnabled();
    player.finish();
    expect(player.calls, ['seek 10', 'play']);
  });

  test('曲の終わりでもループの間を空ける', () async {
    loop
      ..setGap(0.05)
      ..toggleEnabled();
    player.finish();
    player.finish();
    expect(player.calls, ['pause']);
    expect(c.read(loopProvider).isInGap, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(player.calls, ['pause', 'seek 0', 'play']);
    expect(c.read(loopProvider).isInGap, isFalse);
  });
}
