import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_snack_bar.dart';
import '../../services/playback/av_sync_log.dart';
import '../../services/playback/hq_audio.dart';
import 'audio_formats_section.dart';

/// 高音質の音声（HqAudio）の取得・取り付けと、映像と音声のずれ（AvSyncLog）の記録を見せる。
/// 端末では logcat を読めないので、落とせない原因をこれで確かめる。コピーもできる
class HqAudioLogDialog extends StatelessWidget {
  const HqAudioLogDialog({super.key});

  static Future<void> show(BuildContext context) =>
      showDialog(context: context, builder: (_) => const HqAudioLogDialog());

  static List<String> get _lines =>
      [...AvSyncLog.records, ...HqAudio.recentLog];

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context)
        .textTheme
        .labelSmall!
        .copyWith(fontFamily: 'monospace', height: 1.4);
    return AlertDialog(
      title: Text(context.l10n.hqLog),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AudioFormatsSection(),
              ValueListenableBuilder<int>(
                valueListenable: HqAudio.logVersion,
                builder: (context, _, _) {
                  final lines = _lines;
                  if (lines.isEmpty) {
                    return Text(context.l10n.hqLogEmpty,
                        style: TextStyle(color: AppTheme.muted(context)));
                  }
                  return SelectableText(lines.join('\n'), style: style);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: _lines.join('\n')));
            AppToast.instance
                .show(AppSnackBar.success(context.l10n.logCopied));
          },
          child: Text(context.l10n.copy),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.close),
        ),
      ],
    );
  }
}
