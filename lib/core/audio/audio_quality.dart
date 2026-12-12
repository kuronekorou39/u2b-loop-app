import '../l10n.dart';

/// いま鳴っている音声の素性（再生画面に出す）。
///
/// YouTube の高音質（HqAudio）は落とせなければ黙って一体型に戻るので、
/// どちらで鳴っているかを画面で分かるようにしておく
enum AudioQualityKind { hq, standard, missing, offline, local }

class AudioQuality {
  const AudioQuality(this.kind, [this.streamLabel = '']);

  final AudioQualityKind kind;

  /// 画面に出す短い文字列（「高音質 AAC 128kbps」「標準 96kbps」など）
  String get label => switch (kind) {
        AudioQualityKind.hq => L10n.current.qualityHq(streamLabel),
        AudioQualityKind.standard => L10n.current.qualityStandard,
        AudioQualityKind.missing => L10n.current.qualityMissing,
        AudioQualityKind.offline => L10n.current.qualityOffline,
        AudioQualityKind.local => L10n.current.qualityLocal,
      };

  /// 高音質のときのストリームの素性（「AAC 128kbps」）
  final String streamLabel;

  /// YouTube の一体型ストリーム（360p、AAC 約 96kbps）
  static const standard = AudioQuality(AudioQualityKind.standard);

  /// 一体型が無く、音声専用も付けられなかった（映像だけで音が出ない）
  static const missing =
      AudioQuality(AudioQualityKind.missing);

  /// オフライン保存したファイル（保存時の画質で音声も決まる）
  static const offline = AudioQuality(AudioQualityKind.offline);

  /// 端末のローカル動画
  static const local = AudioQuality(AudioQualityKind.local);

  /// 高音質（音声専用ストリームを付けられた）
  factory AudioQuality.hq(String streamLabel) =>
      AudioQuality(AudioQualityKind.hq, streamLabel);

  bool get isHq => kind == AudioQualityKind.hq;

  @override
  bool operator ==(Object other) =>
      other is AudioQuality && other.kind == kind && other.streamLabel == streamLabel;

  @override
  int get hashCode => Object.hash(kind, streamLabel);

  @override
  String toString() => label;
}
