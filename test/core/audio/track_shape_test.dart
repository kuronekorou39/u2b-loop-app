import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/audio/track_shape.dart';
import 'package:u2b_loop_app/core/audio/wave_bands.dart';

/// [level]（秒 → 0〜1）の鳴りの帯域の波形（3 帯域とも同じ大きさ）
WaveBands bandsOf(int seconds, double Function(double sec) level) {
  const step = WaveBands.defaultStepMs;
  final n = seconds * 1000 ~/ step;
  final v = Uint8List.fromList([
    for (var i = 0; i < n; i++) (level(i * step / 1000).clamp(0.0, 1.0) * 255).round(),
  ]);
  return WaveBands(stepMs: step, low: v, mid: v, high: v);
}

TrackShape shapeOf(int seconds, double Function(double sec) level,
        {int introSkipMs = 0, int outroSkipMs = 0}) =>
    TrackShape.of(bandsOf(seconds, level),
        durationMs: seconds * 1000, introSkipMs: introSkipMs, outroSkipMs: outroSkipMs)!;

void main() {
  group('始まり方', () {
    test('頭から鳴っている曲は cold', () {
      final s = shapeOf(120, (t) => 0.8);
      expect(s.intro, IntroType.cold);
      expect(s.riseMs, s.songStartMs);
    });

    test('静かなイントロのあとで本体が鳴る曲は soft、立ち上がりは本体の頭', () {
      final s = shapeOf(120, (t) => t < 12 ? 0.3 : 0.8);
      expect(s.intro, IntroType.soft);
      expect(s.riseMs, closeTo(12000, 600));
    });

    test('だんだん大きくなる曲は ramp', () {
      final s = shapeOf(120, (t) => t < 12 ? 0.05 + 0.75 * t / 12 : 0.8);
      expect(s.intro, IntroType.ramp);
      expect(s.riseMs, inInclusiveRange(6000, 12500));
    });

    test('飛ばす頭の先から数える', () {
      final s = shapeOf(120, (t) => t < 20 ? 0.2 : 0.8, introSkipMs: 19000);
      expect(s.songStartMs, 19000);
      expect(s.intro, IntroType.cold);
    });
  });

  group('終わり方', () {
    test('最後まで鳴って終わる曲は hard、余韻が消える所まで', () {
      final s = shapeOf(120, (t) => t < 115 ? 0.8 : (t < 117 ? 0.3 : 0.0));
      expect(s.ending, EndingType.hard);
      expect(s.exitMs, closeTo(115000, 600));
      expect(s.tailEndMs, closeTo(117000, 600));
    });

    test('静かなアウトロが続く曲は outro、頭は最後の盛り上がりの終わり', () {
      final s = shapeOf(120, (t) => t < 100 ? 0.8 : 0.3);
      expect(s.ending, EndingType.outro);
      expect(s.exitMs, closeTo(100000, 1000));
      expect(s.tailEndMs, 120000);
    });

    test('だんだん小さくなって終わる曲は fade', () {
      final s = shapeOf(120, (t) => t < 100 ? 0.8 : 0.8 * (120 - t) / 20);
      expect(s.ending, EndingType.fade);
      expect(s.exitMs, inInclusiveRange(98000, 108000));
    });

    test('終わり近くの切れ目のあとの短い音（エンドクレジット）は曲に入れない', () {
      final s = shapeOf(150, (t) => t < 120 ? 0.8 : (t < 123 ? 0.0 : 0.9));
      expect(s.songEndMs, closeTo(120000, 1000));
      expect(s.ending, EndingType.hard);
    });

    test('曲の中の溜め（切れ目のあとに 40 秒より長く続く）は切らない', () {
      final s = shapeOf(150, (t) => t < 90 ? 0.8 : (t < 93 ? 0.0 : 0.8));
      expect(s.songEndMs, 150000);
    });

    test('飛ばす終わり（エンドカード）は数えない', () {
      final s = shapeOf(120, (t) => t < 100 ? 0.8 : 0.9, outroSkipMs: 20000);
      expect(s.songEndMs, 100000);
      expect(s.ending, EndingType.hard);
    });
  });

  test('短すぎる曲・帯域が曲末まで無い曲は null', () {
    expect(
        TrackShape.of(bandsOf(10, (t) => 0.8),
            durationMs: 10000, introSkipMs: 0, outroSkipMs: 0),
        isNull);
    expect(
        TrackShape.of(bandsOf(60, (t) => 0.8),
            durationMs: 120000, introSkipMs: 0, outroSkipMs: 0),
        isNull);
  });
}
