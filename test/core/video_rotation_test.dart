import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/video_rotation.dart';

void main() {
  test('縦に撮った動画は 90 度', () {
    expect(
        quarterTurnsFromTrackList(
            '[{"id":1,"type":"audio","selected":true},'
            '{"id":1,"type":"video","selected":true,"demux-rotation":90}]'),
        1);
  });

  test('逆さ・反対向きも読む', () {
    expect(quarterTurnsFromTrackList('[{"type":"video","demux-rotation":180}]'), 2);
    expect(quarterTurnsFromTrackList('[{"type":"video","demux-rotation":270}]'), 3);
  });

  test('印が無ければ 0（前の動画の向きを残さない）', () {
    expect(quarterTurnsFromTrackList('[{"type":"video","selected":true}]'), 0);
  });

  test('映像が無い・読めないときは null', () {
    expect(quarterTurnsFromTrackList('[]'), isNull);
    expect(quarterTurnsFromTrackList(''), isNull);
    expect(quarterTurnsFromTrackList('[{"type":"audio"}]'), isNull);
    expect(quarterTurnsFromTrackList('[{"type":"video","albumart":true}]'), isNull);
  });
}
