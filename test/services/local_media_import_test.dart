import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/services/local_media_import.dart';

class _RecordingPicker extends FilePicker {
  bool? allowCompression;
  Future<void> Function()? whilePicking;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    this.allowCompression = allowCompression;
    await whilePicking?.call();
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('写真からの取り込みは、済んだ本数が届く', () async {
    const name = 'miguelruivo.flutter.plugins.filepickerevent';
    const codec = StandardMethodCodec();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel(name), (_) async => null);
    final picker = _RecordingPicker();
    FilePicker.platform = picker;
    final log = <String>[];
    picker.whilePicking = () async {
      for (final event in [
        true,
        {'type': 'progress', 'count': 1, 'total': 2},
        {'type': 'progress', 'count': 2, 'total': 2},
        false,
      ]) {
        await messenger.handlePlatformMessage(
            name, codec.encodeSuccessEnvelope(event), (_) {});
      }
    };
    await LocalMediaImport.pick(
      fromPhotos: true,
      onFileLoading: (s) => log.add(s.name),
      onProgress: (done, total) => log.add('$done/$total'),
    );
    expect(log, ['picking', '1/2', '2/2', 'done']);
  });

  test('写真の動画は変換させずに受け取る（HEVC の変換で何分も待たされるため）', () async {
    final picker = _RecordingPicker();
    FilePicker.platform = picker;
    await LocalMediaImport.pick(fromPhotos: true);
    expect(picker.allowCompression, isFalse);
  });

  group('LocalMediaImport.uniqueName', () {
    final now = DateTime.fromMicrosecondsSinceEpoch(1234567);

    test('拡張子を残して先頭に時刻を付ける', () {
      expect(LocalMediaImport.uniqueName('song.flac', now), '1234567_song.flac');
    });

    test('パスの区切りは _ に置き換える', () {
      expect(LocalMediaImport.uniqueName('a/b\\c:d.mp4', now), '1234567_a_b_c_d.mp4');
    });
  });

  test('音楽の形式も選べる', () {
    expect(LocalMediaImport.extensions, containsAll(['flac', 'mp3', 'm4a', 'mp4']));
  });

  test('アプリが移したファイルだけを自分のものとみなす', () {
    expect(LocalMediaImport.isOwned('/var/mobile/Containers/Data/Application/X/Documents/local/1_a.flac'), isTrue);
    expect(LocalMediaImport.isOwned('/private/var/mobile/Library/Mobile Documents/a.flac'), isFalse);
    expect(LocalMediaImport.isOwned('content://media/external/audio/1'), isFalse);
  });
}
