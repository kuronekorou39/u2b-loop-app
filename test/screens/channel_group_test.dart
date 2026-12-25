import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/models/tag.dart';
import 'package:u2b_loop_app/providers/channel_fill_provider.dart';
import 'package:u2b_loop_app/screens/home/channel_group_header.dart';
import 'package:u2b_loop_app/screens/home/item_views.dart';
import 'package:u2b_loop_app/screens/list_screen.dart';
import 'package:u2b_loop_app/widgets/glass_controls.dart';
import 'package:u2b_loop_app/widgets/selection_mark.dart';

/// 曲一覧をチャンネルごとにまとめる: 見出しの開け閉め・まとめて選ぶ・名前を変える
void main() {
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

  final now = DateTime.now();
  Future<void> put(String title,
          {String? channel, int ageDays = 0, int playCount = 0}) =>
      AppBoxes.loopItems.put(
        title,
        LoopItem(
          id: title,
          title: title,
          uri: '',
          sourceType: SourceTypes.youtube,
          videoId: title,
          channelName: channel,
          createdAt: now.subtract(Duration(days: ageDays)),
          updatedAt: now.subtract(Duration(days: ageDays)),
          playCount: playCount,
        ),
      );

  setUp(() async {
    await AppBoxes.settings.clear();
    await AppBoxes.loopItems.clear();
    await put('うっせぇわ', channel: 'Ado');
    await put('踊', channel: 'Ado', ageDays: 1);
    await put('ドラマツルギー', channel: 'Eve - Topic', ageDays: 2);
    await put('廻廻奇譚', channel: 'Eve', ageDays: 3);
    await put('夜に駆ける', channel: 'YOASOBI', ageDays: 4);
    await put('撮った動画', ageDays: 5);
    await AppBoxes.settings.put(SettingsKeys.homeGroupByChannel, true);
  });

  Future<void> pump(WidgetTester tester, ItemViewMode mode,
      {Size size = const Size(360, 720)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await AppBoxes.settings.put(SettingsKeys.homeItemView, mode.name);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        // 本物の YouTube に取りに行かない
        channelFillProvider.overrideWith((ref) => ChannelFillNotifier(ref,
            fetch: (_) async => null, wait: (_) async {})),
      ],
      child: const MaterialApp(home: ListScreen()),
    ));
    await tester.pumpAndSettle();
  }

  Finder header(String name) => find.ancestor(
      of: find.text(name), matching: find.byType(ChannelGroupHeader));

  for (final mode in ItemViewMode.values) {
    for (final size in const [Size(360, 720), Size(800, 360)]) {
      testWidgets('${mode.name} ${size.width.round()}: 見出しだけが並び、タップで開いて、もう一度で閉じる',
          (tester) async {
        await pump(tester, mode, size: size);
        expect(find.byType(ChannelGroupHeader), findsAtLeast(3));
        expect(header('Ado'), findsOneWidget);
        expect(header('Eve'), findsOneWidget, reason: '「- Topic」は同じ人');
        expect(find.text('YOASOBI'), findsNothing, reason: '1 曲だけのチャンネルはまとめる');
        expect(find.byType(SelectionDim), findsNothing);

        final before = tester.getRect(header('Ado'));
        await tester.tap(find.text('Ado'));
        await tester.pumpAndSettle();
        expect(find.byType(SelectionDim), findsNWidgets(2));
        expect(tester.getRect(header('Ado')), before, reason: '押した見出しは動かない');
        await tester.tap(find.text('Ado'));
        await tester.pumpAndSettle();
        expect(find.byType(SelectionDim), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('1 曲だけのチャンネルの曲には名前を添える。不明は最後', (tester) async {
    await pump(tester, ItemViewMode.titles);
    await tester.tap(find.text('1 曲だけのチャンネル'));
    await tester.pumpAndSettle();
    expect(find.text('夜に駆ける'), findsOneWidget);
    expect(find.text('YOASOBI'), findsOneWidget);
    expect(tester.getTopLeft(find.text('チャンネル不明')).dy,
        greaterThan(tester.getTopLeft(find.text('夜に駆ける')).dy));
  });

  testWidgets('リストでは見出しと曲の ⋮ が縦にそろう', (tester) async {
    await pump(tester, ItemViewMode.titles);
    await tester.tap(find.text('Ado'));
    await tester.pumpAndSettle();
    final xs = tester
        .widgetList(find.byIcon(Icons.more_vert))
        .indexed
        .map((e) => tester.getCenter(find.byIcon(Icons.more_vert).at(e.$1)).dx)
        .toSet();
    expect(xs, hasLength(1));
  });

  testWidgets('見出しの長押しで中の曲を全部選び、印のタップで外す', (tester) async {
    await pump(tester, ItemViewMode.titles);
    await tester.longPress(find.text('Ado'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 曲'), findsOneWidget);
    expect(find.text('Ado'), findsOneWidget);
    await tester.tap(find.descendant(
        of: header('Ado'), matching: find.byIcon(Icons.check_circle)));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 曲'), findsNothing);
    expect(find.byType(GlassSegmentedTabs), findsOneWidget, reason: '選択が終わる');
  });

  testWidgets('⋮ から名前を変えると中の曲が全部変わり、開いたまま。元に戻せる', (tester) async {
    await pump(tester, ItemViewMode.titles);
    await tester.tap(find.text('Eve'));
    await tester.pumpAndSettle();
    Future<void> menu(String name, String action) async {
      await tester.tap(
          find.descendant(of: header(name), matching: find.byTooltip('メニュー')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    await menu('Eve', '名前を変更');
    await tester.enterText(find.byType(TextField).last, 'イブ');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(header('イブ'), findsOneWidget);
    expect(find.text('廻廻奇譚'), findsOneWidget);
    expect(
        AppBoxes.loopItems.values.where((i) => i.channel == 'イブ'), hasLength(2));

    await menu('イブ', '元の名前に戻す');
    expect(header('Eve'), findsOneWidget);
  });

  testWidgets('検索中はまとめず、チャンネル名でも見つかる', (tester) async {
    await pump(tester, ItemViewMode.titles);
    await tester.tap(find.byTooltip('検索'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(GlassSearchField), 'ado');
    await tester.pumpAndSettle();
    expect(find.byType(ChannelGroupHeader), findsNothing);
    expect(find.text('うっせぇわ'), findsOneWidget);
    expect(find.text('踊'), findsOneWidget);
    expect(find.text('廻廻奇譚'), findsNothing);
  });

  testWidgets('表示のメニューからオンオフでき、次も同じ', (tester) async {
    await AppBoxes.settings.put(SettingsKeys.homeGroupByChannel, false);
    await pump(tester, ItemViewMode.titles);
    expect(find.byType(ChannelGroupHeader), findsNothing);
    await tester.tap(find.byTooltip('表示の切り替え'));
    await tester.pumpAndSettle();
    await tester.tap(find.ancestor(
        of: find.text('チャンネルごと'),
        matching: find.bySubtype<PopupMenuItem<ItemViewMode>>()));
    await tester.pumpAndSettle();
    expect(find.byType(ChannelGroupHeader), findsAtLeast(3));
    expect(AppBoxes.settings.get(SettingsKeys.homeGroupByChannel), isTrue);
  });

  testWidgets('長く聴いていない曲は、場所はそのままで薄く出す。選択中は選択の明暗だけ', (tester) async {
    await AppBoxes.settings.put(SettingsKeys.homeGroupByChannel, false);
    await AppBoxes.loopItems.clear();
    await put('新しい曲');
    await put('聴いたことのない古い曲', ageDays: 120);
    await put('前によく聴いた曲', ageDays: 200, playCount: 9);
    await pump(tester, ItemViewMode.titles);
    double opacity(String title) => tester
        .widget<AnimatedOpacity>(find
            .ancestor(of: find.text(title), matching: find.byType(AnimatedOpacity))
            .first)
        .opacity;
    expect(opacity('新しい曲'), 1);
    expect(opacity('聴いたことのない古い曲'), SelectionDim.fadedOpacity);
    expect(opacity('前によく聴いた曲'), 1, reason: 'いつ聴いたか分からない曲は薄くしない');
    expect(tester.getTopLeft(find.text('聴いたことのない古い曲')).dy,
        lessThan(tester.getTopLeft(find.text('前によく聴いた曲')).dy));

    await tester.longPress(find.text('聴いたことのない古い曲'));
    await tester.pumpAndSettle();
    expect(opacity('聴いたことのない古い曲'), 1);
    expect(opacity('新しい曲'), SelectionDim.dimOpacity);
  });
}
