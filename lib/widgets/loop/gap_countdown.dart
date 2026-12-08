import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/loop_provider.dart';

/// ループの間（B に着いてから A へ戻るまで止まっている時間）の、始まるまでのカウントダウン。
/// 動画の枠の真ん中に重ねる。周の間でなければ何も出さない。
///
/// ふだんは残りの秒数。[beatMs] と [beats] を渡すと（練習のカウントイン）、最後の
/// [beats] 拍は拍の番号（1, 2, 3 …）を出し、その前は輪だけにする
class GapCountdown extends ConsumerWidget {
  const GapCountdown({super.key, this.beatMs, this.beats = 0});

  /// カウントインの 1 拍の長さ（ミリ秒）と拍数。無ければ秒数だけ
  final double? beatMs;
  final int beats;

  /// これより短い間には出さない（一瞬ちらつくだけになる）
  static const minShown = Duration(seconds: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endsAt = ref.watch(loopProvider.select((l) => l.gapEndsAt));
    if (endsAt == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: Center(
        child: _Countdown(
          key: ValueKey(endsAt),
          endsAt: endsAt,
          beatMs: beatMs,
          beats: beats,
        ),
      ),
    );
  }
}

class _Countdown extends StatefulWidget {
  const _Countdown({
    super.key,
    required this.endsAt,
    required this.beatMs,
    required this.beats,
  });

  final DateTime endsAt;
  final double? beatMs;
  final int beats;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown>
    with SingleTickerProviderStateMixin {
  static const _size = 76.0;

  late final Duration _total = widget.endsAt.difference(DateTime.now());
  late final AnimationController _progress =
      AnimationController(vsync: this, duration: _total);

  @override
  void initState() {
    super.initState();
    if (_total > Duration.zero) _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_total < GapCountdown.minShown) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final leftMs = _total.inMilliseconds * (1 - _progress.value);
        final beatMs = widget.beatMs;
        final counting = beatMs != null && beatMs > 0 && widget.beats > 0;
        // カウントイン: 残りの拍数から、いま何拍目か
        final beatsLeft = counting ? (leftMs / beatMs).ceil() : 0;
        final String label;
        if (!counting) {
          label = '${(leftMs / 1000).ceil().clamp(1, 999)}';
        } else if (beatsLeft <= widget.beats) {
          label = '${(widget.beats - beatsLeft + 1).clamp(1, widget.beats)}';
        } else {
          label = '';
        }
        return Container(
          width: _size,
          height: _size,
          decoration: const BoxDecoration(
              color: Color(0xB3000000), shape: BoxShape.circle),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: CircularProgressIndicator(
                    value: 1 - _progress.value,
                    strokeWidth: 3,
                    color: AppTheme.accentGreen,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
              ),
              Text(
                label,
                style: text.headlineMedium?.copyWith(
                  color: counting ? AppTheme.accentGreen : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature('tnum')],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
