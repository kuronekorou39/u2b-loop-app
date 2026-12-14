import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../theme/app_theme.dart';
import 'app_sheets.dart';

/// アプリ共通のダイアログ。
///
/// 以前は名前入力ダイアログが6ファイル12箇所、削除確認が5箇所にコピペされており、
/// ボタン文言・maxLength・trim の有無・controller の後始末が箇所ごとに違っていた。
class AppDialogs {
  AppDialogs._();

  /// テキストを入力させる。既定（[maxLines] が 1）は改行の入らない 1 つの値だが、
  /// 長いときは欄の中で折り返して 4 行まで広がる（1 行のまま横に流れると、
  /// 30 文字を超えたあたりから前後が見えず直しづらい）。Enter は確定。
  /// [maxLines] を 2 以上にすると改行できる欄（メモなど）
  ///
  /// 戻り値は trim 済みの入力文字列。キャンセル時は null。空文字のときも null
  /// （[allowEmpty] なら '' を返す。メモを消すときなど）。
  /// controller はダイアログが持ち、閉じ終わってから破棄する
  /// （pop の直後に破棄すると、閉じるアニメーション中に使われて落ちる）。
  ///
  /// [maxLength] は入力中には切り詰めない。TextField の maxLength に任せると、
  /// 上限を超えた初期値（取り込んだ長い曲名など）を 1 文字消しただけで
  /// 末尾が上限までまとめて消える。超えている間は文字数を赤く出して OK を押せなくする
  static Future<String?> prompt(
    BuildContext context, {
    required String title,
    String initialValue = '',
    String? hintText,
    String confirmLabel = 'OK',
    int? maxLength,
    int maxLines = 1,
    int? minLines,
    bool allowEmpty = false,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _PromptDialog(
        title: title,
        initialValue: initialValue,
        hintText: hintText,
        confirmLabel: confirmLabel,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: minLines,
      ),
    );
    if (result == null) return null;
    if (result.isEmpty && !allowEmpty) return null;
    return result;
  }

  /// 削除の確認。削除してよければ true。
  static Future<bool> confirmDelete(
    BuildContext context, {
    required String message,
    String? title,
    String? confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title ?? ctx.l10n.deleteConfirmTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel ?? ctx.l10n.delete,
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return result == true;
  }

  /// はい/いいえの確認（削除以外の後戻りしにくい操作）。
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'OK',
    String? cancelLabel,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel ?? ctx.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel,
                style: destructive ? const TextStyle(color: Colors.red) : null),
          ),
        ],
      ),
    );
    return result == true;
  }
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.initialValue,
    required this.hintText,
    required this.confirmLabel,
    required this.maxLength,
    required this.maxLines,
    required this.minLines,
  });

  final String title;
  final String initialValue;
  final String? hintText;
  final String confirmLabel;
  final int? maxLength;
  final int maxLines;
  final int? minLines;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  /// 改行なしの欄が折り返して広がる行数の上限（超えたら欄の中でスクロール）
  static const _wrapLines = 4;

  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final maxLength = widget.maxLength;
        final length = value.text.characters.length;
        final over = maxLength != null && length > maxLength;
        void submit() {
          if (!over) Navigator.pop(context, _controller.text.trim());
        }

        final singleValue = widget.maxLines == 1;
        return AppFormDialog(
          title: widget.title,
          content: TextField(
            controller: _controller,
            autofocus: true,
            maxLines: singleValue ? _wrapLines : widget.maxLines,
            minLines: singleValue ? 1 : widget.minLines,
            // 複数行の欄でも Enter を改行にしない（貼り付けた改行も入れない）
            keyboardType: singleValue ? TextInputType.text : null,
            textInputAction: singleValue ? TextInputAction.done : null,
            inputFormatters: singleValue
                ? [FilteringTextInputFormatter.deny(RegExp(r'[\r\n]'))]
                : null,
            decoration: InputDecoration(
              hintText: widget.hintText,
              isDense: true,
              border: const OutlineInputBorder(),
              errorText: over ? context.l10n.charCount(length, maxLength) : null,
            ),
            onSubmitted: singleValue ? (_) => submit() : null,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancel),
            ),
            TextButton(
              onPressed: over ? null : submit,
              child: Text(widget.confirmLabel),
            ),
          ],
        );
      },
    );
  }
}

/// 入力欄のあるダイアログの土台。ふつうは [AlertDialog]（中はスクロール）。
///
/// 低い画面（横向きの電話、[AppSheets.isShortScreen]）ではキーボードが出ると残りが
/// 200px ほどしかなく、AlertDialog の見出し・ボタンの行・上下の余白だけで埋まって
/// 入力欄がつぶれていた。そこでは画面の上に寄せ（キーボードが出ても動かない）、
/// 見出しとボタンを 1 行にまとめ、残りを全部中身に使う。
/// 中身の組み方も変えたいとき（欄を横に並べるなど）は [compactIn] で分ける
class AppFormDialog extends StatelessWidget {
  const AppFormDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  /// 横向きのタブレットで、キーボードを出すと残りが 430 ほどしか無い画面の高さ
  static const _keyboardShortHeight = 900.0;

  /// 低い画面向けの詰めた形で出るか。横向きのタブレットもキーボードが画面の半分を占めて
  /// 中身が切れるので詰める。キーボードの有無では切り替えない（組み直すと入力欄が作り直され、
  /// フォーカスが外れてキーボードが閉じる）
  static bool compactIn(BuildContext context) {
    if (AppSheets.isShortScreen(context)) return true;
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height && size.height < _keyboardShortHeight;
  }

  @override
  Widget build(BuildContext context) {
    if (!compactIn(context)) {
      return AlertDialog(
        title: Text(title),
        scrollable: true,
        content: content,
        actions: actions,
      );
    }
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxl, vertical: AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSheets.dialogMaxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: Theme.of(context).textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  for (final a in actions) ...[
                    const SizedBox(width: AppSpacing.xs),
                    a,
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(child: SingleChildScrollView(child: content)),
            ],
          ),
        ),
      ),
    );
  }
}
