import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/core/utils/request_pacing.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/providers/channel_fill_provider.dart';
import 'package:u2b_loop_app/providers/data_provider.dart';

/// チャンネル名を裏で集める係: 1 件ずつ間隔を空け、取れない・つながらないときも止まり方を守る
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    Hive.registerAdapter(PlaylistAdapter());
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
    await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(AppBoxes.playlistsName, bytes: Uint8List(0));
  });
  tearDownAll(() => Hive.close());

  Future<void> put(String id,
          {String? channel, String? custom, String? status, String? videoId}) =>
      AppBoxes.loopItems.put(
        id,
        LoopItem(
          id: id,
          title: id,
          uri: '',
          sourceType: SourceTypes.youtube,
          videoId: videoId ?? id,
          channelName: channel,
          customChannel: custom,
          fetchStatus: status,
        ),
      );

  setUp(() async {
    await AppBoxes.settings.clear();
    await AppBoxes.loopItems.clear();
  });

  late List<Duration> waits;
  late DateTime clock;

  (ProviderContainer, ChannelFillNotifier) job(FetchChannelName fetch) {
    waits = [];
    clock = DateTime(2026, 12, 25);
    final c = ProviderContainer(overrides: [
      channelFillProvider.overrideWith((ref) => ChannelFillNotifier(
            ref,
            fetch: fetch,
            pacing: RequestPacing(),
            now: () => clock,
            wait: (d) async {
              waits.add(d);
              clock = clock.add(d);
            },
          )),
    ]);
    addTearDown(c.dispose);
    return (c, c.read(channelFillProvider.notifier));
  }

  String? channelOf(String id) => AppBoxes.loopItems.get(id)!.channelName;

  test('名前の無い曲だけを 1 件ずつ、間隔を空けて取る', () async {
    await put('a');
    await put('b', channel: 'もうある');
    await put('c');
    final asked = <String>[];
    var running = 0;
    final (c, n) = job((id) async {
      expect(++running, 1, reason: '並列にしない');
      await Future<void>.delayed(Duration.zero);
      running--;
      asked.add(id);
      return 'ch-$id';
    });
    await n.start();
    expect(asked, unorderedEquals(['a', 'c']));
    expect(channelOf('a'), 'ch-a');
    expect(channelOf('b'), 'もうある');
    expect(waits, hasLength(2));
    expect(waits.every((d) => d.inMilliseconds >= RequestPacing.baseMs), isTrue);
    expect(c.read(channelFillProvider), isNull);
  });

  test('並び（更新日）は変えない', () async {
    await put('a');
    final before = AppBoxes.loopItems.get('a')!.updatedAt;
    final (_, n) = job((id) async => 'x');
    await n.start();
    expect(AppBoxes.loopItems.get('a')!.updatedAt, before);
  });

  test('無い動画は、ほかの曲が取れていれば「取れない曲」として残し、次から聞かない', () async {
    await put('gone');
    await put('ok');
    final (_, n) = job((id) async => id == 'gone' ? null : 'ch');
    await n.start();
    expect(channelOf('ok'), 'ch');
    expect(channelOf('gone'), '');
  });

  test('持ち主の無い応答ばかりなら、取り方が変わったとみて何も残さない', () async {
    for (var i = 0; i < 15; i++) {
      await put('v$i');
    }
    var asked = 0;
    final (_, n) = job((id) async {
      asked++;
      return null;
    });
    await n.start();
    expect(asked, ChannelFillNotifier.noOwnerStreakLimit);
    expect(AppBoxes.loopItems.values.every((i) => i.channelName == null), isTrue);
  });

  test('つながらなければ 5 回で休み、10 分後に取り直せる', () async {
    for (var i = 0; i < 8; i++) {
      await put('v$i');
    }
    var online = false;
    var asked = 0;
    final (_, n) = job((id) async {
      asked++;
      if (!online) throw const SocketException('圏外');
      return 'ch';
    });
    await n.start();
    expect(asked, ChannelFillNotifier.failStreakLimit);
    await n.start();
    expect(asked, ChannelFillNotifier.failStreakLimit, reason: '休んでいる間は聞かない');
    online = true;
    clock = clock.add(ChannelFillNotifier.restAfterFailing);
    await n.start();
    expect(AppBoxes.loopItems.values.every((i) => i.channelName == 'ch'), isTrue);
  });

  test('曲の情報を取っている間は待つが、取得中のまま残った曲では止まらない', () async {
    await put('stuck', status: 'fetching');
    await put('a');
    final (_, n) = job((id) async => 'ch');
    await n.start();
    expect(waits.length, greaterThan(10), reason: 'しばらくは待つ');
    expect(channelOf('a'), 'ch');
    expect(channelOf('stuck'), isNull);
  });

  group('保存', () {
    late ProviderContainer c;
    late LoopItemsNotifier items;
    setUp(() {
      c = ProviderContainer();
      addTearDown(c.dispose);
    });

    test('まとまりの名前を変えたチャンネルに増えた曲は、その名前を引き継ぐ', () async {
      await put('a', channel: 'avex');
      await put('b', channel: 'avex');
      await put('new');
      items = c.read(loopItemsProvider.notifier);
      await items.setChannel(['a', 'b'], '浜崎あゆみ');
      await items.saveChannelNames({'new': 'avex'});
      expect(AppBoxes.loopItems.get('new')!.channel, '浜崎あゆみ');
      await items.addYouTubeBatch(videos: [
        (
          videoId: 'z',
          title: 'z',
          url: '',
          thumbnailUrl: null,
          channel: 'avex',
        ),
      ]);
      expect(AppBoxes.loopItems.values.last.channel, '浜崎あゆみ');
    });

    test('1 曲だけ直した名前は、同じチャンネルのほかの曲に広げない', () async {
      await put('a', channel: 'avex', custom: '浜崎あゆみ');
      await put('new');
      items = c.read(loopItemsProvider.notifier);
      await items.saveChannelNames({'new': 'avex'});
      expect(AppBoxes.loopItems.get('new')!.channel, 'avex');
    });

    test('空か、もとと同じ名前にすると YouTube の名前に戻る', () async {
      await put('a', channel: 'Eve - Topic', custom: 'イブ');
      items = c.read(loopItemsProvider.notifier);
      await items.setChannel(['a'], 'Eve');
      expect(AppBoxes.loopItems.get('a')!.customChannel, isNull);
      await items.setChannel(['a'], 'イブ');
      expect(AppBoxes.loopItems.get('a')!.channel, 'イブ');
      await items.setChannel(['a'], ' ');
      expect(AppBoxes.loopItems.get('a')!.channel, 'Eve');
    });
  });
}
