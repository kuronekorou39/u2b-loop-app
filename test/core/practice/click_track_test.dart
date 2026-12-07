import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/practice/click_track.dart';

void main() {
  /// [ms] の位置から 10ms の間に音があるか
  bool soundsAt(ClickTrack track, double ms) {
    final data = ByteData.sublistView(track.wav);
    final start = (ms * ClickTrack.sampleRate / 1000).round();
    for (var i = start; i < start + ClickTrack.sampleRate ~/ 100; i++) {
      if (data.getInt16(44 + i * 2, Endian.little).abs() > 1000) return true;
    }
    return false;
  }

  test('カウントインのあと、周の頭から拍ごとにクリックが並ぶ', () {
    final track = ClickTrack.build(
        beatMs: 500, countInBeats: 3, repMs: 2000, clicks: true)!;
    expect(track.leadMs, 1500);
    expect(track.clickTimesMs, [0, 500, 1000, 1500, 2000, 2500, 3000]);
    for (final ms in track.clickTimesMs) {
      expect(soundsAt(track, ms), isTrue, reason: '$ms');
    }
    expect(soundsAt(track, 250), isFalse);
  });

  test('WAV として読める形（長さがヘッダーと合う）', () {
    final track = ClickTrack.build(
        beatMs: 500, countInBeats: 2, repMs: 1000, clicks: true)!;
    final data = ByteData.sublistView(track.wav);
    expect(String.fromCharCodes(track.wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(track.wav.sublist(8, 12)), 'WAVE');
    expect(data.getUint32(4, Endian.little), track.wav.length - 8);
    expect(data.getUint32(40, Endian.little), track.wav.length - 44);
    expect(data.getUint32(24, Endian.little), ClickTrack.sampleRate);
  });

  test('クリックがオフならカウントインだけ。どちらも無ければ作らない', () {
    final track = ClickTrack.build(
        beatMs: 500, countInBeats: 4, repMs: 5000, clicks: false)!;
    expect(track.clickTimesMs, [0, 500, 1000, 1500]);
    expect(
        ClickTrack.build(
            beatMs: 500, countInBeats: 0, repMs: 5000, clicks: false),
        isNull);
  });

  test('カウントインなしでも、クリックは周の頭から', () {
    final track = ClickTrack.build(
        beatMs: 1000, countInBeats: 0, repMs: 3000, clicks: true)!;
    expect(track.leadMs, 0);
    expect(track.clickTimesMs, [0, 1000, 2000]);
  });

  test('テンポが分からなければ、周の頭の前の合図と、周の終わりの音だけ', () {
    final track = ClickTrack.build(
        beatMs: null, countInBeats: 4, repMs: 4000, clicks: true)!;
    expect(track.leadMs, ClickTrack.cueLeadMs);
    expect(track.clickTimesMs, [0, ClickTrack.cueLeadMs + 4000]);
  });

  test('長い周はクリックを上限の長さで止める', () {
    final track = ClickTrack.build(
        beatMs: 1000, countInBeats: 0, repMs: 300000, clicks: true)!;
    expect(track.clickTimesMs.last, lessThan(ClickTrack.maxRepMs));
  });
}
