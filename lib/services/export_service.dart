import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../core/l10n.dart';
import '../core/native_channels.dart';
import '../core/ui/share_origin.dart';

enum ExportFormat { mp4, audioOnly }

class ExportResult {
  final bool success;

  /// 保存先の表示用パス（ギャラリー保存時は "Movies/U2BLoop/foo.mp4" 等、
  /// 共有フォールバック時は一時ファイルの絶対パス）
  final String? outputPath;

  /// 端末のギャラリー/ミュージックへ直接保存済みか。
  /// false の場合は呼び出し側で [shareExported] による共有が必要（Android 9以前）。
  final bool savedToGallery;
  final String? error;

  /// 途中でやめた
  final bool cancelled;
  const ExportResult({
    required this.success,
    this.outputPath,
    this.savedToGallery = false,
    this.error,
    this.cancelled = false,
  });

  factory ExportResult.fromNative(Map? result) {
    if (result == null) {
      return ExportResult(success: false, error: L10n.current.exportNoResult);
    }
    return ExportResult(
      success: result['success'] as bool? ?? false,
      outputPath: result['outputPath'] as String?,
      savedToGallery: result['savedToGallery'] as bool? ?? false,
      error: result['error'] as String?,
      cancelled: result['cancelled'] as bool? ?? false,
    );
  }
}

class ExportService {

  /// AB区間をトリミングしてファイルに書き出す
  Future<ExportResult> exportRegion({
    required String inputUri,
    required int startMs,
    required int endMs,
    required ExportFormat format,
    required String title,
  }) async {
    try {
      final result = await NativeChannels.export.invokeMethod<Map>('exportRegion', {
        'inputUri': inputUri,
        'startMs': startMs,
        'endMs': endMs,
        'audioOnly': format == ExportFormat.audioOnly,
        'title': title,
      });

      return ExportResult.fromNative(result);
    } on PlatformException catch (e) {
      return ExportResult(success: false, error: e.message);
    }
  }

  /// 複数の区間を 1 本につないで書き出す。区間の端で正確に切るため再エンコードする
  /// （[exportRegion] の無変換はキーフレームでしか切れない）。
  /// [onProgress] は 0〜1
  Future<ExportResult> exportRegions({
    required String inputUri,
    required List<(int, int)> ranges,
    required ExportFormat format,
    required String title,
    void Function(double progress)? onProgress,
  }) async {
    final channel = NativeChannels.export;
    channel.setMethodCallHandler((call) async {
      if (call.method == 'exportProgress') {
        onProgress?.call((call.arguments as num).toDouble() / 100);
      }
    });
    try {
      final result = await channel.invokeMethod<Map>('exportRegions', {
        'inputUri': inputUri,
        'startsMs': [for (final r in ranges) r.$1],
        'endsMs': [for (final r in ranges) r.$2],
        'audioOnly': format == ExportFormat.audioOnly,
        'title': title,
      });
      return ExportResult.fromNative(result);
    } on PlatformException catch (e) {
      return ExportResult(success: false, error: e.message);
    } finally {
      channel.setMethodCallHandler(null);
    }
  }

  /// [exportRegions] を途中でやめる
  Future<void> cancelExportRegions() async {
    try {
      await NativeChannels.export.invokeMethod<void>('cancelExportRegions');
    } on PlatformException {
      // もう終わっている
    }
  }

  /// 直前の [muxVideoAudio] が失敗した理由
  String? lastMuxError;

  /// 別々にダウンロードした映像専用/音声専用ファイルを1つのMP4へ結合する
  /// （ネイティブMediaMuxerでremux、再エンコードなし）。高解像度オフライン保存用。
  /// 成功時は true。
  Future<bool> muxVideoAudio({
    required String videoPath,
    required String audioPath,
    required String outputPath,
  }) async {
    try {
      final result = await NativeChannels.export.invokeMethod<Map>('muxVideoAudio', {
        'videoPath': videoPath,
        'audioPath': audioPath,
        'outputPath': outputPath,
      });
      lastMuxError = result?['error'] as String?;
      return result?['success'] as bool? ?? false;
    } on PlatformException catch (e) {
      lastMuxError = e.message;
      return false;
    }
  }

  /// 書き出した一時ファイルを共有シート経由で保存/送信する。
  ///
  /// - ファイルをDartのメモリに読み込まずパスで渡すため、長尺MP4でもOOMしない。
  /// - 共有時のファイル名は元ファイルのbasenameがそのまま使われる
  ///   （share_plus 10.x はパス指定XFileの fileNameOverrides を無視するため、
  ///    ネイティブ側で `<タイトル>.<拡張子>` のクリーンな名前を付けている）。
  /// - 受信側アプリがコピーし終える前に消えるのを防ぐため、ここでは一時ファイルを
  ///   削除しない。古い書き出しは次回 [exportRegion] 実行時にネイティブ側でまとめて掃除する。
  Future<void> shareExported({
    required String outputPath,
    required ExportFormat format,
    String? subject,
  }) async {
    final mime = format == ExportFormat.audioOnly ? 'audio/mp4' : 'video/mp4';
    await Share.shareXFiles(
      [XFile(outputPath, mimeType: mime)],
      subject: subject,
      sharePositionOrigin: shareOrigin(),
    );
  }
}
