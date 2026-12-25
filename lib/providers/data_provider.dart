import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../core/l10n.dart';
import '../core/audio/energy_profile.dart';
import '../core/audio/beat_grid.dart';
import '../core/audio/mix_point_detector.dart';
import '../core/audio/key_sections.dart';
import '../core/audio/music_span_detector.dart';
import '../core/audio/shared_edges.dart';
import '../core/audio/tempo_sections.dart';
import '../core/audio/silence_detector.dart';
import '../core/audio/verse_ending.dart';
import '../core/constants.dart';
import '../models/loop_item.dart';
import '../models/loop_region.dart';
import '../models/playlist.dart' as app;
import '../models/tag.dart';
import '../services/cache_service.dart';
import '../services/playback/media_cache.dart';
import '../services/local_media_import.dart';
import '../services/share_service.dart';
import '../services/thumbnail_service.dart';
import '../services/waveform_cache.dart';
import '../services/youtube_http.dart';
import '../core/storage/app_boxes.dart';
import '../core/utils/id_generator.dart';
import '../core/utils/request_pacing.dart';

// --- LoopItem ---

final loopItemsProvider =
    StateNotifierProvider<LoopItemsNotifier, List<LoopItem>>((ref) {
  return LoopItemsNotifier(AppBoxes.loopItems, ref);
});

class LoopItemsNotifier extends StateNotifier<List<LoopItem>> {
  final Box<LoopItem> _box;
  final Ref _ref;

  /// YouTube へ続けて取りに行くときの間隔。復元で一覧を作り直しても数えが戻らないよう共有する
  static final requestPacing = RequestPacing();

  Duration _nextDelay() => requestPacing.next();


  LoopItemsNotifier(this._box, this._ref)
      : super(_box.values.toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));

  void _refresh() {
    state = _box.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> add(LoopItem item) async {
    await _box.put(item.id, item);
    _refresh();
  }

  Future<void> update(LoopItem item) async {
    item.updatedAt = DateTime.now();
    await _box.put(item.id, item);
    _refresh();
  }

  /// テンポ/キーの保存。バックグラウンド解析の完了で一覧の並びが変わらないよう
  /// updatedAt は触らない。[markAnalyzed] が false なら手動補正扱い（analyzedAt 据え置き）。
  /// [silence] を渡したときだけ曲頭・曲末の無音も更新する（手動補正では触らない）。
  /// [span] は曲の範囲、[sections] はテンポの区切り（どちらも解析のときだけ）。
  /// 手動補正では、テンポの区切りをメインの BPM と同じ比で直す。
  /// 拍の格子は解析のときに [beatGrid] で置き換える。手動補正では、BPM が倍/半分なら
  /// 格子をその倍率で引き直す（拍の頭と小節頭は動かない。拍の線・小節単位の効果音・
  /// 交差の長さが直る）、それ以外へ変えたら格子を捨てる。
  ///
  /// 版 4 以上で解析済みの曲は、曲の範囲で新たに飛ばす部分が無く、テンポも一定なら
  /// BPM・格子を据え置く（手で直した BPM やジョグ・フェーダーで保存した拍を消さない）。
  /// キーと転調の区切り（[keySections]）は解析し直したら必ず置き換える。
  /// [baseGrid] は今回の解析の補正前の格子。保存済みの格子がこれと同じなら自動の値なので
  /// 置き換える。共通の端を今回から除いた曲は、除く前の音の格子（[rawGrid]）とも比べる。
  /// [usedEdge] はこの解析で除いた共通の端
  Future<void> saveAnalysis(
    String id, {
    required double? bpm,
    required String? musicalKey,
    bool markAnalyzed = true,
    SilenceInfo? silence,
    BeatGrid? beatGrid,
    BeatGrid? baseGrid,
    BeatGrid? rawGrid,
    SharedEdge? usedEdge,
    MusicSpanInfo? span,
    List<TempoSection> sections = const [],
    List<KeySection> keySections = const [],
    List<BeatGrid?> sectionGrids = const [],
  }) async {
    final item = _box.get(id);
    if (item == null) return;
    final oldIntro = item.introSkipMs, oldOutro = item.outroSkipMs ?? 0;
    if (silence != null) {
      item.leadingSilenceMs = silence.leadingMs;
      item.trailingSilenceMs = silence.trailingMs;
    }
    var keepTempo = false;
    if (span != null) {
      final oldBeatHead = item.musicHeadMs, oldBeatTail = item.musicTailMs;
      item.musicHeadMs = span.headMs;
      item.musicTailMs = span.tailMs;
      item.songHeadMs = span.songHeadMs;
      item.songTailMs = span.songTailMs;
      item.notMusic = span.notMusic ? true : null;
      item.noSteadyBeat = span.noSteadyBeat ? true : null;
      final version = item.analysisVersion ?? 0;
      // 飛ばす部分が 1 秒以上変わったら、波形から求めたミックス点と音量の流れを取り直す
      final moved = (item.introSkipMs - oldIntro).abs() >= 1000 ||
          ((item.outroSkipMs ?? 0) - oldOutro).abs() >= 1000;
      // 拍の範囲が動いたか（和音で曲の範囲を広げただけなら、手で直したテンポは残す）
      final beatMoved = ((span.headMs - (oldBeatHead ?? 0)).abs() >= 1000) ||
          ((span.tailMs ?? 0) - (oldBeatTail ?? 0)).abs() >= 1000;
      // 版 10 より前の短い曲は波形に穴があり、音量の流れを低く読んでいたので取り直す
      final d = item.durationMs;
      final holey = version < 10 && d != null && d < LoopItem.holeyWaveformMs;
      if (moved || holey) {
        item.mixInMs = null;
        item.mixOutMs = null;
        item.headDb = null;
        item.tailDb = null;
        item.endFadeDb = null;
        item.dropDb = null;
      }
      // 手で直した格子は残す。保存されている格子が前の解析の結果と同じなら、
      // 自動で求めたものなので新しい解析（テンポの取り違えの直し）に置き換える
      final stored = item.beatGrid;
      final edited = stored != null &&
          (baseGrid == null || !stored.matchesDetected(baseGrid)) &&
          (rawGrid == null || !stored.matchesDetected(rawGrid));
      keepTempo = version >= 4 &&
          version < LoopItem.currentAnalysisVersion &&
          edited &&
          !span.notMusic &&
          !span.noSteadyBeat &&
          !beatMoved &&
          sections.length < 2;
      item.tempoSectionData =
          keepTempo || sections.length < 2 ? null : TempoSection.flatten(sections);
      item.sectionGridData = item.tempoSectionData == null
          ? null
          : LoopItem.flattenGrids(sectionGrids.length == sections.length
              ? sectionGrids
              : List.filled(sections.length, null));
    } else if (!markAnalyzed) {
      // 手動補正: 区切りもメインの BPM と同じ比で（×2 なら全部 ×2）
      final old = item.bpm;
      final secs = item.tempoSections;
      item.tempoSectionData = bpm == null || old == null || old <= 0 || secs.length < 2
          ? null
          : TempoSection.flatten([
              for (final s in secs)
                TempoSection(s.startMs, (s.bpm * bpm / old * 10).round() / 10),
            ]);
      // 区切りごとの格子: 倍/半分なら同じ倍率で引き直し、それ以外は捨てる（線がずれるより出さない）
      final octaves = bpm == null || old == null || old <= 0 ? null : _octavesOf(bpm / old);
      // 格子が無くても「区切りの数だけ無し」として残す。null は「区切りごとの格子をまだ
      // 解析していない」の意味になり、開くたびに解析し直して手で直したテンポを上書きしていた
      final grids = item.sectionGrids;
      final n = item.tempoSections.length;
      item.sectionGridData = item.tempoSectionData == null
          ? null
          : LoopItem.flattenGrids(octaves == null || grids.length != n
              ? List.filled(n, null)
              : [
                  for (final g in grids)
                    g?.withBpm(g.bpm * pow(2, octaves), anchorMs: g.barAnchorMs(null)),
                ]);
    }
    if (!keepTempo) item.bpm = bpm;
    if (span != null) {
      // キーは解析し直したら必ず置き換える（v1.122 までの検出は A・A#・B を含むキーに偏っていた）
      item.musicalKey = musicalKey;
      item.keySectionData =
          keySections.length < 2 ? null : LoopItem.flattenKeySections(keySections);
    } else {
      // 手動でキーを変えたら転調の区切りは捨てる（どのキーが正しいか分からなくなる）
      if (musicalKey != item.musicalKey) item.keySectionData = null;
      item.musicalKey = musicalKey;
    }
    if (markAnalyzed) {
      item.analyzedAt = DateTime.now().millisecondsSinceEpoch;
      // 解析の間に端が変わった（同時に解析した曲で見つかった）なら、次の再生でやり直す
      item.analysisVersion = usedEdge == null || usedEdge == item.sharedEdge
          ? LoopItem.currentAnalysisVersion
          : LoopItem.reanalyzeVersion;
      if (!keepTempo) {
        item.beatBpm = beatGrid?.bpm;
        item.beatOffsetMs = beatGrid?.offsetMs;
        item.beatConfidence = beatGrid?.confidence;
        item.downbeatMs = beatGrid?.downbeatMs;
        item.downbeatConfidence = beatGrid?.downbeatConfidence;
      }
    } else {
      final grid = item.beatGrid;
      final octaves = bpm == null || grid == null ? null : _octavesOf(bpm / grid.bpm);
      if (octaves == null) {
        item.beatBpm = null;
        item.beatOffsetMs = null;
        item.downbeatMs = null;
        item.downbeatConfidence = null;
      } else if (octaves != 0) {
        final scaled = grid!.withBpm(grid.bpm * pow(2, octaves),
            anchorMs: grid.barAnchorMs(item.mixInMs?.toDouble()));
        item.beatBpm = scaled.bpm;
        item.beatOffsetMs = scaled.offsetMs;
        item.downbeatMs = scaled.downbeatMs;
      }
    }
    await _box.put(id, item);
    _refresh();
  }

  /// 再生できない理由を残す（null で消す）。再生中などに裏で決まるので updatedAt は触らない。
  /// 変わらなければ書かない
  Future<void> setUnplayable(String id, String? reason) async {
    final item = _box.get(id);
    if (item == null || item.unplayableReason == reason) return;
    item.unplayableReason = reason;
    await _box.put(id, item);
    _refresh();
  }

  /// テンポ/キーの手直し（詳細のテンポ/キーのシート）。区切りの無い曲は [saveAnalysis] の手動補正と同じ。
  /// [tempo] / [keys] は区切りごとの値（位置は変えず値だけ直したもの、2 つ以上）。
  /// テンポは一番長い区切りの値が曲の BPM になる。拍の格子は区切りごとに、倍/半分なら
  /// その倍率で引き直し、変えていなければそのまま、それ以外の値にしたら捨てる（線がずれるより出さない）。
  /// キーは一番長い区切りのキーが曲のキーになる
  Future<void> editTempoKey(
    String id, {
    required double? bpm,
    required String? key,
    List<TempoSection>? tempo,
    List<KeySection>? keys,
  }) async {
    var item = _box.get(id);
    if (item == null) return;
    final hasTempo = tempo != null && tempo.length >= 2;
    final hasKeys = keys != null && keys.length >= 2;
    if (!hasTempo && !hasKeys) {
      return saveAnalysis(id, bpm: bpm, musicalKey: key, markAnalyzed: false);
    }

    BeatGrid? regrid(BeatGrid? g, double oldBpm, double newBpm, {double? anchor}) {
      if (g == null || oldBpm <= 0) return null;
      if ((newBpm - oldBpm).abs() < 0.05) return g;
      final octaves = _octavesOf(newBpm / oldBpm);
      if (octaves == null) return null;
      return g.withBpm(g.bpm * pow(2, octaves), anchorMs: g.barAnchorMs(anchor));
    }

    if (hasTempo) {
      final old = item.tempoSections;
      final grids = item.sectionGrids;
      final mainIdx = item.mainTempoSectionIndex ?? 0;
      item.tempoSectionData = TempoSection.flatten(tempo);
      if (grids.length == tempo.length && old.length == tempo.length) {
        item.sectionGridData = LoopItem.flattenGrids([
          for (var i = 0; i < tempo.length; i++)
            regrid(grids[i], old[i].bpm, tempo[i].bpm),
        ]);
      } else {
        // null にすると「未解析」とみなされて解析し直し、直した値が上書きされる
        item.sectionGridData = LoopItem.flattenGrids(List.filled(tempo.length, null));
      }
      final oldMain = item.bpm;
      final newMain = tempo[mainIdx.clamp(0, tempo.length - 1)].bpm;
      final g = regrid(item.beatGrid, oldMain ?? 0, newMain,
          anchor: item.mixInMs?.toDouble());
      item.bpm = newMain;
      item.beatBpm = g?.bpm;
      item.beatOffsetMs = g?.offsetMs;
      item.downbeatMs = g?.downbeatMs;
      if (g == null) item.downbeatConfidence = null;
    } else {
      // テンポは区切りが無い: 1 つの BPM として手動補正（格子の扱いも同じ。キーはこの後で）
      await saveAnalysis(id, bpm: bpm, musicalKey: item.musicalKey, markAnalyzed: false);
      item = _box.get(id) ?? item;
    }

    if (hasKeys) {
      item.keySectionData = LoopItem.flattenKeySections(keys);
      // 一番長い区切りのキーを曲のキーに
      final end = item.durationMs == null ? null : item.durationMs! - (item.musicTailMs ?? 0);
      var best = 0, bestLen = -1;
      for (var i = 0; i < keys.length; i++) {
        final next = i + 1 < keys.length ? keys[i + 1].startMs : (end ?? keys[i].startMs);
        if (next - keys[i].startMs > bestLen) {
          bestLen = next - keys[i].startMs;
          best = i;
        }
      }
      item.musicalKey = keys[best].key;
    } else {
      if (key != item.musicalKey) item.keySectionData = null;
      item.musicalKey = key;
    }
    await _box.put(id, item);
    _refresh();
  }

  /// 倍率が 2 の冪（…1/2, 1, 2, 4…）に 2% 以内で近ければその冪（…−1, 0, 1, 2…）、
  /// 近くなければ null
  static int? _octavesOf(double ratio) {
    if (ratio <= 0) return null;
    final octaves = log(ratio) / ln2;
    final k = octaves.round();
    return (octaves - k).abs() < 0.03 ? k : null;
  }

  /// ミックス点（波形から求めたドロップ / アウトロ）の保存。
  /// 再生中にバックグラウンドで決まるので updatedAt は触らない。変化が無ければ書かない
  Future<void> saveMixPoints(String id, MixPoints points,
      {EnergyProfile? energy, List<double>? energyCurve, bool? fromBass}) async {
    final item = _box.get(id);
    if (item == null) return;
    final samePoints = item.mixInMs == points.mixInMs && item.mixOutMs == points.mixOutMs;
    final hasCurve = energyCurve != null && energyCurve.isNotEmpty;
    final sameSource = fromBass == null || item.mixPointsFromBass == fromBass;
    if (samePoints && sameSource && (energy == null || energy.isEmpty) && !hasCurve) {
      return;
    }
    item.mixInMs = points.mixInMs;
    item.mixOutMs = points.mixOutMs;
    if (fromBass != null) item.mixPointsFromBass = fromBass;
    if (energy != null && !energy.isEmpty) {
      item.headDb = energy.headDb;
      item.tailDb = energy.tailDb;
      item.endFadeDb = energy.endFadeDb;
      item.dropDb = energy.dropDb;
    }
    if (hasCurve) item.energyDb = energyCurve;
    await _box.put(id, item);
    _refresh();
  }

  /// ほかの曲と共通の端（[SharedEdges]）の保存。飛ばす範囲が変わるので、波形から求めた
  /// ミックス点と音量の流れは取り直し、解析も次の再生で端を除いてやり直す。
  /// 裏で決まるので updatedAt は触らない
  Future<void> saveSharedEdges(Map<String, SharedEdge> edges) async {
    var changed = false;
    for (final e in edges.entries) {
      final item = _box.get(e.key);
      if (item == null || item.sharedEdge == e.value) continue;
      item.sharedHeadMs = e.value.headMs == 0 ? null : e.value.headMs;
      item.sharedTailMs = e.value.tailMs == 0 ? null : e.value.tailMs;
      item.mixInMs = null;
      item.mixOutMs = null;
      item.headDb = null;
      item.tailDb = null;
      item.endFadeDb = null;
      item.dropDb = null;
      final version = item.analysisVersion;
      if (version != null && version > LoopItem.reanalyzeVersion) {
        item.analysisVersion = LoopItem.reanalyzeVersion;
      }
      await _box.put(e.key, item);
      changed = true;
    }
    if (changed) _refresh();
  }

  /// 保存されている最新のアイテム（画面が持つ古いコピーではなく）
  LoopItem? byId(String id) => _box.get(id);

  /// 曲全体の大きさ（音量正規化用）。並びが変わらないよう updatedAt は触らない
  Future<void> saveLoudness(String id, double loudnessDb) async {
    final item = _box.get(id);
    if (item == null) return;
    if (item.loudnessDb != null && (item.loudnessDb! - loudnessDb).abs() < 0.1) return;
    item.loudnessDb = loudnessDb;
    await _box.put(id, item);
    _refresh();
  }

  /// 縦長の動画の見せ方（[LoopItem.videoFillY]）。一覧には出ないので読み直さない
  Future<void> saveVideoFill(String id, double? fillY) async {
    final item = _box.get(id);
    if (item == null || item.videoFillY == fillY) return;
    item.videoFillY = fillY;
    await _box.put(id, item);
  }

  /// 「1番だけ」の範囲（null で自動に戻す）。並びが変わらないよう updatedAt は触らない
  Future<void> saveFirstVerse(String id, {int? aMs, int? bMs}) async {
    final item = _box.get(id);
    if (item == null) return;
    item.firstVerseAMs = aMs;
    item.firstVerseBMs = bMs;
    await _box.put(id, item);
    _refresh();
  }

  /// 1 番の終わりのつなぎ方。並びが変わらないよう updatedAt は触らない
  Future<void> saveVerseEnding(String id, VerseEnding ending) async {
    final item = _box.get(id);
    if (item == null) return;
    final name = ending == VerseEnding.overlap ? null : ending.name;
    if (item.firstVerseEnding == name) return;
    item.firstVerseEnding = name;
    await _box.put(id, item);
    _refresh();
  }

  Future<void> delete(String id) async {
    // 削除前にオフラインキャッシュのファイルパスを退避して掃除
    final item = _box.get(id);
    await _box.delete(id);
    await ThumbnailService().delete(id);
    await WaveformCache.delete(id);
    if (item != null) {
      await CacheService()
          .deletePaths(item.cachedVideoPath, item.cachedSubtitlePath);
      // 複製した曲が同じファイルを使っていれば残す
      if (item.isLocal && !_box.values.any((o) => o.uri == item.uri)) {
        await LocalMediaImport.deleteOwned(item.uri);
      }
    }
    // プレイリストから孤立参照を除去
    final plBox = AppBoxes.playlists;
    var playlistsChanged = false;
    for (final pl in plBox.values) {
      if (pl.itemIds.remove(id)) {
        pl.regionSelections.remove(id);
        pl.disabledItemIds.remove(id);
        if (pl.thumbnailItemId == id) pl.thumbnailItemId = null;
        await plBox.put(pl.id, pl);
        playlistsChanged = true;
      }
    }
    // box直書きなので、開いているプレイリスト画面に再読込を通知する
    if (playlistsChanged) _ref.read(playlistsProvider.notifier).reload();
    _refresh();
  }

  /// 再生回数を1つ進める。
  ///
  /// 「再生しただけで一覧の並びが変わる」のを避けるため updatedAt は更新せず、
  /// box直書き＋_refresh で表示だけ最新にする。
  /// （直書きのまま通知しないと、一覧の再生回数が古いままになる）
  Future<void> incrementPlayCount(String itemId, int accumulatedPlayMs) async {
    final item = _box.get(itemId);
    if (item == null) return;
    item.playCount++;
    item.accumulatedPlayMs = accumulatedPlayMs;
    await _box.put(item.id, item);
    _refresh();
  }

  /// 聴いた日を残す（曲を開いてしばらく鳴らしたら、1 回だけ呼ばれる）。
  /// 一覧の並びを変えないよう updatedAt は触らない
  Future<void> markPlayed(String itemId) async {
    final item = _box.get(itemId);
    if (item == null) return;
    item.lastPlayedAt = DateTime.now().millisecondsSinceEpoch;
    await _box.put(item.id, item);
    _refresh();
  }

  // --- チャンネル ---

  /// まとまりの名前を変えたチャンネル（YouTube の名前 → 付けた名前）。
  /// 2 曲以上が同じ名前になっているものだけ。1 曲だけ直したのは、その曲の都合
  /// （転載など）かもしれないので、同じチャンネルのほかの曲には広げない
  Map<String, String> _renamedChannels() {
    final custom = <String, Set<String?>>{};
    final counts = <String, int>{};
    for (final i in _box.values) {
      final channel = i.channelName;
      if (channel == null || channel.isEmpty) continue;
      (custom[channel] ??= {}).add(i.customChannel);
      counts[channel] = (counts[channel] ?? 0) + 1;
    }
    return {
      for (final MapEntry(:key, :value) in custom.entries)
        if (counts[key]! >= 2 && value.length == 1) key: ?value.single,
    };
  }

  /// 裏で取ったチャンネル名をまとめて保存する（曲の ID → 名前。空 = 取れない動画）。
  /// まとまりの名前を変えたチャンネルに曲が増えたら、その名前を引き継ぐ
  Future<void> saveChannelNames(Map<String, String> names) async {
    final renamed = _renamedChannels();
    final changed = <String, LoopItem>{};
    for (final MapEntry(key: id, value: name) in names.entries) {
      final item = _box.get(id);
      if (item == null) continue;
      item.channelName = name;
      item.customChannel ??= renamed[name];
      changed[id] = item;
    }
    if (changed.isEmpty) return;
    await _box.putAll(changed);
    _refresh();
  }

  /// チャンネル名を手で付ける。空か、もとの名前と同じなら YouTube の名前に戻す
  Future<void> setChannel(Iterable<String> ids, String? name) async {
    final custom = name?.trim() ?? '';
    final changed = <String, LoopItem>{};
    for (final id in ids) {
      final item = _box.get(id);
      if (item == null) continue;
      item.customChannel = null;
      if (custom.isNotEmpty && custom != item.channel) item.customChannel = custom;
      changed[id] = item;
    }
    await _box.putAll(changed);
    _refresh();
  }

  /// 「タグなしでよい」と決める（未整理に出さない）
  Future<void> markUntaggedOk(String id) async {
    final item = _box.get(id);
    if (item == null) return;
    item.untaggedOk = true;
    await _box.put(id, item);
    _refresh();
  }

  /// 曲の長さを保存する（再生開始時・解析前の問い合わせで分かったとき）。
  /// 一覧の並びを変えないよう updatedAt は触らない。変わらなければ書かない
  Future<void> saveDuration(String itemId, int durationMs) async {
    final item = _box.get(itemId);
    if (item == null || durationMs <= 0 || item.durationMs == durationMs) return;
    item.durationMs = durationMs;
    await _box.put(item.id, item);
    _refresh();
  }

  /// 未カウント分の累積再生時間だけを保存する（アプリ終了対策の定期保存）。
  /// 画面に出ない値なので通知はしない（5秒ごとに一覧を再構築しないため）。
  Future<void> saveAccumulatedPlayMs(String itemId, int accumulatedPlayMs) async {
    final item = _box.get(itemId);
    if (item == null || item.accumulatedPlayMs == accumulatedPlayMs) return;
    item.accumulatedPlayMs = accumulatedPlayMs;
    await _box.put(item.id, item);
  }

  /// オフラインキャッシュ情報をアイテムに保存する。
  /// 並び順を変えないよう updatedAt は更新せず box 直書き＋_refresh。
  Future<void> saveCacheInfo(
    String id, {
    required String videoPath,
    String? subtitlePath,
    String? resolution,
    int? sizeBytes,
  }) async {
    final item = _box.get(id);
    if (item == null) return;
    item.cachedVideoPath = videoPath;
    item.cachedSubtitlePath = subtitlePath;
    item.cachedResolution = resolution;
    item.cachedSizeBytes = sizeBytes;
    item.cachedAt = DateTime.now().millisecondsSinceEpoch;
    await _box.put(id, item);
    _refresh();
  }

  /// オフラインキャッシュ（動画・字幕ファイル＋メタ情報）を削除する。
  Future<void> clearCache(String id) async {
    final item = _box.get(id);
    if (item == null) return;
    await CacheService()
        .deletePaths(item.cachedVideoPath, item.cachedSubtitlePath);
    item.cachedVideoPath = null;
    item.cachedSubtitlePath = null;
    item.cachedResolution = null;
    item.cachedSizeBytes = null;
    item.cachedAt = null;
    await _box.put(id, item);
    _refresh();
  }

  /// YouTube動画を即座にリストに追加し、バックグラウンドで情報を取得
  Future<void> addYouTubeAndFetch(String videoId, String originalUrl,
      {String? tagId}) async {
    final id = IdGenerator.next();
    final item = LoopItem(
      id: id,
      title: videoId,
      uri: '',
      sourceType: SourceTypes.youtube,
      videoId: videoId,
      youtubeUrl: originalUrl,
      fetchStatus: 'fetching',
      tagIds: tagId != null ? [tagId] : null,
    );
    await add(item);
    _fetchYouTubeInfo(item);
  }

  /// プレイリスト取り込み時: 既に取得済みの動画情報を使って追加（再取得不要）
  Future<void> addYouTubeWithInfo({
    required String videoId,
    required String title,
    required String originalUrl,
    String? thumbnailUrl,
    String? tagId,
  }) async {
    // 既に登録済みならスキップ
    if (_box.values.any((i) => i.videoId == videoId)) return;

    final id = IdGenerator.next();
    String? thumbPath;
    if (thumbnailUrl != null) {
      await Future.delayed(_nextDelay());
      thumbPath = await ThumbnailService().save(id, thumbnailUrl);
    }
    final item = LoopItem(
      id: id,
      title: title,
      uri: '',
      sourceType: SourceTypes.youtube,
      videoId: videoId,
      youtubeUrl: originalUrl,
      thumbnailUrl: thumbnailUrl,
      thumbnailPath: thumbPath,
      fetchStatus: null, // 取得完了状態
      tagIds: tagId != null ? [tagId] : null,
    );
    await add(item);
  }

  /// 裏の取得が終わる前に曲が消された・復元で置き換わったときは書き戻さない
  Future<void> _updateIfKept(LoopItem item) async {
    if (identical(_box.get(item.id), item)) await update(item);
  }

  /// [saveThumbnail] が false なら画像は取らない（まとめて追加した曲は取得係の列に任せる）
  Future<void> _fetchYouTubeInfo(
    LoopItem item, {
    int retry = 0,
    bool saveThumbnail = true,
  }) async {
    final yt = newYoutubeExplode();
    var shouldRetry = false;
    try {
      final video = await yt.videos.get(item.videoId!)
          .timeout(const Duration(seconds: 30));
      item.title = video.title;
      item.thumbnailUrl = video.thumbnails.highResUrl;

      if (saveThumbnail) {
        final thumbPath =
            await ThumbnailService().save(item.id, item.thumbnailUrl);
        if (thumbPath != null) item.thumbnailPath = thumbPath;
      }

      item.fetchStatus = null;
      await _updateIfKept(item);
    } on RequestLimitExceededException {
      // レート制限: 最大3回リトライ（待機時間を増やす）
      if (retry < 3) {
        final waitSec = (retry + 1) * 10; // 10s, 20s, 30s
        item.fetchStatus = 'fetching';
        await _updateIfKept(item);
        await Future.delayed(Duration(seconds: waitSec));
        shouldRetry = true;
      } else {
        item.fetchStatus = 'error:${L10n.current.fetchRateLimited}';
        await _updateIfKept(item);
      }
    } catch (e) {
      item.fetchStatus =
          'error:${e.toString().length > 80 ? e.toString().substring(0, 80) : e}';
      await _updateIfKept(item);
    } finally {
      yt.close();
    }
    if (shouldRetry) {
      await _fetchYouTubeInfo(item,
          retry: retry + 1, saveThumbnail: saveThumbnail);
    }
  }

  Future<void> retryFetch(LoopItem item) async {
    if (item.videoId == null) return;
    item.fetchStatus = 'fetching';
    await update(item);
    _fetchYouTubeInfo(item);
  }

  /// 複数アイテムのYouTube情報をバックグラウンドで順次取得（ディレイ付き）
  Future<void> fetchItemsInBackground(List<String> itemIds) async {
    try {
      for (final id in itemIds) {
        final item = _box.get(id);
        if (item == null || item.fetchStatus != 'fetching') continue;
        await _fetchYouTubeInfo(item, saveThumbnail: false);
        await Future.delayed(_nextDelay());
      }
    } catch (_) {}
  }

  /// プレイリスト一括追加（サムネイルDLなし・1回のみUI更新）
  Future<List<String>> addYouTubeBatch({
    required List<
            ({
              String videoId,
              String title,
              String url,
              String? thumbnailUrl,
              String? channel,
            })>
        videos,
    String? tagId,
  }) async {
    final addedIds = <String>[];
    // 追加した時刻を 1ms ずつずらし、取り込み元の並び（アルバムの曲順など）を残す
    final base = DateTime.now();
    final renamed = _renamedChannels();
    for (final v in videos) {
      if (_box.values.any((i) => i.videoId == v.videoId)) continue;
      final id = IdGenerator.next();
      final at = base.add(Duration(milliseconds: addedIds.length));
      final item = LoopItem(
        id: id,
        createdAt: at,
        updatedAt: at,
        title: v.title,
        uri: '',
        sourceType: SourceTypes.youtube,
        videoId: v.videoId,
        youtubeUrl: v.url,
        thumbnailUrl: v.thumbnailUrl,
        channelName: v.channel,
        customChannel: renamed[v.channel],
        fetchStatus: null,
        tagIds: tagId != null ? [tagId] : null,
      );
      await _box.put(id, item);
      addedIds.add(id);
    }
    if (addedIds.isNotEmpty) _refresh();
    return addedIds;
  }

  /// ローカルファイルを一括追加（即座にUI反映→サムネは順次バックグラウンド）
  int addLocalFilesSync(List<({String path, String name})> files) {
    final entries = <String, LoopItem>{};
    for (final f in files) {
      final id = IdGenerator.next();
      entries[id] = LoopItem(
        id: id,
        title: f.name,
        uri: f.path,
        sourceType: SourceTypes.local,
      );
    }
    if (entries.isEmpty) return 0;
    _box.putAll(entries);
    _refresh();
    // サムネイルをバックグラウンドで順次生成
    _generateLocalThumbnailsBatch(entries.values.toList());
    return entries.length;
  }

  /// 前の版で取り込んで仮の名前のままの動画を、撮影日時の名前に直す。
  /// 並びが変わらないよう updatedAt は触らない
  Future<void> renamePlaceholders() async {
    var changed = false;
    for (final item in _box.values.toList()) {
      if (!item.isLocal || !LocalMediaImport.isPlaceholderName(item.title)) {
        continue;
      }
      final title = await LocalMediaImport.titleFor(item.uri, item.title);
      if (title == item.title) continue;
      item.title = title;
      await _box.put(item.id, item);
      changed = true;
    }
    if (changed && mounted) _refresh();
  }

  void _generateLocalThumbnailsBatch(List<LoopItem> items) async {
    for (final item in items) {
      try {
        final thumbPath =
            await ThumbnailService().generateFromVideo(item.id, item.uri);
        if (thumbPath != null) {
          item.thumbnailPath = thumbPath;
          await _box.put(item.id, item);
        }
      } catch (_) {}
    }
    if (items.isNotEmpty) _refresh();
  }

  /// サムネイルの無い曲（画像の URL があるか、動画から作れるもの）
  Future<List<LoopItem>> missingThumbnails() async {
    final targets = <LoopItem>[];
    for (final item in _box.values.toList()) {
      final path = item.thumbnailPath;
      if (path != null && await File(path).exists()) continue;
      if (item.thumbnailUrl != null ||
          item.videoId != null ||
          (item.isLocal && item.uri.isNotEmpty)) {
        targets.add(item);
      }
    }
    return targets;
  }

  /// 取得したサムネイルをまとめて保存する。並び順は変えない（updatedAt は触らない）。
  /// 取得の間に消された曲は戻さず、画像も消す
  Future<void> saveThumbnailPaths(Map<String, String> paths) async {
    final kept = <String, LoopItem>{};
    for (final MapEntry(key: id, value: path) in paths.entries) {
      final item = _box.get(id);
      if (item == null) {
        await ThumbnailService().delete(id);
        continue;
      }
      item.thumbnailPath = path;
      kept[id] = item;
    }
    if (kept.isEmpty) return;
    await _box.putAll(kept);
    _refresh();
  }

  /// アイテムを複製（新IDで同じ内容のコピーを作成）
  Future<LoopItem> duplicate(LoopItem source) async {
    final id = IdGenerator.next();
    final copy = LoopItem(
      id: id,
      title: L10n.current.copyOf(source.title),
      uri: source.uri,
      sourceType: source.sourceType,
      videoId: source.videoId,
      thumbnailUrl: source.thumbnailUrl,
      thumbnailPath: source.thumbnailPath,
      pointAMs: source.pointAMs,
      pointBMs: source.pointBMs,
      speed: source.speed,
      memo: source.memo,
      tagIds: List.from(source.tagIds),
      youtubeUrl: source.youtubeUrl,
      channelName: source.channelName,
      customChannel: source.customChannel,
      regions: source.regions
          .asMap()
          .entries
          .map((e) => LoopRegion(
                id: IdGenerator.next(),
                name: e.value.name,
                pointAMs: e.value.pointAMs,
                pointBMs: e.value.pointBMs,
              ))
          .toList(),
    );
    await add(copy);
    return copy;
  }

  // --- タグ一括操作 ---

  Future<void> addTagToItems(List<String> itemIds, String tagId) async {
    for (final id in itemIds) {
      final item = _box.get(id);
      if (item != null && !item.tagIds.contains(tagId) &&
          item.tagIds.length < AppLimits.maxTagsPerItem) {
        item.tagIds.add(tagId);
        await _box.put(id, item);
      }
    }
    _refresh();
  }

  Future<void> removeTagFromItems(List<String> itemIds, String tagId) async {
    for (final id in itemIds) {
      final item = _box.get(id);
      if (item != null) {
        item.tagIds.remove(tagId);
        await _box.put(id, item);
      }
    }
    _refresh();
  }

  Future<void> clearTagsFromItems(List<String> itemIds) async {
    for (final id in itemIds) {
      final item = _box.get(id);
      if (item != null && item.tagIds.isNotEmpty) {
        item.tagIds.clear();
        await _box.put(id, item);
      }
    }
    _refresh();
  }

  /// タグが削除されたとき、全アイテムから除去
  Future<void> removeTagFromAll(String tagId) async {
    for (final item in _box.values) {
      if (item.tagIds.remove(tagId)) {
        await _box.put(item.id, item);
      }
    }
    _refresh();
  }

  /// 共有インポート用: 枠を一括追加してIDリストを返す（1回のみUI更新）
  Future<List<String>> importSharedItems(
      List<ShareItem> sharedItems, Map<String, String> tagNameToId) async {
    final itemIds = <String>[];
    final newItemIds = <String>[];
    for (final si in sharedItems) {
      if (si.videoId.isEmpty) continue;

      final existing =
          _box.values.where((i) => i.videoId == si.videoId).firstOrNull;
      if (existing != null) {
        itemIds.add(existing.id);
        if (si.regions.isNotEmpty) {
          // 旧形式の AB しか無い曲は先に区間にする（足すと元の AB が見えなくなる）
          final regions = existing.ensureRegions();
          for (final sr in si.regions) {
            if (regions.length >= AppLimits.maxRegions) break;
            if (!regions.any((r) => r.name == sr.name)) {
              regions.add(sr.toLoopRegion(IdGenerator.next()));
            }
          }
        }
        for (final tagName in si.tags) {
          if (existing.tagIds.length >= AppLimits.maxTagsPerItem) break;
          final tagId = tagNameToId[tagName];
          if (tagId != null && !existing.tagIds.contains(tagId)) {
            existing.tagIds.add(tagId);
          }
        }
        await _box.put(existing.id, existing);
        continue;
      }

      final id = IdGenerator.next();
      final tagIds =
          si.tags.map((name) => tagNameToId[name]).whereType<String>().toList();
      final regions = si.regions
          .take(AppLimits.maxRegions)
          .toList()
          .asMap()
          .entries
          .map((e) => e.value.toLoopRegion('${id}_r${e.key}'))
          .toList();
      final item = LoopItem(
        id: id,
        title: si.title,
        uri: '',
        sourceType: SourceTypes.youtube,
        videoId: si.videoId,
        youtubeUrl: 'https://youtu.be/${si.videoId}',
        thumbnailUrl: 'https://img.youtube.com/vi/${si.videoId}/hqdefault.jpg',
        fetchStatus: 'fetching',
        tagIds: tagIds,
        regions: regions,
      );
      await _box.put(id, item);
      itemIds.add(id);
      newItemIds.add(id);
    }
    _refresh();
    return itemIds;
  }
}

// --- Tag ---

final tagsProvider = StateNotifierProvider<TagsNotifier, List<Tag>>((ref) {
  return TagsNotifier(AppBoxes.tags);
});

class TagsNotifier extends StateNotifier<List<Tag>> {
  final Box<Tag> _box;

  /// 並び順はユーザーが決める（[reorder]）。曲に付いたタグの表示もこの順に従う
  TagsNotifier(this._box) : super(_sorted(_box)) {
    // 並び順が無いタグ（以前のタグ・共有やバックアップから入ったもの）に今の並びで番号を振る
    if (state.any((t) => t.order == null)) _renumber(state);
  }

  static List<Tag> _sorted(Box<Tag> box) =>
      box.values.toList()..sort(Tag.compare);

  void _refresh() => state = _sorted(_box);

  /// [tags] の並びどおりに 0, 1, 2… を振って保存する
  void _renumber(List<Tag> tags) {
    for (var i = 0; i < tags.length; i++) {
      tags[i].order = i;
    }
    _box.putAll({for (final t in tags) t.id: t});
    state = List.of(tags);
  }

  Future<Tag> create(String name) async {
    final id = IdGenerator.next();
    // 新しいタグは末尾に
    final last = state.map((t) => t.order ?? -1).fold(-1, (a, b) => a > b ? a : b);
    // 入力欄を通らない作り方（取り込み元のプレイリスト名など）でも上限を越えない
    final tag = Tag(
        id: id,
        name: AppLimits.clip(name, AppLimits.tagNameMaxLength),
        order: last + 1);
    await _box.put(id, tag);
    _refresh();
    return tag;
  }

  /// 並べ替え。[newIndex] は動かした後の位置（ReorderableListView の onReorderItem と同じ）
  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.length) return;
    final list = List.of(state);
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), moved);
    _renumber(list);
  }

  Future<void> rename(String id, String newName) async {
    final tag = _box.get(id);
    if (tag != null) {
      tag.name = AppLimits.clip(newName, AppLimits.tagNameMaxLength);
      await _box.put(id, tag);
      _refresh();
    }
  }

  Future<void> setColor(String id, int colorIndex) async {
    final tag = _box.get(id);
    if (tag != null) {
      tag.colorIndex = colorIndex;
      await _box.put(id, tag);
      _refresh();
    }
  }

  /// タグ一覧のサムネにする曲。null で自動に戻す
  Future<void> setThumb(String id, String? itemId) async {
    final tag = _box.get(id);
    if (tag != null) {
      tag.thumbItemId = itemId;
      await _box.put(id, tag);
      _refresh();
    }
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
    _refresh();
  }
}

// --- タグフィルター ---

/// タグフィルター: キー=タグID, 値=true(含む)/false(除外)
final tagFilterProvider = StateProvider<Map<String, bool>>((ref) => {});

/// 自動キャッシュに映像がある動画の ID（絞り込み「通信なしで聴ける曲」用）。
/// キャッシュは裏で増減するので、絞り込みのシートを開くときに読み直す
final cachedVideoIdsProvider =
    FutureProvider<Set<String>>((ref) => MediaCache.cachedVideoIds());

// --- Playlist ---

final playlistsProvider =
    StateNotifierProvider<PlaylistsNotifier, List<app.Playlist>>((ref) {
  final notifier = PlaylistsNotifier(AppBoxes.playlists,
      items: () => ref.read(loopItemsProvider));
  // 曲（タグ・取得完了・削除）が変わったら、タグで自動に入れるプレイリストの中身を合わせる
  ref.listen<List<LoopItem>>(loopItemsProvider, (_, items) {
    notifier.syncTagItems(items);
  }, fireImmediately: true);
  return notifier;
});

class PlaylistsNotifier extends StateNotifier<List<app.Playlist>> {
  final Box<app.Playlist> _box;

  /// いまの曲一覧（タグで自動に入れる曲を決めるのに使う）
  final List<LoopItem> Function() _items;

  PlaylistsNotifier(this._box, {List<LoopItem> Function()? items})
      : _items = items ?? (() => const []),
        super(_box.values.toList()..sort(app.Playlist.compare));

  /// 並べ替え。[newIndex] は動かした後の位置（ReorderableListView の onReorderItem と同じ）。
  /// 一覧の並びどおりに 0, 1, 2… を振って保存する
  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.length) return;
    final list = List.of(state);
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), moved);
    for (var i = 0; i < list.length; i++) {
      list[i].order = i;
    }
    _box.putAll({for (final pl in list) pl.id: pl});
    state = list;
  }

  /// 自動で入れるタグに合わせて、全プレイリストの中身を直す
  void syncTagItems(List<LoopItem> items) {
    final changed = <String, app.Playlist>{};
    for (final pl in _box.values) {
      if (pl.syncTagItems(items)) changed[pl.id] = pl;
    }
    if (changed.isEmpty) return;
    _box.putAll(changed);
    _refresh();
  }

  /// 自動で入れるタグを設定する（空で解除。タグで入った曲は手で足した曲として残す）
  Future<void> setTags(String playlistId, List<String> tagIds) async {
    final pl = _box.get(playlistId);
    if (pl == null) return;
    pl.tagIds = List.of(tagIds);
    if (tagIds.isEmpty) {
      // 解除しても今入っている曲は消さない（急に空になるのを避ける）
      pl.tagItemIds.clear();
      pl.excludedItemIds.clear();
    } else {
      pl.syncTagItems(_items());
    }
    await _box.put(playlistId, pl);
    _refresh();
  }

  void _refresh() {
    state = _box.values.toList()..sort(app.Playlist.compare);
  }

  /// box を直接書き換えた側から一覧の再読込を促すための入口
  void reload() => _refresh();

  Future<void> add(app.Playlist playlist) async {
    await _box.put(playlist.id, playlist);
    _refresh();
  }

  Future<void> update(app.Playlist playlist) async {
    await _box.put(playlist.id, playlist);
    _refresh();
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
    _refresh();
  }

  Future<app.Playlist> duplicate(String id) async {
    final src = _box.get(id);
    if (src == null) throw Exception('Playlist not found');
    final newId = IdGenerator.next();
    final copy = app.Playlist(
      id: newId,
      name: L10n.current.copyOf(src.name),
      itemIds: List.from(src.itemIds),
      regionSelections: Map.fromEntries(
        src.regionSelections.entries
            .map((e) => MapEntry(e.key, List<String>.from(e.value))),
      ),
      disabledItemIds: Set.from(src.disabledItemIds),
      thumbnailItemId: src.thumbnailItemId,
      tagIds: List.from(src.tagIds),
      tagItemIds: Set.from(src.tagItemIds),
      excludedItemIds: Set.from(src.excludedItemIds),
    );
    await _box.put(newId, copy);
    _refresh();
    return copy;
  }

  Future<void> addItems(String playlistId, List<String> itemIds,
      {Map<String, List<String>>? regions}) async {
    final pl = _box.get(playlistId);
    if (pl == null) return;
    for (final id in itemIds) {
      if (!pl.itemIds.contains(id)) pl.itemIds.add(id);
      // 手で足した曲になる（タグが外れても残す・外した印も消す）
      pl.tagItemIds.remove(id);
      pl.excludedItemIds.remove(id);
    }
    if (regions != null) {
      for (final entry in regions.entries) {
        if (entry.value.isNotEmpty) {
          pl.regionSelections[entry.key] = entry.value;
        }
      }
    }
    await _box.put(playlistId, pl);
    _refresh();
  }

  Future<void> removeItem(String playlistId, String itemId) async {
    final pl = _box.get(playlistId);
    if (pl == null) return;
    pl.itemIds.remove(itemId);
    pl.regionSelections.remove(itemId);
    pl.tagItemIds.remove(itemId);
    // タグに当てはまる曲は、外したと覚えておかないと次の同期でまた入る
    final item = _items().where((i) => i.id == itemId).firstOrNull;
    if (item != null && pl.matchesTags(item)) pl.excludedItemIds.add(itemId);
    await _box.put(playlistId, pl);
    _refresh();
  }

  Future<void> updateRegionSelection(
      String playlistId, String itemId, List<String> regionIds) async {
    final pl = _box.get(playlistId);
    if (pl == null) return;
    // 空リスト = 0区間選択（スキップ）として保存
    pl.regionSelections[itemId] = regionIds;
    await _box.put(playlistId, pl);
    _refresh();
  }

  Future<void> toggleItemEnabled(String playlistId, String itemId) async {
    final pl = _box.get(playlistId);
    if (pl == null) return;
    if (pl.disabledItemIds.contains(itemId)) {
      pl.disabledItemIds.remove(itemId);
    } else {
      pl.disabledItemIds.add(itemId);
    }
    await _box.put(playlistId, pl);
    _refresh();
  }

  Future<void> setThumbnailItem(String playlistId, String? itemId) async {
    final pl = _box.get(playlistId);
    if (pl == null) return;
    pl.thumbnailItemId = itemId;
    await _box.put(playlistId, pl);
    _refresh();
  }
}
