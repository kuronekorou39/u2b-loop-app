import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/services/youtube_client_info.dart';
import 'package:u2b_loop_app/services/youtube_service.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _Muxed implements MuxedStreamInfo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 2026-12 から、YouTube が一体型（itag 18）を配らない動画が増えた。ANDROID の URL は 403 に
/// なるので、VISIONOS の映像専用 + 音声専用で開く
void main() {
  final muxed = StreamManifest([_Muxed()]);
  final separate = StreamManifest(const []);
  const hedge = Duration(milliseconds: 20);

  bool isVision(YoutubeApiClient c) => identical(c, YouTubeClientInfo.visionOs);

  Future<StreamManifest> resolve(
    Future<StreamManifest> Function() android,
    Future<StreamManifest> Function() vision, {
    List<String>? calls,
  }) =>
      YouTubeService.resolveManifest((c) {
        calls?.add(isVision(c) ? 'vision' : 'android');
        return isVision(c) ? vision() : android();
      }, hedgeAfter: hedge);

  group('resolveManifest', () {
    test('一体型があれば ANDROID だけで済ませる', () async {
      final calls = <String>[];
      final m = await resolve(() async => muxed, () async => separate, calls: calls);
      expect(m, same(muxed));
      expect(calls, ['android']);
    });

    test('ANDROID が 403 なら VISIONOS', () async {
      final m = await resolve(
          () async => throw YoutubeExplodeException('403'), () async => separate);
      expect(m, same(separate));
    });

    test('ANDROID に一体型が無ければ VISIONOS、それもだめなら ANDROID の分を返す', () async {
      final android = StreamManifest(const []);
      expect(await resolve(() async => android, () async => separate),
          same(separate));
      expect(await resolve(() async => android, () async => throw Exception('x')),
          same(android));
    });

    test('ANDROID がやり直し続けていても待たずに VISIONOS を返す', () async {
      final never = Completer<StreamManifest>();
      final m = await resolve(() => never.future, () async => separate)
          .timeout(const Duration(seconds: 2));
      expect(m, same(separate));
    });

    test('遅れて始めた VISIONOS がだめなら、ANDROID を待つ', () async {
      final m = await resolve(
          () => Future.delayed(const Duration(milliseconds: 80), () => muxed),
          () async => throw Exception('x'));
      expect(m, same(muxed));
    });

    test('両方だめなら、再生できない理由が分かる方を投げる', () async {
      final unplayable = VideoUnplayableException('age');
      await expectLater(
          resolve(() async => throw unplayable, () async => throw Exception('x')),
          throwsA(same(unplayable)));
      final other = Exception('vision');
      await expectLater(
          resolve(() async => throw YoutubeExplodeException('403'),
              () async => throw other),
          throwsA(same(other)));
    });

    group('最後の手（MWEB、子ども向けの動画）', () {
      Future<StreamManifest> withLast(
        Future<StreamManifest> Function() android,
        Future<StreamManifest> Function() vision,
        Future<StreamManifest> Function() last,
      ) =>
          YouTubeService.resolveManifest(
              (c) => isVision(c) ? vision() : android(),
              hedgeAfter: hedge,
              lastResort: last);

      test('ANDROID・VISIONOS どちらも取れなければ使う', () async {
        final m = await withLast(
            () async => throw YoutubeExplodeException('403'),
            () async => throw VideoUnplayableException('kids'),
            () async => muxed);
        expect(m, same(muxed));
      });

      test('ANDROID のやり直しを待たずに始める', () async {
        final never = Completer<StreamManifest>();
        final m = await withLast(() => never.future,
                () async => throw VideoUnplayableException('kids'),
                () async => muxed)
            .timeout(const Duration(seconds: 2));
        expect(m, same(muxed));
      });

      test('今までの手で取れる動画では呼ばない', () async {
        var called = false;
        Future<StreamManifest> last() async {
          called = true;
          return muxed;
        }

        expect(await withLast(() async => muxed, () async => separate, last),
            same(muxed));
        expect(
            await withLast(() async => throw YoutubeExplodeException('403'),
                () async => separate, last),
            same(separate));
        expect(called, isFalse);
      });

      test('それもだめなら、今までどおりの理由を投げる', () async {
        final unplayable = VideoUnplayableException('kids');
        await expectLater(
            withLast(() async => throw unplayable,
                () async => throw Exception('x'),
                () async => throw Exception('mweb')),
            throwsA(same(unplayable)));
      });
    });
  });

  group('pickVideoOnlyIndex', () {
    int pick(List<(int, bool)> c) => YouTubeService.pickVideoOnlyIndex(
        [for (final (h, avc) in c) (height: h, avc: avc)]);

    test('480p 以下で最大のもの。同じ高さなら H.264', () {
      expect(pick([(2160, false), (1080, true), (480, false), (480, true), (360, true)]), 3);
      expect(pick([(360, true), (480, true), (1080, true)]), 1);
    });

    test('480p 以下が無ければ一番小さいもの、候補が無ければ -1', () {
      expect(pick([(1080, true), (720, true)]), 1);
      expect(pick([]), -1);
    });
  });

  test('isVideoOnlyUrl は YouTube の一体型でない映像だけ', () {
    const base = 'https://rr1---sn-x.googlevideo.com/videoplayback?itag=';
    expect(YouTubeService.isVideoOnlyUrl('${base}135'), isTrue);
    expect(YouTubeService.isVideoOnlyUrl('${base}18'), isFalse);
    expect(YouTubeService.isVideoOnlyUrl('/data/cache/media_cache/a.v18.mp4'), isFalse);
  });
}
