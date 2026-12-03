import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/models/loop_item.dart';
import 'package:u2b_loop_app/providers/data_provider.dart';
import 'package:u2b_loop_app/services/audio_analysis_service.dart';

LoopItem _item({
  int? durationMs,
  int? analyzedAt,
  int? leadingSilenceMs,
  int? analysisVersion,
}) =>
    LoopItem(
      id: 'x',
      title: 't',
      uri: 'u',
      sourceType: SourceTypes.local,
      durationMs: durationMs,
      analyzedAt: analyzedAt,
      leadingSilenceMs: leadingSilenceMs,
      analysisVersion: analysisVersion,
    );

void main() {
  final now = DateTime.now().millisecondsSinceEpoch;

  test('8 分より長い曲は解析しない（長さ不明なら対象）', () {
    expect(AudioAnalysisService.isTooLong(_item(durationMs: 8 * 60 * 1000 + 1)), isTrue);
    expect(AudioAnalysisService.isTooLong(_item(durationMs: 8 * 60 * 1000)), isFalse);
    expect(AudioAnalysisService.isTooLong(_item()), isFalse);

    expect(AudioAnalysisService.needsAnalysis(_item(durationMs: 60 * 60 * 1000)), isFalse);
    expect(AudioAnalysisService.needsAnalysis(_item(durationMs: 4 * 60 * 1000)), isTrue);
    expect(AudioAnalysisService.needsAnalysis(_item()), isTrue);
  });

  test('形式の版が古い解析結果は解析し直す（時刻は見ない）', () {
    expect(
        AudioAnalysisService.needsAnalysis(_item(
            analyzedAt: now,
            leadingSilenceMs: 0,
            analysisVersion: LoopItem.currentAnalysisVersion)),
        isFalse);
    expect(
        AudioAnalysisService.needsAnalysis(
            _item(analyzedAt: now, leadingSilenceMs: 0)),
        isTrue,
        reason: '版を持たない（拍の格子の無い）解析結果は、解析した直後でも対象');
    expect(
        AudioAnalysisService.needsAnalysis(_item(
            analyzedAt: now,
            leadingSilenceMs: 0,
            analysisVersion: LoopItem.minAnalysisVersion - 1)),
        isTrue);
    expect(
        AudioAnalysisService.needsAnalysis(_item(
            analyzedAt: now, analysisVersion: LoopItem.currentAnalysisVersion)),
        isTrue,
        reason: '無音情報が無い旧い解析結果');
  });

  test('長すぎる曲は PCM の受け口を返さない（プレイヤーの長さでも判定）', () {
    expect(AudioAnalysisService.sinkFor(_FakeItems(), _item(), duration: const Duration(minutes: 11)), isNull);
    expect(AudioAnalysisService.sinkFor(_FakeItems(), _item(durationMs: 11 * 60 * 1000)), isNull);
    expect(AudioAnalysisService.sinkFor(_FakeItems(), _item(), duration: const Duration(minutes: 3)), isNotNull);
  });

  test('テンポの区切りがあるのに区切りごとの格子が無ければ解析し直す', () {
    final item = _item(
        analyzedAt: now,
        leadingSilenceMs: 0,
        analysisVersion: LoopItem.currentAnalysisVersion)
      ..tempoSectionData = [0, 100, 60000, 150];
    expect(AudioAnalysisService.needsAnalysis(item), isTrue);
    item.sectionGridData = [100, 0, 0.5, -1, -1, 150, 0, 0.5, -1, -1];
    expect(AudioAnalysisService.needsAnalysis(item), isFalse);
  });

  test('曲の範囲を和音で広げる版（11）より前の解析は、どの曲も解析し直す', () {
    _LoopItemWith item({bool? notMusic, required int version}) => _LoopItemWith(_item(
        analyzedAt: now, leadingSilenceMs: 0, analysisVersion: version)
      ..notMusic = notMusic);
    expect(AudioAnalysisService.needsAnalysis(item(version: 10).i), isTrue);
    expect(AudioAnalysisService.needsAnalysis(item(version: 10, notMusic: true).i), isTrue);
    expect(AudioAnalysisService.needsAnalysis(item(version: 11).i), isFalse);
    expect(AudioAnalysisService.needsAnalysis(item(version: 11, notMusic: true).i), isFalse);
  });
}

class _LoopItemWith {
  _LoopItemWith(this.i);
  final LoopItem i;
}

/// sinkFor は受け口を返すだけで items には触れない
class _FakeItems implements LoopItemsNotifier {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
