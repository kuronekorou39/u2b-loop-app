import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:u2b_loop_app/core/storage/app_boxes.dart';
import 'package:u2b_loop_app/models/video_source.dart';
import 'package:u2b_loop_app/providers/debug_mode_provider.dart';
import 'package:u2b_loop_app/providers/player_provider.dart';
import 'package:u2b_loop_app/services/playback/hq_audio.dart';
import 'package:u2b_loop_app/widgets/settings/audio_formats_section.dart';

void main() {
  setUp(() async {
    Hive.init(null);
    await Hive.openBox(AppBoxes.settingsName, bytes: Uint8List(0));
  });
  tearDown(Hive.close);

  const AudioFormat opus = (tag: 251, label: 'Opus 131kbps', kbps: 131);
  const AudioFormat aac = (tag: 140, label: 'AAC 129kbps', kbps: 129);
  const AudioFormat premium = (tag: 774, label: 'Opus 256kbps', kbps: 256);

  Future<void> pump(WidgetTester tester, Future<List<AudioFormat>> Function() list,
      {bool debug = true}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        debugModeProvider.overrideWith((ref) {
          final n = DebugModeNotifier(ref);
          if (debug) n.enable();
          return n;
        }),
        videoSourceProvider.overrideWith((ref) => const VideoSource(
            type: VideoSourceType.youtube, uri: 'u', title: 't', videoId: 'v')),
        audioFormatsProvider.overrideWith((ref, id) => list()),
      ],
      child: const MaterialApp(home: Scaffold(body: AudioFormatsSection())),
    ));
    await tester.pump();
  }

  test('高い順に並べ、同じ形式は 1 つにまとめる', () {
    expect(HqAudio.sortFormats([aac, opus, aac, premium]), [premium, opus, aac]);
  });

  testWidgets('形式の一覧と、256kbps が見えないことを出す', (tester) async {
    await pump(tester, () async => [opus, aac]);
    expect(find.text('Opus 131kbps'), findsOneWidget);
    expect(find.text('AAC 129kbps'), findsOneWidget);
    expect(find.textContaining('見えない'), findsOneWidget);
  });

  testWidgets('256kbps があれば「あり」', (tester) async {
    await pump(tester, () async => [premium, opus]);
    expect(find.text('256kbps: あり'), findsOneWidget);
  });

  testWidgets('取れなければその旨を出す', (tester) async {
    await pump(tester, () async => throw StateError('x'));
    expect(find.text('調べられませんでした'), findsOneWidget);
  });

  testWidgets('デバッグモードでなければ調べない', (tester) async {
    var called = false;
    await pump(tester, () async {
      called = true;
      return [opus];
    }, debug: false);
    expect(called, isFalse);
    expect(find.text('Opus 131kbps'), findsNothing);
  });
}
