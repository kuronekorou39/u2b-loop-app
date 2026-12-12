import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/build_flavor.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/debug_mode_provider.dart';
import '../../providers/player_provider.dart';
import '../../services/playback/hq_audio.dart';

/// [videoId] に YouTube が用意している音声の形式（一覧だけで、音声は落とさない）
final audioFormatsProvider = FutureProvider.autoDispose
    .family<List<AudioFormat>, String>((ref, id) => HqAudio.listFormats(id));

/// いまの曲に Opus や 256kbps の音声があるかを見せる（デバッグモードのときだけ）。
/// 鳴らす音声の選び方には関わらない
class AudioFormatsSection extends ConsumerWidget {
  const AudioFormatsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (BuildFlavor.store || !ref.watch(debugModeProvider)) {
      return const SizedBox.shrink();
    }
    final videoId = ref.watch(videoSourceProvider)?.videoId;
    if (videoId == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall!.copyWith(color: AppTheme.muted(context));
    final formats = ref.watch(audioFormatsProvider(videoId));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.audioFormatsTitle, style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          ...formats.when(
            skipLoadingOnRefresh: false,
            loading: () => [Text(l10n.audioFormatsLoading, style: muted)],
            error: (_, _) => [
              Text(l10n.audioFormatsFailed, style: muted),
              TextButton(
                onPressed: () => ref.invalidate(audioFormatsProvider(videoId)),
                child: Text(l10n.retry),
              ),
            ],
            data: (list) => [
              for (final f in list) Text(f.label, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(
                list.any((f) => f.isPremiumClass)
                    ? l10n.audioFormats256Found
                    : l10n.audioFormats256Hidden,
                style: muted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
