import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/l10n.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/models/playlist.dart';
import 'package:u2b_loop_app/models/tag.dart';
import 'package:u2b_loop_app/screens/home/tag_manager_tab.dart';
import 'package:u2b_loop_app/screens/triage_screen.dart';

/// 未整理の曲を 1 曲ずつ片付ける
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
  tearDown(() => L10n.use(L10n.ja));

  final base = DateTime(2026, 12, 25);
  setUp(() async {
    await AppBoxes.settings.clear();
    await AppBoxes.settings.put(SettingsKeys.tagOrderHintSeen, true);
    await AppBoxes.loopItems.clear();
    await AppBoxes.tags.clear();
    for (final (i, name) in ['作業用', '歌う'].indexed) {
      await AppBoxes.tags.put('t$i', Tag(id: 't$i', name: name, order: i));
    }
    for (var i = 1; i <= 3; i++) {
      await AppBoxes.loopItems.put(
        's$i',
        LoopItem(
          id: 's$i',
          title: '曲$i',
          uri: '',
          sourceType: SourceTypes.local,
          updatedAt: base.subtract(Duration(days: i)),
        ),
      );
    }
    await AppBoxes.loopItems.put(
        'done',
        LoopItem(
            id: 'done',
            title: '済んだ曲',
            uri: '',
            sourceType: SourceTypes.local,
            tagIds: ['t0']));
  });

  Future<void> pump(WidgetTester tester,
      {Size size = const Size(360, 640)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: TriageScreen(
          stageBuilder: (item) => AspectRatio(
              aspectRatio: 16 / 9, child: Text('再生中: ${item.id}')),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  List<String> tagsOf(String id) => AppBoxes.loopItems.get(id)!.tagIds;

  testWidgets('タグをタップすると、付けて次の曲へ', (tester) async {
    await pump(tester);
    expect(find.text('再生中: s1'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.text('作業用'));
    await tester.pumpAndSettle();
    expect(tagsOf('s1'), ['t0']);
    expect(find.text('再生中: s2'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget, reason: '片付けても番号はずれない');
  });

  testWidgets('長押しなら留まり、続けて付け外しできる。「次」で進む', (tester) async {
    await pump(tester);
    await tester.longPress(find.text('作業用'));
    await tester.pumpAndSettle();
    expect(find.text('再生中: s1'), findsOneWidget);
    await tester.tap(find.text('歌う'));
    await tester.pumpAndSettle();
    expect(tagsOf('s1'), ['t0', 't1']);
    await tester.tap(find.text('作業用'));
    await tester.pumpAndSettle();
    expect(tagsOf('s1'), ['t1']);
    await tester.tap(find.text('次'));
    await tester.pumpAndSettle();
    expect(find.text('再生中: s2'), findsOneWidget);
  });

  testWidgets('押し間違えても、前の曲に戻って外せる', (tester) async {
    await pump(tester);
    await tester.tap(find.text('作業用'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('前の曲'));
    await tester.pumpAndSettle();
    expect(find.text('再生中: s1'), findsOneWidget);
    await tester.tap(find.text('作業用'));
    await tester.pumpAndSettle();
    expect(tagsOf('s1'), isEmpty);
    expect(find.text('再生中: s1'), findsOneWidget);
  });

  testWidgets('「タグなしで OK」は未整理から外れ、「次」だけなら残る', (tester) async {
    await pump(tester);
    await tester.tap(find.text('タグなしで OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('次'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('次'));
    await tester.pumpAndSettle();
    expect(find.text('最後の曲まで見ました'), findsOneWidget);
    expect(find.text('残り 2 曲'), findsOneWidget);
    expect(AppBoxes.loopItems.get('s1')!.isUnsorted, isFalse);
    expect(AppBoxes.loopItems.get('s2')!.isUnsorted, isTrue);
    await tester.tap(find.byTooltip('前の曲'));
    await tester.pumpAndSettle();
    expect(find.text('再生中: s3'), findsOneWidget);
  });

  testWidgets('その場で新しいタグを作って付けられる', (tester) async {
    await pump(tester);
    await tester.tap(find.text('新しいタグ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '寝る前');
    await tester.tap(find.text('作成して追加'));
    await tester.pumpAndSettle();
    final made = AppBoxes.tags.values.singleWhere((t) => t.name == '寝る前');
    expect(tagsOf('s1'), [made.id]);
    expect(find.text('再生中: s2'), findsOneWidget);
  });

  for (final locale in [L10n.ja, L10n.en]) {
    for (final size in const [Size(320, 568), Size(640, 320), Size(1024, 768)]) {
      testWidgets('はみ出さず、曲が替わっても下のタグが動かない（$locale $size）', (tester) async {
        L10n.use(locale);
        for (var i = 2; i < 30; i++) {
          await AppBoxes.tags
              .put('t$i', Tag(id: 't$i', name: 'とても長い名前のタグ$i' * 2, order: i));
        }
        AppBoxes.loopItems.get('s1')!
          ..title = '長い曲名' * 20
          ..customChannel = 'チャンネル' * 10;
        await pump(tester, size: size);
        expect(tester.takeException(), isNull);
        final before = tester.getTopLeft(find.text('作業用'));
        await tester.tap(find.text(L10n.current.next));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getTopLeft(find.text('作業用')), before);
      });
    }
  }

  for (final mode in TagViewMode.values) {
    testWidgets('タグの一覧（${mode.name}）: 先頭に未整理の曲数。選択・並べ替え中は押せない',
        (tester) async {
      Future<void> show({bool selecting = false}) async {
        await tester.pumpWidget(ProviderScope(
          key: UniqueKey(),
          child: MaterialApp(
            home: Scaffold(
                body: TagManagerTab(viewMode: mode, selecting: selecting)),
          ),
        ));
        await tester.pumpAndSettle();
      }

      await show();
      expect(find.text('未整理'), findsOneWidget);
      expect(find.text('3 曲'), findsOneWidget);
      expect(find.text('未整理').hitTestable(), findsOneWidget);
      await show(selecting: true);
      expect(find.text('未整理').hitTestable(), findsNothing);
      for (final i in AppBoxes.loopItems.values) {
        i.untaggedOk = true;
      }
      await show();
      expect(find.text('未整理'), findsNothing);
    });
  }
}
