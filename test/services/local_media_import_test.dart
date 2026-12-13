import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/services/local_media_import.dart';

class _RecordingPicker extends FilePicker {
  bool? allowCompression;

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
    return null;
  }
}

void main() {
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
