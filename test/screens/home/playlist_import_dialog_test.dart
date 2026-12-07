import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/models/tag.dart';
import 'package:u2b_loop_app/screens/home/playlist_import_dialog.dart';
import 'package:u2b_loop_app/services/playlist_service.dart';

void main() {
  final videos = [
    for (var i = 0; i < 5; i++)
      PlaylistVideoInfo(id: 'video_____$i', title: '曲$i'),
  ];
  final tags = [
    for (var i = 0; i < 30; i++) Tag(id: 't$i', name: 'タグ$i', order: i),
  ];
  final submit = find.byKey(const ValueKey('importSubmit'));

  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(submit).onPressed != null;

  /// ダイアログを開く。[data] を渡さなければ読み込みは終わらない（[completer] で終える）
  Future<List<PlaylistImportChoice?>> open(
    WidgetTester tester, {
    PlaylistData? data,
    Completer<PlaylistData>? completer,
    String? videoId,
    Set<String> existing = const {},
    List<Tag> tags = const [],
    bool isMix = false,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final results = <PlaylistImportChoice?>[];
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(await showPlaylistImportDialog(
            context,
            fetch: ({isCancelled, onProgress}) async =>
                data ?? await (completer ?? Completer()).future,
            isMix: isMix,
            videoId: videoId,
            existingVideoIds: existing,
            tags: tags,
          )),
          child: const Text('開く'),
        ),
      ),
    ));
    await tester.tap(find.text('開く'));
    await tester.pump();
    await tester.pump();
    return results;
  }

  testWidgets('プレイリストだけの URL: 名前と曲数が出て、そのまま全部を追加できる', (tester) async {
    final results = await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos));
    expect(find.text('お気に入り'), findsWidgets);
    expect(find.text('5 曲'), findsOneWidget);
    expect(find.text('この動画だけ'), findsNothing);
    expect(find.text('追加（5 曲）'), findsOneWidget);

    await tester.tap(submit);
    await tester.pumpAndSettle();
    final choice = results.single as ImportPlaylistVideos;
    expect(choice.videos.length, 5);
    expect(choice.select, isFalse);
    // 既定はプレイリスト名のタグを作って付ける
    expect(choice.tag, (existingId: null, createName: 'お気に入り'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('動画も指す URL: 選ぶまで追加できない。動画だけなら読み込みを待たない', (tester) async {
    final completer = Completer<PlaylistData>();
    final results =
        await open(tester, completer: completer, videoId: videos[2].id);
    expect(find.text('読み込み中…'), findsOneWidget);
    expect(enabled(tester), isFalse);

    await tester.tap(find.byKey(const ValueKey('importTargetVideo')));
    await tester.pump();
    expect(enabled(tester), isTrue);

    // 読み込みが済むと、動画の曲名と曲数が出る
    completer.complete(PlaylistData(title: 'お気に入り', videos: videos));
    await tester.pump();
    await tester.pump();
    expect(find.text('曲2'), findsOneWidget);
    expect(find.text('5 曲'), findsOneWidget);

    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(results.single, isA<ImportSingleVideo>());
  });

  testWidgets('動画も指す URL でプレイリスト全体を選ぶ', (tester) async {
    final results = await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos),
        videoId: videos[0].id);
    expect(enabled(tester), isFalse);
    expect(find.text('追加する曲'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('importTargetPlaylist')));
    await tester.pump();
    expect(find.text('追加する曲'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect((results.single as ImportPlaylistVideos).videos.length, 5);
  });

  testWidgets('登録済みがあれば新規のみが既定。すべて・選ぶ にも変えられる', (tester) async {
    final existing = {videos[0].id, videos[1].id};
    var results = await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos),
        existing: existing);
    expect(find.text('5 曲 · 2 曲は登録済み'), findsOneWidget);
    expect(find.text('追加（3 曲）'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect((results.single as ImportPlaylistVideos).videos.length, 3);

    results = await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos),
        existing: existing);
    await tester.tap(find.text('すべて 5'));
    await tester.pump();
    expect(find.text('追加（5 曲）'), findsOneWidget);
    await tester.tap(find.text('選ぶ…'));
    await tester.pump();
    expect(find.text('曲を選ぶ'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    final choice = results.single as ImportPlaylistVideos;
    expect(choice.select, isTrue);
    expect(choice.duplicateIds, existing);
    expect(choice.allVideos.length, 5);
  });

  testWidgets('全部が登録済みなら、選ぶまで追加できない', (tester) async {
    await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos),
        existing: {for (final v in videos) v.id});
    expect(find.textContaining('新規のみ'), findsNothing);
    expect(enabled(tester), isFalse);
    await tester.tap(find.text('すべて 5'));
    await tester.pump();
    expect(enabled(tester), isTrue);
  });

  testWidgets('タグ: ほかのタグを選ぶ / 付けない / 同じ名前があれば作らない', (tester) async {
    var results = await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos), tags: tags);
    expect(find.text('タグ0'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('importTagPick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('タグ2'));
    await tester.pumpAndSettle();
    expect(find.text('タグ2'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect((results.single as ImportPlaylistVideos).tag,
        (existingId: 't2', createName: null));

    results = await open(tester,
        data: PlaylistData(title: 'お気に入り', videos: videos), tags: tags);
    await tester.tap(find.text('付けない'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect((results.single as ImportPlaylistVideos).tag,
        (existingId: null, createName: null));

    results = await open(tester,
        data: PlaylistData(title: 'タグ3', videos: videos), tags: tags);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect((results.single as ImportPlaylistVideos).tag,
        (existingId: 't3', createName: null));
    expect(tester.takeException(), isNull);
  });

  testWidgets('取得できなければ理由を出す。動画だけは追加できる', (tester) async {
    final results = await open(tester,
        data: const PlaylistData(title: '', videos: []),
        videoId: videos[0].id,
        isMix: true);
    expect(find.textContaining('ミックスリストを取得できませんでした'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('importTargetPlaylist')));
    await tester.pump();
    expect(enabled(tester), isFalse);
    await tester.tap(find.byKey(const ValueKey('importTargetVideo')));
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(results.single, isA<ImportSingleVideo>());
  });

  testWidgets('長い名前でも 360 幅で溢れない', (tester) async {
    await open(tester,
        data: PlaylistData(
            title: 'とても長いプレイリストの名前' * 6,
            videos: [
              PlaylistVideoInfo(id: videos[0].id, title: 'とても長い曲の名前' * 8),
              ...videos.skip(1),
            ]),
        videoId: videos[0].id,
        existing: {videos[1].id},
        tags: tags);
    await tester.tap(find.byKey(const ValueKey('importTargetPlaylist')));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
