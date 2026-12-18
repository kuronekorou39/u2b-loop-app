import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../core/l10n.dart';
import '../models/video_source.dart';
import 'youtube_client_info.dart';
import 'youtube_http.dart';
import 'youtube_js_solver.dart';

/// Androidクライアント + contentCheckOk/racyCheckOk
/// TVクライアントはBot判定されやすいため、Androidベースで警告回避
final _androidContentCheck = YoutubeApiClient({
  'context': {'client': YouTubeClientInfo.context()},
  'contentCheckOk': true,
  'racyCheckOk': true,
}, YouTubeClientInfo.playerEndpoint);

/// 1 つのクライアントで試した結果（取れたマニフェストか、失敗の理由）
typedef _Attempt = ({StreamManifest? manifest, Object? error, StackTrace? stack});

class YouTubeService {
  static const _networkTimeout = Duration(seconds: 30);

  final yt = newYoutubeExplode();

  /// 映像専用で開くときの高さの上限。一体型（360p）のつもりで作ってあるので、
  /// 通信量と、同時に最大 3 台で再生する負荷を大きく変えない範囲にする
  static const maxVideoOnlyHeight = 480;

  /// ストリームマニフェストを取得（コンテンツ警告付き動画にも対応）
  Future<StreamManifest> getManifestWithFallback(String videoId) =>
      resolveManifest(
        (client) => yt.videos.streamsClient
            .getManifest(videoId, ytClients: [client]).timeout(_networkTimeout),
        lastResort: () => _solvingYt.videos.streamsClient.getManifest(videoId,
            ytClients: [YoutubeApiClient.mweb]).timeout(_networkTimeout),
      );

  /// 暗号を解ける YoutubeExplode（[WebViewJsSolver]）。ANDROID・VISIONOS で取れない
  /// 子ども向けの動画を MWEB で取るときだけ使う
  static final _solvingYt = YoutubeExplode(
    httpClient: YoutubeHttpClient(YoutubeRequestClient(http.Client())),
    jsSolver: WebViewJsSolver.instance,
  );

  /// クライアントを順に試す手順（[get] は 1 つのクライアントで取る。テスト用に分けてある）。
  ///
  /// 1. ANDROID: 一体型（360p）があればそれを使う
  /// 2. VISIONOS: 映像専用と音声専用だけ。2026-12 から YouTube が一体型を配らない動画が増え、
  ///    ANDROID の URL は 403 になる（kJQP7kiw5Fk など）ので、その受け皿。
  ///    **このときの映像には音が無い**ので、使う側は [needsSeparateAudio] を見て音声を付ける
  ///
  /// 既定の流れに任せると最後に TV を試すが、どの動画も通らず、本当の原因が
  /// 「The page needs to be reloaded.」に隠れるので使わない
  ///
  /// ライブラリは 403 でも 5 回やり直す（約 7 秒）ので、[hedgeAfter] たっても ANDROID が
  /// 決まらなければ VISIONOS も並行して試し、先に使えた方を返す
  ///
  /// 3. どちらも駄目なら [lastResort]（MWEB + 暗号を解く）。子ども向けの動画は ANDROID の
  ///    URL が 1MB の先で 403、VISIONOS は「ご覧いただけません」になるが、MWEB なら
  ///    一体型（360p）が最後まで取れる。ふつうの動画はここまで来ないので、今までどおり
  static Future<StreamManifest> resolveManifest(
    Future<StreamManifest> Function(YoutubeApiClient client) get, {
    Duration hedgeAfter = const Duration(seconds: 2),
    Future<StreamManifest> Function()? lastResort,
  }) async {
    _Attempt? android;
    final androidRun = _attempt(() => _getAndroid(get)).then((r) => android = r);
    await Future.any([androidRun, Future<void>.delayed(hedgeAfter)]);
    final early = android?.manifest;
    if (early != null && early.muxed.isNotEmpty) return early;

    _Attempt? vision;
    final visionRun = _attempt(() => get(YouTubeClientInfo.visionOs))
        .then((r) => vision = r);
    if (android == null) await Future.any([androidRun, visionRun]);
    final late = android?.manifest;
    if (late != null && late.muxed.isNotEmpty) return late;
    final v = (await visionRun).manifest;
    if (v != null) return v;

    // VISIONOS が駄目なら、ANDROID のやり直し（403 で約 7 秒）を待たずに最後の手も始め、
    // 先に取れた方を使う
    final lastRun = lastResort == null ? null : _attempt(lastResort);
    if (lastRun != null) {
      final first = Completer<StreamManifest?>();
      void offer(_Attempt r) {
        if (r.manifest != null && !first.isCompleted) first.complete(r.manifest);
      }

      androidRun.then((_) => offer(android!));
      lastRun.then(offer);
      Future.wait([androidRun, lastRun]).then((_) {
        if (!first.isCompleted) first.complete(null);
      });
      final m = await first.future;
      if (m != null) return m;
      debugPrint('[YouTube] MWEB でも取れませんでした: ${(await lastRun).error}');
    }
    final a = await androidRun;
    if (a.manifest != null) return a.manifest!;
    // 年齢制限などの理由が分かっていればそれを伝える
    final failed = a.error is VideoUnplayableException ? a : vision!;
    Error.throwWithStackTrace(failed.error!, failed.stack!);
  }

  static Future<StreamManifest> _getAndroid(
      Future<StreamManifest> Function(YoutubeApiClient client) get) async {
    try {
      return await get(YoutubeApiClient.androidSdkless);
    } on VideoUnplayableException {
      // コンテンツ警告等で再生不可の場合、contentCheckOk付きで再試行
      return get(_androidContentCheck);
    }
  }

  static Future<_Attempt> _attempt(
      Future<StreamManifest> Function() run) async {
    try {
      return (manifest: await run(), error: null, stack: null);
    } catch (e, s) {
      return (manifest: null, error: e, stack: s);
    }
  }

  /// [pickStreamUrl] が選ぶ映像に音が入っていないか（音声専用を別に付ける必要がある）
  static bool needsSeparateAudio(StreamManifest manifest) =>
      manifest.muxed.isEmpty;

  /// 一体型の itag（360p と、昔の動画に残る 720p）
  static const _muxedItags = {'18', '22'};

  /// [uri] が音の入っていない YouTube の映像の URL か（書き出しが無音になるのを防ぐ）
  static bool isVideoOnlyUrl(String uri) {
    final u = Uri.tryParse(uri);
    if (u == null || !u.host.endsWith('googlevideo.com')) return false;
    final itag = u.queryParameters['itag'];
    return itag != null && !_muxedItags.contains(itag);
  }

  /// 取得済みマニフェストから再生用ストリームURLを選ぶ。
  /// muxed(音声+映像一体)を優先し、無ければ映像専用（[needsSeparateAudio]）。
  ///
  /// muxed は 360p しか配られず音声も 96kbps なので、音声は別途 HqAudio が
  /// 音声専用ストリームを落として重ねる（ここで選ぶのは映像の土台）
  static String pickStreamUrl(StreamManifest manifest) {
    final stream = pickVideoStream(manifest);
    if (stream == null) throw Exception(L10n.current.noPlayableStream);
    return stream.url.toString();
  }

  /// [pickStreamUrl] が選ぶストリーム（自動キャッシュも同じものを落とす）。無ければ null
  static VideoStreamInfo? pickVideoStream(StreamManifest manifest) {
    final muxed = manifest.muxed.sortByVideoQuality();
    if (muxed.isNotEmpty) return muxed.last;
    final list = manifest.videoOnly.toList();
    final i = pickVideoOnlyIndex([
      for (final v in list)
        (
          // 縦長の動画は幅の方が「〜p」にあたる
          height: min(v.videoResolution.width, v.videoResolution.height),
          avc: v.videoCodec.startsWith('avc'),
        ),
    ]);
    return i < 0 ? null : list[i];
  }

  /// 映像専用の選び方（純粋な計算。テスト用に分けてある）。
  /// [maxVideoOnlyHeight] 以下で最大のもの、無ければ一番小さいもの。
  /// 同じ高さならどの端末でもハードウェアで再生できる H.264。候補が無ければ -1
  static int pickVideoOnlyIndex(List<({int height, bool avc})> candidates) {
    var best = -1;
    for (var i = 0; i < candidates.length; i++) {
      if (best < 0) {
        best = i;
        continue;
      }
      final c = candidates[i];
      final b = candidates[best];
      if (c.height == b.height) {
        if (c.avc && !b.avc) best = i;
        continue;
      }
      final cFits = c.height <= maxVideoOnlyHeight;
      final bFits = b.height <= maxVideoOnlyHeight;
      if (cFits != bFits ? cFits : (cFits == (c.height > b.height))) best = i;
    }
    return best;
  }

  /// 動画の長さだけを問い合わせる（解析の前に長すぎる曲を省くため）。取れなければ null
  Future<Duration?> getDuration(String videoId) async {
    try {
      return (await yt.videos.get(videoId).timeout(_networkTimeout)).duration;
    } catch (_) {
      return null;
    }
  }

  /// 動画の説明文（チャプターの取り込みに使う）。取れなければ null
  Future<String?> getDescription(String videoId) async {
    try {
      return (await yt.videos.get(videoId).timeout(_networkTimeout)).description;
    } catch (_) {
      return null;
    }
  }

  Future<VideoSource> getVideoSource(String videoId) async {
    final video = await yt.videos.get(videoId).timeout(_networkTimeout);
    final manifest = await getManifestWithFallback(videoId);
    return VideoSource(
      type: VideoSourceType.youtube,
      uri: pickStreamUrl(manifest),
      title: video.title,
      videoId: videoId,
      thumbnailUrl: video.thumbnails.highResUrl,
    );
  }

  void dispose() => yt.close();
}
