import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheets.dart';
import '../../models/loop_state.dart';
import '../../providers/player_provider.dart';
import '../glass_panel.dart';
import 'player_controls.dart';
import 'player_glass_bar.dart';
import '../../core/utils/rate_label.dart';

/// 単体再生画面の下部コントローラー（[PlayerGlassBar] の中身）。
///
/// シーク領域（波形 + ミニマップ + ズーム）/ 先頭(A)へ・−N 秒・再生(大)・+N 秒・ループ ON/OFF /
/// ピル（区間・編集・速度・その他）。
/// 区間パネルを開いている間は [compact]。AB 編集中は [editBlock] をシーク領域の下に出し、
/// ピルは「保存して終了」になる。
class SinglePlayerBar extends ConsumerWidget {
  const SinglePlayerBar({
    super.key,
    required this.seekbar,
    this.compact = false,
    this.regionsOpen = false,
    required this.loop,
    required this.onToggleLoop,
    required this.editing,
    required this.canEdit,
    required this.onToggleRegions,
    required this.onEdit,
    required this.onFinishEdit,
    required this.onMore,
    this.onSetA,
    this.onSetB,
    this.editBlock,
    this.onRevert,
    this.practicing = false,
    this.onStopPractice,
  });

  /// 練習モード中。編集と速度のピルの代わりに「練習」のピルを出す（押すと終える）。
  /// 速度は練習が決めるので、手では変えさせない。入るのは「その他」から
  final bool practicing;
  final VoidCallback? onStopPractice;

  /// 編集中の「元に戻す」（編集を始めたときの A/B へ）。動かしていなければ null で無効
  final VoidCallback? onRevert;

  /// 編集中のピル「今を A」「今を B」。動画未ロード時は null で無効化
  final VoidCallback? onSetA;
  final VoidCallback? onSetB;

  final Widget seekbar;

  /// 低い形（ピル行なし）。ふだんは使わない
  final bool compact;

  /// AB 区間の一覧を開いているか（ピルの矢印が変わる。同じ場所で開閉できる）
  final bool regionsOpen;

  /// いまのループ状態（ON/OFF と A 点を使う）
  final LoopState loop;
  final VoidCallback? onToggleLoop;

  /// AB 編集中
  final bool editing;

  /// 区間を選んでいて「編集」に入れる
  final bool canEdit;
  final VoidCallback onToggleRegions;
  final VoidCallback onEdit;
  final VoidCallback onFinishEdit;
  final VoidCallback onMore;

  /// 編集中にシーク領域の下へ出すブロック（A/B の微調整）
  final Widget? editBlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dim = theme.colorScheme.onSurface.withValues(alpha: 0.7);
    final playing = ref.watch(playingProvider).valueOrNull ?? false;
    final hasSource = ref.watch(videoSourceProvider) != null;
    final seekStep = ref.watch(seekStepProvider);
    final rate = ref.watch(rateProvider).valueOrNull ?? 1.0;
    // プレイヤーは操作のときだけ取る（build で触らない: テストで差し替えやすくする）
    void seekBy(int seconds) {
      final player = ref.read(playerProvider);
      final target = player.state.position + Duration(seconds: seconds);
      player.seek(target < Duration.zero ? Duration.zero : target);
    }

    final regionsPill = GlassPill(
      onTap: onToggleRegions,
      active: regionsOpen,
      tooltip: regionsOpen ? context.l10n.regionsClose : context.l10n.regionsOpen,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.format_list_bulleted,
              size: AppIconSizes.sm,
              color: regionsOpen ? AppTheme.accentGreen : null),
          const SizedBox(width: AppSpacing.sm),
          Text(context.l10n.regionsPill,
              style: theme.textTheme.labelMedium!
                  .copyWith(color: regionsOpen ? AppTheme.accentGreen : null)),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            regionsOpen ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
            size: AppIconSizes.sm,
            color: regionsOpen ? AppTheme.accentGreen : dim,
          ),
        ],
      ),
    );
    final speedPill = _SpeedPill(rate: rate, enabled: hasSource);
    final morePill = GlassPill(
      onTap: onMore,
      tooltip: context.l10n.more,
      padding: const EdgeInsets.all(9),
      child: const Icon(Icons.more_horiz, size: AppIconSizes.md),
    );

    final List<Widget> pills;
    if (editing) {
      pills = [
        GlassPill(
          onTap: onFinishEdit,
          active: true,
          tooltip: context.l10n.editAbSaveFinish,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check, size: AppIconSizes.sm,
                  color: AppTheme.accentGreen),
              const SizedBox(width: AppSpacing.sm),
              Text(context.l10n.saveAndFinish,
                  style: theme.textTheme.labelMedium!
                      .copyWith(color: AppTheme.accentGreen)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        // 押せないときも場所は残す（動かした瞬間にピルが現れて並びがずれないように）
        GlassPill(
          onTap: onRevert,
          tooltip: context.l10n.editAbRevert,
          padding: const EdgeInsets.all(9),
          child: Icon(Icons.undo,
              size: AppIconSizes.md,
              color: onRevert == null ? theme.disabledColor : null),
        ),
        const Spacer(),
        SetPointPill(label: 'A', color: AppTheme.pointAColor, onTap: onSetA),
        const SizedBox(width: AppSpacing.md),
        SetPointPill(label: 'B', color: AppTheme.pointBColor, onTap: onSetB),
      ];
    } else {
      pills = [
        regionsPill,
        const Spacer(),
        if (practicing) ...[
          GlassPill(
            onTap: onStopPractice,
            active: true,
            tooltip: context.l10n.practiceEnd,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.school_outlined,
                    size: AppIconSizes.sm, color: AppTheme.accentGreen),
                const SizedBox(width: AppSpacing.sm),
                Text(context.l10n.practiceRate(rateLabel(rate)),
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: AppTheme.accentGreen,
                      fontFeatures: const [FontFeature('tnum')],
                    )),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
        ] else if (canEdit) ...[
          GlassPill(
            onTap: onEdit,
            tooltip: context.l10n.editAb,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_outlined, size: AppIconSizes.sm, color: dim),
                const SizedBox(width: AppSpacing.sm),
                Text(context.l10n.edit, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
        ],
        if (!practicing) ...[
          speedPill,
          const SizedBox(width: AppSpacing.md),
        ],
        morePill,
      ];
    }

    return PlayerGlassBar(
      seekbar: seekbar,
      compact: compact,
      extra: editing ? editBlock : null,
      transport: [
        // 先頭へ（ループ中は A へ）
        TransportIconButton(
          icon: Icons.first_page_rounded,
          size: 30,
          tooltip: loop.enabled && loop.hasA ? context.l10n.toA : context.l10n.toStart,
          onPressed: hasSource
              ? () => ref.read(playerProvider).seek(
                  loop.enabled && loop.hasA ? loop.pointA! : Duration.zero)
              : null,
        ),
        TransportIconButton(
          icon: PlayerControls.rewindIcon(seekStep),
          size: 30,
          tooltip: context.l10n.seekBackTip(seekStep),
          onPressed: hasSource ? () => seekBy(-seekStep) : null,
          onLongPress: (pos) => PlayerControls.showStepMenu(context, pos, ref),
        ),
        BigPlayButton(
          playing: playing,
          enabled: hasSource,
          size: PlayerGlassBar.playSizeFor(context, compact: compact),
          onTap: () => ref.read(playerProvider).playOrPause(),
        ),
        TransportIconButton(
          icon: PlayerControls.forwardIcon(seekStep),
          size: 30,
          tooltip: context.l10n.seekForwardTip(seekStep),
          onPressed: hasSource ? () => seekBy(seekStep) : null,
          onLongPress: (pos) => PlayerControls.showStepMenu(context, pos, ref),
        ),
        ToggleIconButton(
          icon: Icons.repeat,
          on: loop.enabled,
          onPressed: hasSource ? onToggleLoop : null,
          tooltip: loop.enabled ? context.l10n.loopOn : context.l10n.loopOff,
        ),
      ],
      pills: pills,
    );
  }
}

/// 速度のピル。タップでメニュー
class _SpeedPill extends ConsumerWidget {
  const _SpeedPill({required this.rate, required this.enabled});

  final double rate;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Builder(
      builder: (button) => GlassPill(
        tooltip: context.l10n.speed,
        onTap: !enabled
            ? null
            : () => AppSheets.actions(
                  context,
                  anchor: button,
                  actions: [
                    for (final s in PlayerControls.speeds)
                      SheetAction(
                        label: rateLabel(s),
                        selected: sameRate(s, rate),
                        onTap: () => ref.read(playerProvider).setRate(s),
                      ),
                  ],
                ),
        active: rate != 1.0,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: 9),
        child: Text(
          rateLabel(rate),
          style: theme.textTheme.labelMedium!.copyWith(
            color: rate != 1.0 ? AppTheme.accentGreen : null,
            fontFeatures: const [FontFeature('tnum')],
          ),
        ),
      ),
    );
  }
}
