import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../providers/debug_mode_provider.dart';
import '../../providers/perf_overlay_provider.dart';
import '../../widgets/settings/hq_audio_log_dialog.dart';
import '../../widgets/settings/settings_parts.dart';
import '../../widgets/settings/stats_dialog.dart';

/// 設定「デバッグ」。アップデートの札を 5 回押した端末にだけ、設定のトップにボタンが出る
class DebugSettingsScreen extends ConsumerWidget {
  const DebugSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsPage(
      title: context.l10n.settingsDebug,
      children: [
        SettingsGroup(
          children: [
            // GitHub のプレリリース（-beta のタグ）も更新として知らせる
            SettingsSwitchRow(
              icon: Icons.science_outlined,
              title: context.l10n.debugBetaUpdates,
              value: ref.watch(betaUpdatesProvider),
              onChanged: (v) => ref.read(betaUpdatesProvider.notifier).value = v,
            ),
            SettingsSwitchRow(
              icon: Icons.speed,
              title: context.l10n.debugPerfOverlay,
              value: ref.watch(perfOverlayProvider),
              onChanged: (_) => ref.read(perfOverlayProvider.notifier).toggle(),
            ),
            SettingsSwitchRow(
              icon: Icons.av_timer,
              title: context.l10n.debugBeatError,
              value: ref.watch(showBeatErrorProvider),
              onChanged: (v) => ref.read(showBeatErrorProvider.notifier).value = v,
            ),
            // 高音質が付かない時に、端末だけで原因を追えるように
            SettingsRow(
              icon: Icons.receipt_long,
              title: context.l10n.hqLog,
              onTap: () => HqAudioLogDialog.show(context),
            ),
            SettingsRow(
              icon: Icons.analytics_outlined,
              title: context.l10n.stats,
              onTap: () => StatsDialog.show(context),
            ),
          ],
        ),
        SettingsGroup(
          children: [
            // 終了すると中の設定も切れ、トップのボタンも消える（このページも閉じる）
            SettingsRow(
              icon: Icons.logout,
              title: context.l10n.debugExit,
              showChevron: false,
              onTap: () {
                ref.read(debugModeProvider.notifier).disable();
                Navigator.of(context).maybePop();
              },
            ),
          ],
        ),
      ],
    );
  }
}
