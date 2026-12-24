import 'dart:io';
import 'dart:typed_data';

/// 落とした動画・音声が最後までそろっているかを、中身の区切りをたどって確かめる。
///
/// mp4 は「長さ + 種類 + 中身」の箱が並ぶ形なので、頭から順に飛ばしていって
/// ちょうどファイルの終わりに着けば、途中で切れても別の部分が紛れ込んでもいない
class MediaIntegrity {
  MediaIntegrity._();

  static const _headerBytes = 8;
  static const _longHeaderBytes = 16;

  /// 確かめ済みのファイル（同じものを開くたびに読み直さない）
  static final _verified = <String>{};

  /// mp4 でなければ（webm など）調べようがないので true
  static Future<bool> isIntact(File file) async {
    RandomAccessFile? raf;
    try {
      final length = await file.length();
      final key = '${file.path}|$length';
      if (_verified.contains(key)) return true;
      raf = await file.open();
      var pos = 0;
      while (pos < length) {
        if (pos + _headerBytes > length) return false;
        await raf.setPosition(pos);
        final head = ByteData.sublistView(await raf.read(_longHeaderBytes));
        if (pos == 0 && !_isMp4(head)) return true;
        var size = head.getUint32(0);
        if (size == 0) break; // 「ファイルの終わりまで」の印
        if (size == 1) {
          if (head.lengthInBytes < _longHeaderBytes) return false;
          size = head.getUint64(8);
        }
        if (size < _headerBytes || pos + size > length) return false;
        pos += size;
      }
      _verified.add(key);
      return true;
    } catch (_) {
      return false;
    } finally {
      await raf?.close();
    }
  }

  static bool _isMp4(ByteData head) =>
      String.fromCharCodes(head.buffer.asUint8List(head.offsetInBytes + 4, 4)) ==
      'ftyp';
}
