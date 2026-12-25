import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/utils/channel_name.dart';
import 'package:u2b_loop_app/core/utils/dormancy.dart';
import 'package:u2b_loop_app/core/utils/item_filter.dart';
import 'package:u2b_loop_app/core/utils/item_groups.dart';
import 'package:u2b_loop_app/models/loop_item.dart';

LoopItem song(String id,
        {String? channel,
        String? custom,
        String? title,
        DateTime? created,
        int playCount = 0,
        int accumulated = 0,
        DateTime? played}) =>
    LoopItem(
      id: id,
      title: title ?? id,
      uri: '',
      sourceType: SourceTypes.youtube,
      videoId: id,
      channelName: channel,
      customChannel: custom,
      createdAt: created,
      playCount: playCount,
      accumulatedPlayMs: accumulated,
      lastPlayedAt: played?.millisecondsSinceEpoch,
    );

void main() {
  group('チャンネル名', () {
    test('自動で作られた曲のチャンネルは「- Topic」を外す', () {
      expect(ChannelName.clean('Eve - Topic'), 'Eve');
      expect(ChannelName.clean('Kenshi Yonezu  米津玄師'), 'Kenshi Yonezu 米津玄師');
      expect(ChannelName.clean('Topic'), 'Topic');
      expect(ChannelName.clean('Hot Topic'), 'Hot Topic');
    });

    test('大文字小文字と空白の違いは同じまとまり', () {
      expect(ChannelName.key('Daft Punk'), ChannelName.key('daftpunk - Topic'));
      expect(ChannelName.key('Drake'), isNot(ChannelName.key('Drake Bell')));
    });

    test('手で付けた名前が先。取れない動画（空）は分からない扱い', () {
      expect(song('a', channel: 'Repost', custom: 'Eve').channel, 'Eve');
      expect(song('a', channel: 'Eve - Topic').channel, 'Eve');
      expect(song('a', channel: '').channel, isNull);
      expect(song('a').channel, isNull);
    });
  });

  group('まとまり', () {
    final items = [
      song('a1', channel: 'Ado'),
      song('x', channel: 'ひとり'),
      song('b1', channel: 'Beatles'),
      song('n'),
      song('a2', channel: 'Ado - Topic'),
      song('b2', custom: 'Beatles'),
    ];
    List<String> shape(List<ItemGroup> groups) => [
          for (final g in groups)
            '${g.kind.name}:${g.name ?? ''}:${g.items.map((i) => i.id).join(',')}'
        ];

    test('並びの前にある曲のチャンネルから。1 曲だけと不明は最後', () {
      expect(shape(ItemGroups.byChannel(items, allItems: items)), [
        'channel:Ado:a1,a2',
        'channel:Beatles:b1,b2',
        'singles::x',
        'unknown::n',
      ]);
    });

    test('絞り込みで 1 曲だけ残っても、全体で 2 曲以上なら見出しのまま', () {
      expect(shape(ItemGroups.byChannel([items[4]], allItems: items)),
          ['channel:Ado:a2']);
    });

    test('曲名順ならチャンネルも名前順', () {
      List<String?> names(bool descending) => ItemGroups.byChannel(
            items.reversed.toList(),
            allItems: items,
            sort: ItemSortField.title,
            descending: descending,
          ).map((g) => g.name).take(2).toList();
      expect(names(false), ['Ado', 'Beatles']);
      expect(names(true), ['Beatles', 'Ado']);
    });
  });

  test('チャンネル名でも検索でき、聴いた日で並べられる（記録の無い曲は古い扱い）', () {
    final items = [
      song('old', channel: 'Eve', played: DateTime(2026, 1, 1)),
      song('none', channel: 'Ado'),
      song('new', channel: 'Eve', played: DateTime(2026, 12, 1)),
    ];
    expect(ItemFilter.bySearch(items, 'eve').map((i) => i.id), ['old', 'new']);
    expect(ItemFilter.sorted(items, ItemSortField.lastPlayed).map((i) => i.id),
        ['new', 'old', 'none']);
  });

  group('長く聴いていない曲', () {
    final now = DateTime(2026, 12, 25);
    DateTime ago(int days) => now.subtract(Duration(days: days));
    bool dormant(LoopItem item, {int trackedDays = 0}) => Dormancy.isDormant(
        item,
        now: now,
        trackingSince: ago(trackedDays));

    test('聴いた日から 90 日を過ぎたら', () {
      expect(dormant(song('a', created: ago(300), played: ago(89))), isFalse);
      expect(dormant(song('a', created: ago(300), played: ago(91))), isTrue);
    });

    test('一度も聴いていない曲は追加した日から', () {
      expect(dormant(song('a', created: ago(91))), isTrue);
      expect(dormant(song('a', created: ago(10))), isFalse);
    });

    test('前に聴いたことはあるが日の分からない曲は、記録を始めた日から', () {
      for (final item in [
        song('a', created: ago(300), playCount: 5),
        song('a', created: ago(300), accumulated: 60000),
      ]) {
        expect(dormant(item), isFalse);
        expect(dormant(item, trackedDays: 91), isTrue);
      }
    });
  });
}
