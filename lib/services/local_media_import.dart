import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../core/video_recorded_at.dart';

/// ローカルの動画・音楽を選んで、アプリで使い続けられる場所に置く。
///
/// - Android: 1 つの選択画面で動画も音楽も選べる（content:// のまま使う）
/// - iOS: 写真ライブラリ（動画）と「ファイル」（動画・音楽）の 2 つの入口がある。
///   どちらも選んだファイルは一時フォルダに複製されて OS に消されることがあるので、
///   Documents/local に移してから登録する
class LocalMediaImport {
  LocalMediaImport._();

  /// file_picker が取り込みの様子を流すチャネル。
  /// iOS の写真は「始まり（true）・1 本ごとの {count, total}・終わり（false）」が届くが、
  /// file_picker 8 の Dart 側は true / false しか読めず件数で例外になるので、自分で聞く
  static const _progressChannel =
      EventChannel('miguelruivo.flutter.plugins.filepickerevent');

  static const _dirName = 'local';

  /// 「ファイル」から選べる形式（mpv で再生でき、iOS の AVFoundation で波形も取れるもの）
  static const extensions = [
    'mp4', 'm4v', 'mov', 'mkv', 'webm',
    'mp3', 'm4a', 'aac', 'wav', 'flac', 'ogg', 'opus',
  ];

  /// 選ぶ画面を開く。[fromPhotos] は iOS の写真ライブラリ（動画だけ）。
  /// [onProgress] は写真からの取り込みで、済んだ本数と全体の本数
  static Future<FilePickerResult?> pick({
    required bool fromPhotos,
    void Function(FilePickerStatus)? onFileLoading,
    void Function(int done, int total)? onProgress,
  }) async {
    if (!fromPhotos) return _pick(false, onFileLoading);
    final subscription =
        _progressChannel.receiveBroadcastStream().listen((event) {
      switch (event) {
        case bool loading:
          onFileLoading
              ?.call(loading ? FilePickerStatus.picking : FilePickerStatus.done);
        case {'count': final int done, 'total': final int total}:
          onProgress?.call(done, total);
      }
    });
    try {
      return await _pick(true, null);
    } finally {
      await subscription.cancel();
    }
  }

  static Future<FilePickerResult?> _pick(
      bool fromPhotos, void Function(FilePickerStatus)? onFileLoading) {
    return FilePicker.platform.pickFiles(
      type: fromPhotos ? FileType.video : FileType.custom,
      allowedExtensions: fromPhotos ? null : extensions,
      allowMultiple: true,
      // true（既定）だと iOS が HEVC の動画を 1 本ずつ H.264 に変換して渡すので、
      // 何本も選ぶと何分も待たされる。HEVC のまま再生できるので元の形で受け取る
      allowCompression: false,
      onFileLoading: onFileLoading,
    );
  }

  /// 選んだファイルを残る場所に移し、登録に使うパスを返す（iOS 以外はそのまま）
  static Future<String> persist(String path, String name) async {
    if (!Platform.isIOS) return path;
    final source = File(path);
    if (!await source.exists()) return path;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_dirName');
    if (!await dir.exists()) await dir.create(recursive: true);
    final target = File('${dir.path}/${uniqueName(name, DateTime.now())}');
    try {
      return (await source.rename(target.path)).path;
    } on FileSystemException {
      // 別のボリュームなどで移せないときは複製する
      return (await source.copy(target.path)).path;
    }
  }

  /// file_picker が iOS の写真に付ける仮の名前（元のファイル名は受け取れない）
  static final _placeholderName = RegExp(r'^image_[0-9A-F-]{36}_\d+\.\w+$');

  static bool isPlaceholderName(String name) => _placeholderName.hasMatch(name);

  /// 一覧に出す曲名。仮の名前なら撮影日時にする（「2026-12-13 19:34」）。
  /// 撮影日時が読めなければそのまま
  static Future<String> titleFor(String path, String name) async {
    if (!isPlaceholderName(name)) return name;
    final at = await videoRecordedAt(path);
    if (at == null) return name;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${at.year}-${two(at.month)}-${two(at.day)} '
        '${two(at.hour)}:${two(at.minute)}';
  }

  /// [persist] で移したファイルか（Files や写真の元のファイルは消さないために見分ける）
  static bool isOwned(String path) => path.contains('/Documents/$_dirName/');

  /// 曲を消したときに、アプリが移したファイルも消す
  static Future<void> deleteOwned(String path) async {
    if (!isOwned(path)) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  /// 「すべてのデータを削除」で、移したファイルをまとめて消す
  static Future<void> clearAll() async {
    if (!Platform.isIOS) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/$_dirName');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  /// 同じ名前のファイルを何度選んでもぶつからない名前（拡張子は残す。AVFoundation が形式を見分けるため）
  static String uniqueName(String name, DateTime now) {
    final safe = name.replaceAll(RegExp(r'[/\\:]'), '_');
    return '${now.microsecondsSinceEpoch}_$safe';
  }
}
