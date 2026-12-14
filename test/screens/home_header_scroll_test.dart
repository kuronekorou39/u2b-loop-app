import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/models/tag.dart';
import 'package:u2b_loop_app/screens/home/item_views.dart';
import 'package:u2b_loop_app/screens/home/tag_filter_bar.dart';
import 'package:u2b_loop_app/screens/list_screen.dart';
import 'package:u2b_loop_app/widgets/glass_controls.dart';

/// ホームの見出し（ロゴ・タブ・検索）: 一覧を下へ送ると上へ抜けて隠れ、戻すと出る。
/// 指で動かしている間、一覧の中身は指と同じだけ動く（見出しの縮みで余分に動かない）
void main() {
  setUpAll(() async {
    Hive.init(null);
    Hive.registerAdapter(LoopItemAdapter());
    Hive.registerAdapter(PlaylistAdapter());
    Hive.registerAdapter(TagAdapter());
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
    final items =
        await Hive.openBox<LoopItem>(AppBoxes.loopItemsName, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(AppBoxes.playlistsName, bytes: Uint8List(0));
    await Hive.openBox<Tag>(AppBoxes.tagsName, bytes: Uint8List(0));
    await AppBoxes.settings
        .put(SettingsKeys.homeItemView, ItemViewMode.list.name);
    for (var i = 0; i < 40; i++) {
      await items.put('i$i',
          LoopItem(id: 'i$i', title: '曲$i', uri: '/x$i.mp4', sourceType: 'local'));
    }
  });
  tearDownAll(() => Hive.close());

  Future<void> pump(WidgetTester tester,
      {Size size = const Size(900, 400)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: ListScreen())));
    await tester.pumpAndSettle();
  }

  /// [finder] の見え方の濃さ（祖先の Opacity をかけ合わせたもの）
  double opacityOf(WidgetTester tester, Finder finder) {
    var o = 1.0;
    for (final w in tester.widgetList(find.ancestor(
        of: finder.first,
        matching: find.byWidgetPredicate(
            (w) => w is Opacity || w is AnimatedOpacity)))) {
      o *= w is Opacity ? w.opacity : (w as AnimatedOpacity).opacity;
    }
    return o;
  }

  Rect searchRect(WidgetTester tester) =>
      tester.getRect(find.byType(GlassSearchField));

  testWidgets('下へ送ると見出しが隠れ、戻すと出る。中身は指と同じだけ動く', (tester) async {
    await pump(tester);
    final search = searchRect(tester);
    expect(search.top, greaterThan(0));
    final listTop = tester.getRect(find.byType(ListView)).top;
    expect(listTop, greaterThan(search.bottom));

    // 少しだけ動かす: 中身（曲名）は指と同じだけ上がる
    // 一覧の 2 行目あたりの曲名（並びは更新順なので見えているものから取る）
    final shown = find.descendant(
        of: find.byType(ListView), matching: find.textContaining('曲'));
    final title = find.text((tester.widget<Text>(shown.at(1))).data!);
    // 最初の一動きはドラッグの始まり（遊び）に使われるので、その後から測る
    final gesture = await tester.startGesture(const Offset(450, 300));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump();
    final before = tester.getRect(title).top;
    final topBefore = tester.getRect(find.byType(ListView)).top;
    await gesture.moveBy(const Offset(0, -20));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(tester.getRect(title).top, closeTo(before - 40, 1.5));
    // 見出しも同じだけ上へ抜けた
    expect(tester.getRect(find.byType(ListView)).top, closeTo(topBefore - 40, 1.5));

    // さらに送ると見出しは全部隠れる
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField).hitTestable(), findsNothing);
    // 一覧の上端は状態バーのすぐ下まで上がる（見出しの分だけ広がる）
    final hiddenTop = tester.getRect(find.byType(ListView)).top;
    expect(hiddenTop, lessThan(search.top));

    // 少し戻すと見出しが出てくる（途中で離せば寄せる）
    await tester.dragFrom(const Offset(450, 200), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField).hitTestable(), findsOneWidget);
    expect(tester.getRect(find.byType(ListView)).top, closeTo(listTop, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS: 一番上へ勢いよく戻すと、端の跳ね返りのあとも見出しは出ている', (tester) async {
    await pump(tester);
    await tester.dragFrom(const Offset(450, 300), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField).hitTestable(), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.flingFrom(const Offset(450, 100), const Offset(0, 250), 3000);
      await tester.pumpAndSettle();
      expect(find.byType(GlassSearchField).hitTestable(), findsOneWidget);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('タブを移ると見出しは出る', (tester) async {
    await pump(tester);
    await tester.dragFrom(const Offset(450, 300), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('プレイリスト').hitTestable(), findsNothing);
    // 横にスワイプしてプレイリストタブへ
    await tester.flingFrom(const Offset(700, 300), const Offset(-500, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('プレイリスト').hitTestable(), findsOneWidget);
  });

  testWidgets('横画面はタグの絞り込みもボタンにして見出しの 1 行に入れる', (tester) async {
    await AppBoxes.tags.put('t1', Tag(id: 't1', name: 'ロック'));
    addTearDown(() => AppBoxes.tags.delete('t1'));
    await pump(tester);
    expect(find.byType(SelectedTagBar), findsNothing);
    final button = tester.getRect(find.byType(TagFilterButton));
    expect(button.center.dy, closeTo(searchRect(tester).center.dy, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('縦画面は検索を隠しておき、見出しの検索ボタンで出す。どのタブも一覧の高さは同じ',
      (tester) async {
    await pump(tester, size: const Size(400, 800));
    expect(find.byType(GlassSearchField), findsNothing);
    // 曲タブ（初期）とプレイリストタブで一覧の上端が同じ
    final itemsTop = tester.getRect(find.byType(ListView).first).top;
    await tester.tap(find.text('プレイリスト'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('検索'), findsNothing, reason: '曲タブだけ');
    await tester.tap(find.text('曲'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(ListView).first).top, itemsTop);

    // 一覧の先頭の曲（並びは更新順なので見えているものから取る）
    final first = tester
        .widgetList<Text>(find.descendant(
            of: find.byType(ListView).first,
            matching: find.textContaining('曲')))
        .first
        .data!;
    await tester.tap(find.byTooltip('検索'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ない曲名');
    await tester.pumpAndSettle();
    expect(find.text(first), findsNothing);
    // 閉じると検索語は消える
    await tester.tap(find.byTooltip('検索を閉じる'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField), findsNothing);
    expect(find.text(first), findsWidgets);
  });

  testWidgets('タグの並べ替えモード: タグタブの見出しのボタンでオンオフ。タブを離れると切れる', (tester) async {
    await AppBoxes.tags.put('t1', Tag(id: 't1', name: 'ロック'));
    addTearDown(() => AppBoxes.tags.delete('t1'));
    await pump(tester, size: const Size(400, 800));
    expect(find.byTooltip('並べ替え'), findsNothing, reason: 'タグタブだけ');
    await tester.tap(find.text('タグ'));
    await tester.pumpAndSettle();
    final button = tester.getCenter(find.byTooltip('並べ替え'));
    expect(find.byIcon(Icons.drag_handle), findsNothing);

    await tester.tap(find.byTooltip('並べ替え'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byTooltip('並べ替えを終える')), button);
    expect(find.byIcon(Icons.drag_handle), findsOneWidget);
    // 同じボタンで抜ける
    await tester.tap(find.byTooltip('並べ替えを終える'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsNothing);

    // モード中はロゴとタブを暗くして触れない（タブを押しても移らない）。抜けるのは ⇅ か戻るキー
    await tester.tap(find.byTooltip('並べ替え'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('曲'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsOneWidget, reason: 'タグタブのまま');
    expect(opacityOf(tester, find.byType(GlassSegmentedTabs)), lessThan(0.5));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('並べ替え'), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    expect(opacityOf(tester, find.byType(GlassSegmentedTabs)), 1);
  });

  testWidgets('並べ替えモード中は設定を隠す（場所は残し、⇅ は動かない）。表示の切り替えは使える', (tester) async {
    await AppBoxes.playlists.put('p1', Playlist(id: 'p1', name: 'リストA'));
    addTearDown(() => AppBoxes.playlists.delete('p1'));
    await pump(tester, size: const Size(400, 800));
    await tester.tap(find.text('プレイリスト'));
    await tester.pumpAndSettle();
    final settings = tester.getRect(find.byTooltip('設定'));
    final button = tester.getCenter(find.byTooltip('並べ替え'));
    await tester.tap(find.byTooltip('並べ替え'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byTooltip('並べ替えを終える')), button);
    expect(opacityOf(tester, find.byTooltip('設定')), 0);
    expect(tester.getRect(find.byTooltip('設定')), settings, reason: '場所は残す');
    // 表示の切り替えは残る。グリッドにしても並べ替えモードのまま
    expect(opacityOf(tester, find.byTooltip(RegExp('表示へ'))), 1);
    await tester.tap(find.byTooltip(RegExp('表示へ')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('並べ替えを終える'), findsOneWidget);
    await tester.tap(find.byTooltip(RegExp('表示へ')));
    await tester.pumpAndSettle();
    // 隠したボタンは押せない
    await tester.tap(find.byTooltip('設定'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(ListScreen), findsOneWidget);
    expect(find.byTooltip('並べ替えを終える'), findsOneWidget);
    // 抜けると戻る
    await tester.tap(find.byTooltip('並べ替えを終える'));
    await tester.pumpAndSettle();
    expect(opacityOf(tester, find.byTooltip('設定')), 1);
  });

  testWidgets('並べ替えモードはプレイリストタブにもある（曲タブには無い）。モード中はタブを移れない',
      (tester) async {
    await AppBoxes.playlists.put('p1', Playlist(id: 'p1', name: 'リストA'));
    addTearDown(() => AppBoxes.playlists.delete('p1'));
    await pump(tester, size: const Size(400, 800));
    expect(find.byTooltip('並べ替え'), findsNothing);
    await tester.tap(find.text('プレイリスト'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    expect(find.byTooltip('プレイリストを作成'), findsOneWidget);
    await tester.tap(find.byTooltip('並べ替え'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsOneWidget);
    expect(find.byTooltip('並べ替えを終える'), findsOneWidget);
    // モード中は ＋ を出さない
    expect(find.byTooltip('プレイリストを作成'), findsNothing);

    // タグタブは押しても移らない（横に払っても移らない）
    await tester.tap(find.text('タグ'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.fling(find.byType(TabBarView), const Offset(300, 0), 1000,
        warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsOneWidget);
    // 抜けてからタグタブへ移ると、タグ側はオンになっていない
    await tester.tap(find.byTooltip('並べ替えを終える'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('タグ'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('並べ替え'), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle), findsNothing);
  });

  testWidgets('並び替えのメニュー: ボタンの下に出る。項目と昇順・降順を別々に選ぶ', (tester) async {
    await pump(tester, size: const Size(400, 800));
    List<String> shown() => [
          for (final t in tester.widgetList<Text>(find.descendant(
              of: find.byType(ListView).first,
              matching: find.textContaining('曲'))))
            t.data!
        ];
    final button = tester.getRect(find.byTooltip('並び替え'));
    await tester.tap(find.byTooltip('並び替え'));
    await tester.pumpAndSettle();
    // 項目 4 つ + 昇順・降順
    for (final label in ['更新日', '作成日', 'タイトル', '再生回数', '昇順', '降順']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.getRect(find.text('更新日')).top,
        greaterThanOrEqualTo(button.bottom));
    await tester.tap(find.text('タイトル'));
    await tester.pumpAndSettle();
    // 向きは降順のまま
    expect(shown().first, '曲9');

    await tester.tap(find.byTooltip('並び替え'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('昇順'));
    await tester.pumpAndSettle();
    expect(shown().take(3), ['曲0', '曲1', '曲10']);
  });

  testWidgets('検索を開いたまま条件なしで別のタブへ行くと、戻ったとき検索の行は閉じている。条件があれば残る',
      (tester) async {
    await pump(tester, size: const Size(400, 800));
    await tester.tap(find.byTooltip('検索'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField), findsOneWidget);

    // 検索語があるうちは、行って戻っても出たまま
    await tester.enterText(find.byType(TextField), '曲1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('プレイリスト'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('曲'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField), findsOneWidget);

    // 条件を消してから行って戻ると閉じている
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('タグ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('曲'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSearchField), findsNothing);
    expect(find.byTooltip('検索'), findsOneWidget);
  });
}
