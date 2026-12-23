import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/utils/add_input.dart';
import 'package:u2b_loop_app/core/utils/item_filter.dart';
import 'package:u2b_loop_app/models/loop_item.dart';

/// ホームの絞り込み・並び替えと、「追加」入力の判定（画面から切り出した純粋関数）
void main() {
  LoopItem item(String id,
          {List<String> tags = const [],
          String? memo,
          int playCount = 0,
          DateTime? updated,
          DateTime? created}) =>
      LoopItem(
        id: id,
        title: id,
        uri: 'u',
        sourceType: 'local',
        tagIds: tags,
        memo: memo,
        playCount: playCount,
        updatedAt: updated,
        createdAt: created,
      );

  final rock = item('rock', tags: ['r']);
  final rockJazz = item('rockjazz', tags: ['r', 'j']);
  final jazz = item('jazz', tags: ['j']);
  final none = item('none');
  final all = [rock, rockJazz, jazz, none];

  List<String> ids(List<LoopItem> l) => l.map((i) => i.id).toList();

  group('通信なしで聴ける曲（offlineId）', () {
    LoopItem yt(String id, String videoId, {List<String> tags = const []}) =>
        LoopItem(
            id: id,
            title: id,
            uri: '',
            sourceType: 'youtube',
            videoId: videoId,
            tagIds: tags);
    final cached = yt('cached', 'v1', tags: ['r']);
    final stream = yt('stream', 'v2', tags: ['r']);
    final local = item('local');
    final list = [cached, stream, local];

    test('含むは端末のファイルと自動キャッシュに映像がある曲、除外はそれ以外', () {
      expect(
          ids(ItemFilter.byTags(list, {ItemFilter.offlineId: true},
              cachedVideoIds: {'v1'})),
          ['cached', 'local']);
      expect(
          ids(ItemFilter.byTags(list, {ItemFilter.offlineId: false},
              cachedVideoIds: {'v1'})),
          ['stream']);
    });

    test('タグとは AND', () {
      expect(
          ids(ItemFilter.byTags(list, {ItemFilter.offlineId: true, 'r': true},
              cachedVideoIds: {'v1'})),
          ['cached']);
    });
  });

  group('ItemFilter.byTags', () {
    test('無指定なら全部', () {
      expect(ItemFilter.byTags(all, {}), all);
    });

    test('含む（true）は指定したタグをどれか 1 つでも持つもの（OR）', () {
      expect(ids(ItemFilter.byTags(all, {'r': true})), ['rock', 'rockjazz']);
      expect(ids(ItemFilter.byTags(all, {'r': true, 'j': true})),
          ['rock', 'rockjazz', 'jazz']);
    });

    test('除外を 2 つ指定したら、どちらも持たないものだけ（AND）', () {
      expect(ids(ItemFilter.byTags(all, {'r': false, 'j': false})), ['none']);
    });

    test('除外（false）は 1 つでも持っていれば外す。除外だけなら残りは全部', () {
      expect(ids(ItemFilter.byTags(all, {'j': false})), ['rock', 'none']);
      expect(ids(ItemFilter.byTags(all, {'r': true, 'j': false})), ['rock']);
    });

    test('未分類は untaggedId で含む / 除外', () {
      expect(ids(ItemFilter.byTags(all, {ItemFilter.untaggedId: true})), ['none']);
      expect(ids(ItemFilter.byTags(all, {ItemFilter.untaggedId: false})),
          ['rock', 'rockjazz', 'jazz']);
      // 未分類 + タグ含む は「どちらか」
      expect(ids(ItemFilter.byTags(all, {ItemFilter.untaggedId: true, 'j': true})),
          ['rockjazz', 'jazz', 'none']);
    });
  });

  group('ItemFilter.bySearch', () {
    test('曲名とメモの部分一致、大文字小文字を区別しない、前後の空白は無視', () {
      final list = [item('Hello', memo: 'world'), item('other', memo: 'xyz')];
      expect(ids(ItemFilter.bySearch(list, 'HELLO')), ['Hello']);
      expect(ids(ItemFilter.bySearch(list, ' wor ')), ['Hello']);
      expect(ids(ItemFilter.bySearch(list, '')), ['Hello', 'other']);
      expect(ItemFilter.bySearch(list, 'nothing'), isEmpty);
    });
  });

  group('ItemFilter.sorted', () {
    final t0 = DateTime(2026, 1, 1);
    final a = item('a', updated: t0, created: t0.add(const Duration(days: 2)), playCount: 1);
    final b = item('b', updated: t0.add(const Duration(days: 1)), created: t0, playCount: 5);
    final c = item('c', updated: t0.add(const Duration(days: 2)), created: t0.add(const Duration(days: 1)));

    test('更新日・作成日・タイトル・再生回数', () {
      List<String> sorted(List<LoopItem> src, ItemSortField field,
              {bool descending = true}) =>
          ids(ItemFilter.sorted(src, field, descending: descending));
      expect(sorted([a, b, c], ItemSortField.updated), ['c', 'b', 'a']);
      expect(sorted([a, b, c], ItemSortField.updated, descending: false),
          ['a', 'b', 'c']);
      expect(sorted([a, b, c], ItemSortField.created), ['a', 'c', 'b']);
      expect(sorted([a, b, c], ItemSortField.created, descending: false),
          ['b', 'c', 'a']);
      expect(sorted([c, a, b], ItemSortField.title, descending: false),
          ['a', 'b', 'c']);
      expect(sorted([a, b, c], ItemSortField.title), ['c', 'b', 'a']);
      expect(sorted([a, b, c], ItemSortField.playCount), ['b', 'a', 'c']);
      expect(sorted([a, b, c], ItemSortField.playCount, descending: false),
          ['c', 'a', 'b']);
    });

    test('元のリストは並べ替えない', () {
      final src = [b, a];
      ItemFilter.sorted(src, ItemSortField.title, descending: false);
      expect(ids(src), ['b', 'a']);
    });
  });

  group('AddInput.parse', () {
    test('空・共有 URL・不正', () {
      expect(AddInput.parse('   '), isA<AddInputEmpty>());
      expect(AddInput.parse('u2bloop://abc'), isA<AddInputShare>());
      expect(AddInput.parse('https://kuronekorou39.github.io/u2b-loop/#s=abc'),
          isA<AddInputShare>());
      // Web 版の 1 曲のリンクは、プレイリストの共有ではない
      expect(
          AddInput.parse(
              'https://kuronekorou39.github.io/u2b-loop/?v=dQw4w9WgXcQ'),
          isA<AddInputInvalid>());
      expect(AddInput.parse('https://example.com/x'), isA<AddInputInvalid>());
    });

    test('動画 / プレイリスト / 両方', () {
      final v = AddInput.parse('https://youtu.be/dQw4w9WgXcQ');
      expect(v, isA<AddInputVideo>());
      expect((v as AddInputVideo).videoId, 'dQw4w9WgXcQ');

      final p = AddInput.parse(
          'https://www.youtube.com/playlist?list=PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf');
      expect(p, isA<AddInputPlaylist>());

      final both = AddInput.parse(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ&list=PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf');
      expect(both, isA<AddInputVideoInPlaylist>());
      expect((both as AddInputVideoInPlaylist).videoId, 'dQw4w9WgXcQ');
      expect(both.playlistId, 'PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf');
    });
  });
}
