import 'dart:math';
import 'dart:typed_data';

/// 練習の「見本なし」の 1 周ぶんのクリック音（カウントイン + 周の間の拍）を 1 本の WAV に作る。
///
/// 1 拍ずつ別々に鳴らすと、鳴らし始めの遅れが拍ごとに揺れてテンポの拠り所にならないので、
/// 1 周ぶんを 1 本にして 1 回だけ鳴らす（拍の間隔はサンプル単位で正確）。
///
/// 並び: カウントイン [countInBeats] 拍（高い音）→ 周の頭（A）から [repMs] の間、拍ごとに低い音。
/// A の位置は頭から [leadMs]
class ClickTrack {
  ClickTrack._({
    required this.wav,
    required this.leadMs,
    required this.clickTimesMs,
  });

  /// 22.05kHz / 16bit / モノラル（クリック音には十分で、長い周でもファイルが小さい）
  static const sampleRate = 22050;

  /// 周の間のクリックを作る長さの上限（ミリ秒）。これより長い周は途中でクリックが終わる
  static const maxRepMs = 120000;

  /// テンポが分からないときの、合図音から周の頭までの長さ（ミリ秒）
  static const cueLeadMs = 600.0;

  static const _clickMs = 40;
  static const _countInHz = 1568.0;
  static const _beatHz = 1047.0;
  static const _endHz = 523.0;
  static const _headerBytes = 44;

  final Uint8List wav;

  /// 頭から周の頭（A）までの長さ（カウントインの長さ）
  final double leadMs;

  /// 音を置いた位置（頭からのミリ秒）。テスト・確認用
  final List<double> clickTimesMs;

  /// [beatMs] は実際に鳴らす 1 拍の長さ（再生速度を掛けたあと）。null ならテンポが分からない曲で、
  /// 周の頭の少し前に合図音を 1 回、周の終わりに低い音を 1 回だけ置く。
  /// [clicks] が false ならカウントインだけ。置く音が 1 つも無ければ null
  static ClickTrack? build({
    required double? beatMs,
    required int countInBeats,
    required double repMs,
    required bool clicks,
  }) {
    final marks = <({double ms, double hz})>[];
    final double lead;
    final rep = min(repMs, maxRepMs.toDouble());
    if (beatMs == null || beatMs <= 0) {
      lead = cueLeadMs;
      marks.add((ms: 0, hz: _countInHz));
      if (repMs <= maxRepMs) marks.add((ms: lead + repMs, hz: _endHz));
    } else {
      lead = countInBeats * beatMs;
      for (var i = 0; i < countInBeats; i++) {
        marks.add((ms: i * beatMs, hz: _countInHz));
      }
      if (clicks) {
        for (var t = 0.0; t < rep - _clickMs; t += beatMs) {
          marks.add((ms: lead + t, hz: _beatHz));
        }
      }
    }
    if (marks.isEmpty) return null;

    final totalMs = marks.last.ms + _clickMs;
    final samples = (totalMs * sampleRate / 1000).ceil();
    final data = ByteData(_headerBytes + samples * 2);
    _writeHeader(data, samples);
    final clickSamples = _clickMs * sampleRate ~/ 1000;
    for (final mark in marks) {
      final start = (mark.ms * sampleRate / 1000).round();
      for (var i = 0; i < clickSamples && start + i < samples; i++) {
        // 立ち上がりの速い、すぐ消える音（拍の頭がはっきり分かる）
        final envelope = exp(-5.0 * i / clickSamples);
        final value = sin(2 * pi * mark.hz * i / sampleRate) * envelope * 0.8;
        data.setInt16(
            _headerBytes + (start + i) * 2, (value * 32767).round(), Endian.little);
      }
    }
    return ClickTrack._(
      wav: data.buffer.asUint8List(),
      leadMs: lead,
      clickTimesMs: [for (final m in marks) m.ms],
    );
  }

  static void _writeHeader(ByteData d, int samples) {
    void tag(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        d.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    final dataBytes = samples * 2;
    tag(0, 'RIFF');
    d.setUint32(4, 36 + dataBytes, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    d.setUint32(16, 16, Endian.little);
    d.setUint16(20, 1, Endian.little); // PCM
    d.setUint16(22, 1, Endian.little); // モノラル
    d.setUint32(24, sampleRate, Endian.little);
    d.setUint32(28, sampleRate * 2, Endian.little);
    d.setUint16(32, 2, Endian.little);
    d.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    d.setUint32(40, dataBytes, Endian.little);
  }
}
