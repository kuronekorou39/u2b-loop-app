import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/practice/practice_ladder.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheets.dart';
import '../../models/practice_state.dart';
import '../../providers/loop_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/practice_provider.dart';
import '../glass_panel.dart';
import '../loop/gap_countdown.dart';

/// 練習モード中の動画枠。動画の上に、練習の状況（左上の小さな札）と、周の間だけ直前の周の
/// 結果（下の 1 行）を重ねる。見本の動画は手元も譜面も見えないと困るので、重ねるものは小さく。
///
/// 枠全体が「ミス」のタップ領域（楽器を持ったまま叩ける大きさ）。動画のふだんの操作
/// （タップでの表示切り替え・全画面）は、練習中はここが引き取る。
/// 映像を隠す段階では動画を外さず、上から覆う（付け外しで再生が乱れないように）
class PracticeOverlay extends ConsumerWidget {
  const PracticeOverlay({
    super.key,
    required this.session,
    this.video,
    this.fullscreen = false,
    this.onToggleFullscreen,
    this.inset = EdgeInsets.zero,
  });

  /// 全画面で出している（ふだんのコントローラーが無いので、再生・一時停止もここに出す）
  final bool fullscreen;

  /// 全画面に入る・解除する（右上のボタン。動画のふだんのボタンは練習中は押せない）
  final VoidCallback? onToggleFullscreen;

  /// 札やボタンを内側へ寄せる量（全画面のノッチ・ジェスチャー領域）
  final EdgeInsets inset;

  final PracticeSession session;

  /// 動画（利用者が動画を非表示にしていれば null）
  final Widget? video;

  /// 動画の上に置く札の地。明るい映像の上でも文字が読める暗さ
  static const _scrim = Color(0x99000000);

  static String _percent(double rate) => '${(rate * 100).round()}%';

  static String _stageHint(PracticeStage stage) => switch (stage) {
        PracticeStage.withModel => L10n.current.stageModelHint,
        PracticeStage.audioOnly => L10n.current.stageAudioHint,
        PracticeStage.solo => L10n.current.stageSoloHint,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inGap = ref.watch(loopProvider.select((l) => l.isInGap));
    final miss = inGap ? session.lastRepMiss : session.missFlagged;
    final controller = ref.read(practiceProvider.notifier);
    final text = Theme.of(context).textTheme;
    final ladder = session.ladder;
    final dim = Colors.white.withValues(alpha: 0.75);

    return Stack(
      fit: StackFit.expand,
      children: [
        video ?? const ColoredBox(color: Colors.black),
        // 周の間は覆いの文字を消す（真ん中にカウントダウンを出すので）
        if (session.hidesVideo || video == null)
          _Cover(stage: ladder.stage, showLabel: !inGap),
        // 周の間: 始まるまでのカウントダウン（見本なしの段階はカウントインの拍）
        GapCountdown(
            beatMs: session.countInBeatMs, beats: session.countInBeats),
        // ミスの印: 枠を赤く縁取る（叩いたのが伝わるように）
        if (miss)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.accentRed, width: 3),
              ),
            ),
          ),
        Positioned.fill(
          child: Semantics(
            button: true,
            label: context.l10n.miss,
            child: GestureDetector(
              key: const ValueKey('practiceMissArea'),
              behavior: HitTestBehavior.opaque,
              onTap: controller.markMiss,
            ),
          ),
        ),
        // 左上: 段階・速度・連続成功の点
        Positioned(
          left: AppSpacing.md + inset.left,
          top: AppSpacing.md + inset.top,
          child: Builder(
            builder: (tag) => GestureDetector(
              key: const ValueKey('practiceStageTag'),
              behavior: HitTestBehavior.opaque,
              // 札を押すと段階を選べる（段階は勝手に変えない）
              onTap: () => AppSheets.actions(
                context,
                anchor: tag,
                title: context.l10n.stage,
                actions: [
                  for (final stage in PracticeStage.values)
                    SheetAction(
                      label: '${'①②③'[stage.index]} '
                          '${PracticeController.stageLabel(stage)}',
                      subtitle: _stageHint(stage),
                      selected: stage == ladder.stage,
                      onTap: () => controller.setStage(stage),
                    ),
                ],
              ),
              child: _Tag(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${'①②③'[ladder.stage.index]} '
                    '${PracticeController.stageLabel(ladder.stage)}',
                    style: text.labelMedium?.copyWith(
                        color: AppTheme.accentGreen,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    _percent(ladder.rate),
                    style: text.labelMedium?.copyWith(
                      color: Colors.white,
                      fontFeatures: const [FontFeature('tnum')],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  for (var i = 0; i < session.params.cleanToAdvance; i++)
                    Padding(
                      padding: const EdgeInsets.only(left: 3),
                      child: Icon(
                        i < ladder.cleanStreak
                            ? Icons.circle
                            : Icons.circle_outlined,
                        size: 10,
                        color: i < ladder.cleanStreak
                            ? AppTheme.accentGreen
                            : dim,
                      ),
                    ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(Icons.expand_more, size: AppIconSizes.s, color: dim),
                ],
              ),
              ),
            ),
          ),
        ),
        // 右上: 練習のメニュー
        Positioned(
          right: AppSpacing.xs + inset.right,
          top: AppSpacing.xs + inset.top,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (fullscreen)
              Consumer(builder: (context, ref, _) {
                final playing = ref.watch(playingProvider).valueOrNull ?? false;
                return IconButton(
                  tooltip: playing ? context.l10n.pause : context.l10n.play,
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(backgroundColor: _scrim),
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow,
                      size: AppIconSizes.md, color: Colors.white),
                  onPressed: () => ref.read(playerProvider).playOrPause(),
                );
              }),
            if (onToggleFullscreen != null)
              IconButton(
                key: const ValueKey('practiceFullscreen'),
                tooltip: fullscreen ? context.l10n.fullscreenExit : context.l10n.fullscreen,
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(backgroundColor: _scrim),
                icon: Icon(
                    fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                    size: AppIconSizes.md,
                    color: Colors.white),
                onPressed: onToggleFullscreen,
              ),
            Builder(
            builder: (button) => IconButton(
              tooltip: context.l10n.practiceMenu,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(backgroundColor: _scrim),
              icon: const Icon(Icons.more_vert,
                  size: AppIconSizes.md, color: Colors.white),
              onPressed: () => AppSheets.actions(
                context,
                anchor: button,
                title: '${context.l10n.practice}  ${_percent(session.params.startRate)} → '
                    '${_percent(session.params.targetRate)}',
                actions: [
                  SheetAction(
                    icon: Icons.timer_outlined,
                    label: session.countInBeats == 0
                        ? context.l10n.countInOff
                        : context.l10n.countInBeats(session.countInBeats),
                    onTap: () => AppSheets.actions(
                      context,
                      anchor: button,
                      title: context.l10n.countInTitle,
                      actions: [
                        for (final n in PracticeItemState.countInChoices)
                          SheetAction(
                            label: n == 0 ? context.l10n.none : context.l10n.beatsCountSpaced(n),
                            selected: n == session.countInBeats,
                            onTap: () => controller.setCountIn(n),
                          ),
                      ],
                    ),
                  ),
                  SheetAction(
                    icon: session.clickOn
                        ? Icons.music_note
                        : Icons.music_off_outlined,
                    label: session.clickOn ? context.l10n.clickOn : context.l10n.clickOff,
                    onTap: () => controller.setClick(!session.clickOn),
                  ),
                  SheetAction(
                    icon: Icons.restart_alt,
                    label: context.l10n.practiceResetOne,
                    onTap: controller.resetCurrent,
                  ),
                  SheetAction(
                    icon: Icons.delete_sweep_outlined,
                    label: context.l10n.practiceResetAll,
                    destructive: true,
                    onTap: controller.resetAll,
                  ),
                  SheetAction(
                    icon: Icons.close,
                    label: context.l10n.practiceEnd,
                    onTap: controller.stop,
                  ),
                ],
              ),
            ),
          ),
          ]),
        ),
        // 下: ミスの取り消し（ミスの間）か、直前の周の結果（周の間だけ。再生中は譜面を隠さない）
        Positioned(
          left: AppSpacing.md + inset.left,
          right: AppSpacing.md + inset.right,
          bottom: AppSpacing.md + 3 + inset.bottom,
          child: Center(
            child: miss
                ? Material(
                    color: _scrim,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('practiceUndoMiss'),
                      onTap: controller.undoMiss,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl, vertical: AppSpacing.md),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(context.l10n.miss,
                                style: text.labelLarge?.copyWith(
                                    color: AppTheme.accentRed,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: AppSpacing.lg),
                            const Icon(Icons.undo,
                                size: AppIconSizes.s, color: Colors.white),
                            const SizedBox(width: AppSpacing.xs),
                            Text(context.l10n.undoVerb,
                                style: text.labelLarge
                                    ?.copyWith(color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  )
                : inGap && session.note != null
                    ? IgnorePointer(
                        child: _Tag(
                          child: Text(session.note!,
                              style: text.labelMedium
                                  ?.copyWith(color: Colors.white),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center),
                        ),
                      )
                    : const SizedBox.shrink(),
          ),
        ),
        const Positioned(left: 0, right: 0, bottom: 0, child: _RepProgress()),
      ],
    );
  }
}

/// 動画の上の小さな札
class _Tag extends StatelessWidget {
  const _Tag({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GlassPanel(
        radius: AppRadius.lg,
        blur: false,
        scrim: PracticeOverlay._scrim,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        child: child,
      );
}

/// 映像を隠している間の覆い。いまの段階を大きく出す
class _Cover extends StatelessWidget {
  const _Cover({required this.stage, required this.showLabel});

  final PracticeStage stage;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.darkBackground,
      child: !showLabel
          ? null
          : Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              switch (stage) {
                PracticeStage.withModel => Icons.videocam_off_outlined,
                PracticeStage.audioOnly => Icons.hearing,
                PracticeStage.solo => Icons.volume_off_outlined,
              },
              size: AppIconSizes.xxl,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              switch (stage) {
                PracticeStage.withModel => context.l10n.videoHidden,
                PracticeStage.audioOnly => context.l10n.audioOnlyCue,
                PracticeStage.solo => context.l10n.soloCue,
              },
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
            ),
          ],
        ),
      ),
    );
  }
}

/// いまの周が A〜B のどこまで進んだか（枠の下端の細い線）。見本を消している間の、残りの目安
class _RepProgress extends ConsumerWidget {
  const _RepProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loop = ref.watch(loopProvider);
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final a = loop.pointA, b = loop.pointB;
    final length = a != null && b != null ? (b - a).inMilliseconds : 0;
    final value = length <= 0 || loop.isInGap
        ? 0.0
        : ((position - a!).inMilliseconds / length).clamp(0.0, 1.0);
    return IgnorePointer(
      child: LinearProgressIndicator(
        value: value,
        minHeight: 3,
        color: AppTheme.accentGreen,
        backgroundColor: Colors.white.withValues(alpha: 0.15),
      ),
    );
  }
}
