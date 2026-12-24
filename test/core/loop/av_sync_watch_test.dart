import 'package:flutter_test/flutter_test.dart';
import 'package:u2b_loop_app/core/loop/av_sync_watch.dart';

void main() {
  final t0 = DateTime(2026);
  late AvSyncWatch w;
  setUp(() => w = AvSyncWatch());

  /// [ms] の時点で、映像より音声が [offMs] だけ先にいる
  AvSyncAction at(int ms, int offMs,
          {String media = 'a', bool active = true, bool canFix = true}) =>
      w.check(
        media: media,
        video: Duration(milliseconds: 60000 + ms),
        audio: Duration(milliseconds: 60000 + ms + offMs),
        active: active,
        canFix: canFix,
        now: t0.add(Duration(milliseconds: ms)),
      );

  /// [from]〜[to] を 0.5 秒ごとに見て、none 以外を集める
  List<AvSyncAction> run(int from, int to, int offMs, {bool canFix = true}) => [
        for (var ms = from; ms <= to; ms += 500) at(ms, offMs, canFix: canFix),
      ].where((a) => a != AvSyncAction.none).toList();

  test('1 分ずれたまま 2 秒続いたら合わせ直す（映像が遅れても進んでも）', () {
    expect(run(0, 1500, 60000), isEmpty);
    expect(at(2000, 60000), AvSyncAction.resync);
    w = AvSyncWatch();
    expect(run(0, 2000, -60000), [AvSyncAction.resync]);
  });

  test('シーク直後の一瞬のずれや、1 秒に満たないずれでは動かない', () {
    expect(run(0, 1500, 30000), isEmpty);
    expect(run(2000, 60000, 900), isEmpty);
  });

  test('止まっている間・読み込み待ちの間は数えない', () {
    at(0, 60000);
    at(1900, 60000, active: false);
    expect(at(2000, 60000), AvSyncAction.none);
    expect(at(4000, 60000), AvSyncAction.resync);
  });

  test('裏にいる間は動かず、前面に戻ったらすぐ直す', () {
    expect(run(0, 60000, 60000, canFix: false), isEmpty);
    expect(at(60500, 60000), AvSyncAction.resync);
  });

  test('合わせ直しても戻らなければ 3 回でやめ、やめたことは 1 度だけ知らせる', () {
    expect(run(0, 60000, 5000), [
      AvSyncAction.resync,
      AvSyncAction.resync,
      AvSyncAction.resync,
      AvSyncAction.giveUp,
    ]);
  });

  test('いったん落ち着けば、何度ずれても直す', () {
    var ms = 0;
    for (var i = 0; i < 6; i++) {
      expect(run(ms, ms + 2000, 60000), [AvSyncAction.resync]);
      expect(run(ms + 2500, ms + 14000, 0), isEmpty);
      ms += 14500;
    }
  });

  test('曲が替わったら数え直す', () {
    run(0, 60000, 5000);
    expect(at(60500, 5000, media: 'b'), AvSyncAction.none);
    expect(at(62500, 5000, media: 'b'), AvSyncAction.resync);
  });

  test('位置が取れないときは何もしない', () {
    for (final ms in [0, 3000]) {
      expect(
          w.check(
              media: 'a',
              video: const Duration(seconds: 1),
              audio: null,
              active: true,
              canFix: true,
              now: t0.add(Duration(milliseconds: ms))),
          AvSyncAction.none);
    }
  });
}
