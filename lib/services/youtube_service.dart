import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/video_source.dart';
import 'youtube_client_info.dart';
import 'youtube_http.dart';

/// Androidクライアント + contentCheckOk/racyCheckOk
/// TVクライアントはBot判定されやすいため、Androidベースで警告回避
final _androidContentCheck = YoutubeApiClient({
  'context': {'client': YouTubeClientInfo.context()},
  'contentCheckOk': true,
  'racyCheckOk': true,
}, YouTubeClientInfo.playerEndpoint);

class YouTubeService {
  static const _networkTimeout = Duration(seconds: 30);

  final yt = newYoutubeExplode();

  /// ストリームマニフェストを取得（コンテンツ警告付き動画にも対応）
  Future<StreamManifest> getManifestWithFallback(String videoId) async {
    try {
      return await yt.videos.streamsClient
          .getManifest(videoId)
          .timeout(_networkTimeout);
    } on VideoUnplayableException {
      // コンテンツ警告等で再生不可の場合、contentCheckOk付きで再試行
      // TVクライアントはBot判定されやすいため、Android+contentCheckOkを使用
      return await yt.videos.streamsClient
          .getManifest(
            videoId,
            ytClients: [_androidContentCheck, YoutubeApiClient.tv],
          )
          .timeout(_networkTimeout);
    }
  }

  /// 取得済みマニフェストから再生用ストリームURLを選ぶ。
  /// muxed(音声+映像一体)を優先し、無ければvideoOnlyの最高画質にフォールバックする。
  ///
  /// muxed は 360p しか配られず音声も 96kbps なので、音声は別途 HqAudio が
  /// 音声専用ストリームを落として重ねる（ここで選ぶのは映像の土台）
  static String pickStreamUrl(StreamManifest manifest) {
    final muxed = manifest.muxed.sortByVideoQuality();
    if (muxed.isNotEmpty) return muxed.last.url.toString();
    final videoOnly = manifest.videoOnly.sortByVideoQuality();
    if (videoOnly.isNotEmpty) return videoOnly.last.url.toString();
    throw Exception('再生可能なストリームがありません');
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
