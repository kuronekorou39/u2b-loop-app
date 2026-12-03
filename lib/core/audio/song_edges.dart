import 'dart:math';
import 'dart:typed_data';

import 'bpm_key_detector.dart';
import 'cq_chroma.dart';
import 'music_span_detector.dart';

/// 拍のある範囲の外にある「拍の揺れる歌」を曲に戻す（純 Dart・副作用なし）。
///
/// [MusicSpanDetector.detect] は拍のはっきりさで曲の範囲を決めるので、テンポを揺らして歌う
/// 歌い出しや、伸ばして歌い上げる終わりを「曲でない部分」として落とす（2026-11 の 43 曲で、
/// 頭 40〜100 秒・終わり 30〜60 秒を落としている曲が複数あった）。セリフと違って、そこには
/// 和音が途切れず続いている。拍のある範囲から外へ、和音のある窓が続く限り広げる
class SongEdges {
  SongEdges._();

  /// 和音を見る窓とずらす幅（秒）。[MusicSpanDetector.tonalSpan] と同じ
  static const windowSec = 16.0;
  static const hopSec = 8.0;

  /// 窓ごとの和音のはっきりさ（クロマと 24 キーの相関の最大。無音は 0）。
  /// [frames] は動画全体の [CqChroma.frames]
  static List<double> tonalScores(List<Float64List> frames, int sampleRate) {
    final fps = sampleRate / CqChroma.hop;
    final win = (windowSec * fps).round(), hop = (hopSec * fps).round();
    return [
      for (var a = 0; a + win <= frames.length; a += hop)
        BpmKeyDetector.keyScores(CqChroma.sum(frames, a, a + win))?.reduce(max) ?? 0,
    ];
  }

  /// 頭へ広げるとき、1 窓だけならこの幅まで基準に届かなくても越える（2026-12 の聞き比べで、
  /// 0.49 の窓 1 つで歌い出し 40 秒を落とし「頭切りすぎ」と言われた。セリフは 0.3 前後）
  static const headSlack = 0.1;

  /// 拍のある範囲 [beatStartMs]〜[beatEndMs] を、和音のある窓が続く限り外へ広げた範囲。
  /// 和音がはっきり途切れたらそこで止める（セリフをはさんだ先は曲に戻さない）。
  /// 頭は、わずかに届かない窓 1 つなら越える（終わりは越えない。エンドクレジットを拾うため）
  static ({int startMs, int endMs}) extend(
    List<double> tonal, {
    required int beatStartMs,
    required int beatEndMs,
    required int lengthMs,
    double threshold = MusicSpanDetector.tonalThreshold,
  }) {
    final hopMs = (hopSec * 1000).round(), winMs = (windowSec * 1000).round();
    var startMs = beatStartMs, endMs = beatEndMs;
    // 頭: 拍の始まりを含む窓の 1 つ手前から、前へ
    var i = min(tonal.length, beatStartMs ~/ hopMs) - 1;
    while (i >= 0) {
      if (tonal[i] < threshold) {
        // 届かない窓が 1 つだけで、その手前がまた和音なら越える
        final bridge = tonal[i] >= threshold - headSlack && i > 0 && tonal[i - 1] >= threshold;
        if (!bridge) break;
      }
      startMs = i * hopMs;
      i--;
    }
    // 終わり: 拍の終わりより後ろで終わる最初の窓から、後ろへ
    var j = max(0, ((beatEndMs - winMs) / hopMs).ceil() + 1);
    while (j < tonal.length && tonal[j] >= threshold) {
      endMs = min(lengthMs, j * hopMs + winMs);
      j++;
    }
    // 最後の窓まで届いたら、端数の残りも曲
    if (j >= tonal.length && endMs > beatEndMs) endMs = lengthMs;
    return (startMs: min(startMs, beatStartMs), endMs: max(endMs, beatEndMs));
  }
}
