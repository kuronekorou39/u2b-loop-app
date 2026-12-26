import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/l10n.dart';
import '../../core/native_channels.dart';
import '../../models/loop_item.dart';

/// PiP ウィンドウ・通知のボタンから届く操作
enum PipAction {
  playPause,
  next,
  prev;

  static PipAction? parse(Object? raw) => switch (raw) {
        'playPause' => PipAction.playPause,
        'next' => PipAction.next,
        'prev' => PipAction.prev,
        _ => null,
      };
}

/// ネイティブから届く呼び出しの受け口。使わないものは省略できる
class PipHandlers {
  const PipHandlers({
    this.onPiPChanged,
    this.onAction,
    this.onAudioDeviceChanged,
    this.onAudioNoisy,
    this.getPlayState,
  });

  /// PiP に入った / 出た
  final void Function(bool inPiP)? onPiPChanged;

  /// PiP・通知のボタン
  final Future<void> Function(PipAction action)? onAction;

  /// 出力先が変わった（'speaker' / 'headphone' / 'bluetooth' など）
  final void Function(String device)? onAudioDeviceChanged;

  /// ヘッドホン抜き・Bluetooth 切断（鳴らし続けないよう止める）
  final Future<void> Function()? onAudioNoisy;

  /// ネイティブが「いま再生中か」を聞いてくる
  final bool Function()? getPlayState;
}

/// ネイティブ（MainActivity.kt / PlaybackService.kt / AppDelegate.swift）の PiP・バックグラウンド再生通知との橋渡し。
///
/// 送る側は static、受ける側は [listen] に [PipHandlers] を渡す。
/// メソッド名と引数のキーはネイティブと一字一句一致している必要があるので、
/// ここ以外に文字列を書かないこと。送信は失敗しても握りつぶす（PiP 非対応端末・iOS）。
/// [enterPiP] だけは失敗を呼び出し側に伝える（入れなかったことを人に見せるため）
class PipBridge {
  PipBridge._();

  static MethodChannel get _channel => NativeChannels.pip;

  /// 画面を離れたときに自動で PiP に入るか。[item] のサムネを PiP の絵に使う
  static Future<void> setAutoPiP({
    required bool enabled,
    bool isPlaylist = false,
    LoopItem? item,
  }) =>
      _send('setAutoPiP', {
        'enabled': enabled,
        if (enabled) 'isPlaylist': isPlaylist,
        if (enabled) 'thumbnailUrl': item?.thumbnailUrl,
        if (enabled) 'thumbnailPath': item?.thumbnailPath,
      });

  /// iOS: PiP の小窓に流す映像の出どころ（いま鳴っているプレイヤーの映像のテクスチャ番号）。
  /// [quarterTurns] は時計回りに何回 90 度回して出すか
  static Future<void> setVideoTexture(int textureId,
          {required int quarterTurns}) =>
      _send('setPiPVideoTexture',
          {'textureId': textureId, 'quarterTurns': quarterTurns});

  /// iOS: 「動画」をオフにしている間は、PiP の小窓に映像もサムネも流さない（黒いまま）
  static Future<void> setVideoHidden(bool hidden) =>
      _send('setPiPVideoHidden', {'hidden': hidden});

  /// iOS: 再生画面の動画の位置と大きさ（論理座標）。PiP に入るとき・戻るとき、ここから縮む・ここへ戻る
  static Future<void> setSourceRect(Rect rect) => _send('setPiPSourceRect', {
        'x': rect.left,
        'y': rect.top,
        'width': rect.width,
        'height': rect.height,
      });

  /// PiP ウィンドウの再生/一時停止ボタンの見た目を合わせる
  static Future<void> updatePlayState(bool playing) =>
      _send('updatePiPPlayState', {'playing': playing});

  /// 通知の曲名と再生状態。ネイティブはタイトル未指定だと「再生中」に上書きするので
  /// 曲名は毎回渡す
  static Future<void> updatePlaybackService({
    required String title,
    required bool playing,
    String? thumbnailPath,
  }) =>
      _send('updatePlaybackService', {
        'title': title,
        'playing': playing,
        'thumbnailPath': thumbnailPath,
      });

  /// PiP と通知の両方に再生状態を伝える
  static Future<void> notifyPlayState({required bool playing, LoopItem? item}) =>
      Future.wait([
        updatePlayState(playing),
        updatePlaybackService(
          title: item?.title ?? L10n.current.playingNow,
          playing: playing,
          thumbnailPath: item?.thumbnailPath,
        ),
      ]).then((_) {});

  /// バックグラウンド再生のフォアグラウンドサービスを始める（通知が出る）
  static Future<void> startPlaybackService(LoopItem item) =>
      _send('startPlaybackService', {
        'title': item.title,
        'thumbnailPath': item.thumbnailPath,
      });

  /// 通知・PiP のボタン・書き出しのエラー文の言葉を、表示中の言語（'ja' / 'en'）に合わせる。
  /// 同じ言語なら送らない
  static Future<void> setLanguage(String code) async {
    if (_language == code) return;
    _language = code;
    await _send('setLanguage', {'language': code});
  }

  static String? _language;

  static Future<void> stopPlaybackService() => _send('stopPlaybackService');

  /// いま PiP に入る。入れなければ false か例外（端末が非対応・設定でオフ）。
  /// iOS ではすでに小窓が出ていれば閉じる（true）
  static Future<bool> enterPiP(LoopItem item) async =>
      await _channel.invokeMethod<bool>('enterPiP', {
        'thumbnailUrl': item.thumbnailUrl,
        'thumbnailPath': item.thumbnailPath,
      }) ??
      false;

  /// ネイティブからの呼び出しを受ける。前のハンドラは置き換わる
  static void listen(PipHandlers handlers) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPiPChanged':
          // 映像だけの画面に切り替えるのは、アプリの画面がそのまま小窓に映る Android の都合。
          // iOS の小窓は別物なので、アプリの画面はそのままにする
          if (!Platform.isIOS) {
            handlers.onPiPChanged?.call(call.arguments as bool);
          }
        case 'onPiPAction':
          final action = PipAction.parse(call.arguments);
          if (action != null) await handlers.onAction?.call(action);
        case 'onAudioDeviceChanged':
          handlers.onAudioDeviceChanged
              ?.call(call.arguments as String? ?? 'speaker');
        case 'onAudioNoisy':
          await handlers.onAudioNoisy?.call();
        case 'getPlayState':
          return handlers.getPlayState?.call() ?? false;
      }
      return null;
    });
  }

  static void stopListening() => _channel.setMethodCallHandler(null);

  static Future<void> _send(String method, [Map<String, Object?>? args]) async {
    try {
      await _channel.invokeMethod(method, args);
    } catch (e) {
      debugPrint('[PipBridge] $method に失敗: $e');
    }
  }
}
