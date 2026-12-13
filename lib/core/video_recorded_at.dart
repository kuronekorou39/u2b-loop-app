import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// mp4 / mov に書かれている撮影日時（撮った場所の時刻）。読めなければ null。
///
/// 目次（moov）だけを読む。iPhone の動画は時差つきの文字でも撮影日時を持つのでそれを優先し、
/// 無ければ目次の作成日時（UTC）を使う
Future<DateTime?> videoRecordedAt(String path) async {
  RandomAccessFile? file;
  try {
    file = await File(path).open();
    final moov = await _readMoov(file);
    return moov == null ? null : recordedAtFromMoov(moov);
  } on FileSystemException {
    return null;
  } finally {
    await file?.close();
  }
}

/// 目次がこれより大きければ壊れているとみなして読まない
const _maxMoovBytes = 64 * 1024 * 1024;

Future<Uint8List?> _readMoov(RandomAccessFile file) async {
  final length = await file.length();
  var offset = 0;
  while (offset + 8 <= length) {
    await file.setPosition(offset);
    final head = ByteData.sublistView(await file.read(16));
    if (head.lengthInBytes < 8) return null;
    final type = head.getUint32(4);
    var size = head.getUint32(0);
    if (size == 1 && head.lengthInBytes == 16) size = head.getUint64(8);
    if (size == 0) size = length - offset;
    if (size < 8) return null;
    if (type == 0x6D6F6F76) {
      if (size > _maxMoovBytes) return null;
      await file.setPosition(offset);
      return file.read(size);
    }
    offset += size;
  }
  return null;
}

final _creationDate =
    RegExp(r'(\d{4})-(\d\d)-(\d\d)T(\d\d):(\d\d):(\d\d)[+-]\d\d:?\d\d');

DateTime? recordedAtFromMoov(Uint8List moov) {
  final text = latin1.decode(moov);
  if (text.contains('com.apple.quicktime.creationdate')) {
    if (_creationDate.firstMatch(text) case final m?) {
      final v = [for (var i = 1; i <= 6; i++) int.parse(m[i]!)];
      return DateTime(v[0], v[1], v[2], v[3], v[4], v[5]);
    }
  }
  final mvhd = text.indexOf('mvhd');
  if (mvhd < 0 || mvhd + 16 > moov.length) return null;
  final data = ByteData.sublistView(moov, mvhd + 4);
  final seconds = data.getUint8(0) == 1 ? data.getUint64(4) : data.getUint32(4);
  if (seconds == 0) return null;
  return DateTime.utc(1904).add(Duration(seconds: seconds)).toLocal();
}
