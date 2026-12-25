import '../../models/loop_item.dart';
import 'channel_name.dart';
import 'item_filter.dart';

enum ItemGroupKind {
  /// 2 曲以上あるチャンネル
  channel,

  /// 1 曲しか無いチャンネルの曲をまとめたもの
  singles,

  /// チャンネルが分からない曲（端末のファイル・まだ名前を取っていない曲）
  unknown,
}

/// 曲一覧のまとまり 1 つ
class ItemGroup {
  const ItemGroup(
      {required this.kind, required this.key, this.name, required this.items});

  final ItemGroupKind kind;

  /// 開いているかを覚えるための値
  final String key;

  /// チャンネル名（[ItemGroupKind.channel] だけ）
  final String? name;
  final List<LoopItem> items;
}

/// 曲一覧をチャンネルごとにまとめる（純粋関数）
class ItemGroups {
  ItemGroups._();

  static const singlesKey = '_singles';
  static const unknownKey = '_unknown';

  /// 曲が属するチャンネルのキー。分からなければ null
  static String? keyOf(LoopItem item) {
    final name = item.channel;
    return name == null ? null : ChannelName.key(name);
  }

  /// [items]（絞り込み・並び替えの済んだ曲）をまとめる。中の順はそのまま。
  ///
  /// 2 曲以上あるかは [allItems] で数える（絞り込みで 1 曲だけ残っても見出しは変えない）。
  /// まとまりは、いちばん前にある曲の順（新しい順なら新しい曲のあるチャンネルから）。
  /// 曲名順のときは名前順。1 曲だけのチャンネルと、分からない曲は最後
  static List<ItemGroup> byChannel(
    List<LoopItem> items, {
    required Iterable<LoopItem> allItems,
    ItemSortField sort = ItemSortField.updated,
    bool descending = true,
  }) {
    final counts = <String, int>{};
    for (final item in allItems) {
      final key = keyOf(item);
      if (key != null) counts[key] = (counts[key] ?? 0) + 1;
    }
    final channels = <String, List<LoopItem>>{};
    final singles = <LoopItem>[];
    final unknown = <LoopItem>[];
    for (final item in items) {
      final key = keyOf(item);
      if (key == null) {
        unknown.add(item);
      } else if ((counts[key] ?? 0) < 2) {
        singles.add(item);
      } else {
        (channels[key] ??= []).add(item);
      }
    }
    final groups = [
      for (final MapEntry(:key, :value) in channels.entries)
        ItemGroup(
          kind: ItemGroupKind.channel,
          key: key,
          name: value.first.channel,
          items: value,
        ),
    ];
    if (sort == ItemSortField.title) {
      groups.sort((a, b) => descending
          ? b.name!.compareTo(a.name!)
          : a.name!.compareTo(b.name!));
    }
    return [
      ...groups,
      if (singles.isNotEmpty)
        ItemGroup(kind: ItemGroupKind.singles, key: singlesKey, items: singles),
      if (unknown.isNotEmpty)
        ItemGroup(kind: ItemGroupKind.unknown, key: unknownKey, items: unknown),
    ];
  }
}
