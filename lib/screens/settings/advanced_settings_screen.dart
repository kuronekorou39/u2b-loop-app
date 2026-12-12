import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/glass_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/settings/settings_parts.dart';

/// 設定「表示・再生」: 言語・すりガラス効果・タグのサムネ・高音質・音量の正規化。
/// 消す操作は「データ」、デバッグはトップの別のボタン。横画面は群を左右に並べる
class AdvancedSettingsScreen extends ConsumerWidget {
  const AdvancedSettingsScreen({super.key});

  /// ページの名前（トップのボタンと同じ）
  static String titleOf(AppLocalizations l10n) =>
      l10n.settingsDisplayPlayback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final display = SettingsGroup(
      title: l10n.settingsGroupDisplay,
      children: [
        // 読めない言語になっても探せるよう、見出しは両方の言語で書く
        SettingsRow(
          icon: Icons.language,
          title: '言語 / Language',
          trailing: DropdownButtonHideUnderline(
            child: DropdownButton<AppLanguage>(
              value: ref.watch(languageProvider),
              items: [
                for (final v in AppLanguage.values)
                  DropdownMenuItem(
                    value: v,
                    child: Text(v.nativeName ?? l10n.settingsLanguageSystem),
                  ),
              ],
              onChanged: (v) {
                if (v != null) ref.read(languageProvider.notifier).value = v;
              },
            ),
          ),
        ),
        // 再生画面の操作の板・ミニプレイヤー・タブなどの板の後ろをすりガラスのようにぼかす。
        // GPU 負荷があるので、重い端末では切れるようにしてある（切ると半透明の板だけ）。
        // 以前の名前「画面のぼかし」は何のことか分からなかった
        SettingsSwitchRow(
          icon: Icons.blur_on,
          title: l10n.settingsFrostedGlass,
          value: ref.watch(glassBlurProvider),
          onChanged: (v) => ref.read(glassBlurProvider.notifier).value = v,
        ),
        SettingsSwitchRow(
          icon: Icons.image_outlined,
          title: l10n.settingsTagThumbs,
          value: ref.watch(tagThumbsProvider),
          onChanged: (v) => ref.read(tagThumbsProvider.notifier).value = v,
        ),
      ],
    );
    final playback = SettingsGroup(
      title: l10n.settingsGroupPlayback,
      children: [
        // 一体型ストリームの音声は 96kbps。音声専用（128kbps 前後）を別に落として重ねる（HqAudio）。
        // 端末によっては落とせない（403）ことがあるので切れるようにしてある
        SettingsSwitchRow(
          icon: Icons.high_quality,
          title: l10n.settingsHqAudio,
          value: ref.watch(hqAudioProvider),
          onChanged: (v) => ref.read(hqAudioProvider.notifier).value = v,
        ),
        // 曲ごとに測った大きさで音量をそろえる（Loudness）。1 曲ずつ聴くときにも効くので、
        // DJ ミックスではなくここ。再生画面の「その他」の「音量正規化」と同じ設定
        // （ここで切り替えたときは、次に曲を開いたときから効く）
        SettingsSwitchRow(
          icon: Icons.equalizer,
          title: l10n.settingsVolumeNorm,
          value: ref.watch(volumeNormProvider),
          onChanged: (v) => ref.read(volumeNormProvider.notifier).value = v,
        ),
        // DJ なしのとき。音が無くても映像を見せる動画があるので標準はオフ
        SettingsSwitchRow(
          icon: Icons.skip_next,
          title: l10n.settingsSkipSilence,
          value: ref.watch(skipTrailingSilenceProvider),
          onChanged: (v) =>
              ref.read(skipTrailingSilenceProvider.notifier).value = v,
        ),
      ],
    );
    return SettingsPage(
      title: titleOf(l10n),
      wideColumns: [
        [display],
        [playback],
      ],
      children: [display, playback],
    );
  }
}
