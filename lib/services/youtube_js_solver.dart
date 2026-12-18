import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:youtube_explode_dart/js_challenge.dart';

/// YouTube のプレイヤーの暗号（URL の n・署名）を、画面に出さない WebView の中で解く。
///
/// 子ども向けの動画（8x1AGTxQffQ など）は ANDROID・VISIONOS では取れず、
/// MWEB なら取れるが URL が暗号のまま返る。解き方は yt-dlp の ejs（assets/ejs、0.9.0）。
/// ライブラリにも同じものを GitHub から取ってくる仕組みがあるが、版が古く（0.8.0）今の
/// プレイヤーを解けず、実行役も PC の Deno しか無い。WebView なら端末の JS エンジンが速い
///
/// ejs 0.9.0 は部品（meriyah・astring）を `require` で読み、本体は `jsc.default` にある
class WebViewJsSolver extends BaseEJSSolver {
  WebViewJsSolver._();

  static final instance = WebViewJsSolver._();

  static const _timeout = Duration(seconds: 30);

  HeadlessInAppWebView? _view;
  Future<InAppWebViewController>? _ready;

  Future<InAppWebViewController> _controller() {
    final ready = _ready ??= _start();
    // 立ち上げに失敗したら、次に呼ばれたときにやり直す
    ready.catchError((Object _) {
      if (identical(_ready, ready)) _ready = null;
      return ready;
    });
    return ready;
  }

  Future<InAppWebViewController> _start() async {
    final lib = await rootBundle.loadString('assets/ejs/yt.solver.lib.min.js');
    final core = await rootBundle.loadString('assets/ejs/yt.solver.core.min.js');
    final loaded = Completer<InAppWebViewController>();
    final view = HeadlessInAppWebView(
      initialData: InAppWebViewInitialData(data: '<html><body></body></html>'),
      onLoadStop: (controller, _) {
        if (!loaded.isCompleted) loaded.complete(controller);
      },
    );
    _view?.dispose();
    _view = view;
    await view.run();
    final controller = await loaded.future.timeout(_timeout);
    final ok = await controller.evaluateJavascript(
        source: '(function(){var require;\n$lib\n'
            'require = function(n){ return lib.lib[n]; };\n$core\n'
            'window.jsc = jsc.default || jsc;\n})();\ntypeof window.jsc');
    if (ok != 'function') {
      throw StateError('ejs を読み込めませんでした: $ok');
    }
    return controller;
  }

  @override
  Future<String> executeJavaScript(String jsCode) async {
    final controller = await _controller();
    final sw = Stopwatch()..start();
    final result =
        await controller.evaluateJavascript(source: jsCode).timeout(_timeout);
    debugPrint('[JsSolver] ${sw.elapsedMilliseconds}ms');
    if (result is! String) {
      throw StateError('暗号を解けませんでした: $result');
    }
    return result;
  }

  /// アプリの間ずっと 1 つを使い回すので、YoutubeExplode を閉じても止めない
  @override
  void dispose() {}
}
