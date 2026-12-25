import 'dart:async';
import 'dart:math' as math;

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/app_navigation.dart';
import 'core/l10n.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/channel_fill_provider.dart';
import 'providers/data_provider.dart';
import 'providers/language_provider.dart';
import 'providers/perf_overlay_provider.dart';
import 'providers/mini_player_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/thumbnail_queue_provider.dart';
import 'screens/list_screen.dart';
import 'screens/player_screen.dart';
import 'services/share_service.dart';
import 'services/shared_edge_service.dart';
import 'services/update_service.dart';
import 'widgets/mini_player.dart';
import 'core/ui/app_snack_bar.dart';
import 'providers/player_provider.dart';
import 'widgets/perf_overlay.dart';
import 'widgets/player/player_status_views.dart';
import 'widgets/share_import_dialog.dart';
import 'widgets/thumbnail_queue_bar.dart';
import 'services/playback/av_sync_log.dart';
import 'services/playback/pip_bridge.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeProvider);
    final showPerfOverlay = ref.watch(perfOverlayProvider);
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'U2B Loop',
      theme: isDark ? AppTheme.dark : AppTheme.light,
      home: const _Home(),
      debugShowCheckedModeBanner: false,
      locale: ref.watch(languageProvider).locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (locales, _) => L10n.resolve(locales),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // 画面の外（通知・エラー文・サービス）で使う言葉も、表示中の言語にそろえる
        final locale = Localizations.localeOf(context);
        PipBridge.setLanguage(locale.languageCode);
        if (L10n.use(locale)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) L10n.rebuildAll(context);
          });
        }
        // PiP中はActivityの内容がそのまま縮小されて映るので、
        // どの画面にいてもルートで映像だけに差し替える。
        // 画面側で切り替えると、一覧画面などからPiPに入ったときに
        // その画面がそのままPiPに映ってしまう。
        // onPiPChanged が届く前でもウィンドウサイズで検知する（端末により遅れる）。
        final inPiP = ref.watch(pipModeProvider) ||
            MediaQuery.sizeOf(context).shortestSide < 250;
        if (inPiP) {
          // Navigator は Offstage で生かしたまま隠す。
          // ここで child を外すと全ルートが破棄され、PlayerScreen の dispose が
          // 走ってプレイヤーごと止まってしまう。
          // ミニプレイヤーバーは映像ウィジェットを持つので、この間は積まない
          // （media_kit の Video を同時に2つ出すとコントローラを取り合う）。
          return Stack(
            children: [
              Offstage(offstage: true, child: child!),
              PiPVideoView(
                  hideVideo: ref.watch(videoHiddenProvider), loading: false),
            ],
          );
        }
        // ミニプレイヤーは画面の下に浮かせる。出ている間は下の画面の MediaQuery の
        // 下インセットにその高さを足して、一覧の末尾や FAB が隠れないようにする
        final miniActive =
            ref.watch(miniPlayerProvider.select((s) => s.active));
        final mq = MediaQuery.of(context);
        final fetching = ref.watch(
            thumbnailQueueProvider.select((s) => s?.running ?? false));
        return ValueListenableBuilder<bool>(
          valueListenable: playerScreenShown,
          builder: (context, onPlayer, _) {
            // 取得中の帯はミニプレイヤーの上。再生画面では操作の上に被せない
            final showBar = fetching && !onPlayer;
            final miniExtra = miniActive ? MiniPlayerBar.reservedHeight : 0.0;
            final barBottom =
                miniActive ? miniExtra : ThumbnailQueueBar.margin;
            final extra = showBar
                ? barBottom +
                    ThumbnailQueueBar.height +
                    ThumbnailQueueBar.margin
                : miniExtra;
            return Stack(
              children: [
                MediaQuery(
                  data: mq.copyWith(
                    // キーボードが出ている間、ミニプレイヤーはその下に隠れる。
                    // その分まで空けるとダイアログが縮んで中身が切れる
                    padding: mq.padding.copyWith(
                        bottom: math.max(
                            0,
                            mq.viewPadding.bottom +
                                extra -
                                mq.viewInsets.bottom)),
                    viewPadding: mq.viewPadding
                        .copyWith(bottom: mq.viewPadding.bottom + extra),
                  ),
                  child: child!,
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MiniPlayerBar(
                    playerScreen: (r) => PlayerScreen(
                      item: r.item,
                      playlistItems: r.playlistItems,
                      initialIndex: r.initialIndex,
                      regionSelections: r.regionSelections,
                      disabledItemIds: r.disabledItemIds,
                      playlistName: r.playlistName,
                      playlistId: r.playlistId,
                    ),
                  ),
                ),
                if (showBar)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: mq.viewPadding.bottom + barBottom,
                    child: const ThumbnailQueueBar(),
                  ),
                // 通知はどの画面でもミニプレイヤーのすぐ上（キーボードが出ていればその上）
                AppToastHost(
                  bottom: (mq.viewInsets.bottom > mq.viewPadding.bottom
                          ? mq.viewInsets.bottom
                          : mq.viewPadding.bottom) +
                      extra,
                ),
                // 計測の表示はいちばん上に重ねる。ミニプレイヤーを隠さないよう、出ていればその上
                if (showPerfOverlay)
                  PerfOverlay(
                      bottom: mq.viewPadding.bottom + extra + AppSpacing.xs),
              ],
            );
          },
        );
      },
    );
  }
}

class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> with WidgetsBindingObserver {
  late final AppLinks _appLinks;
  StreamSubscription? _linkSub;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 起動時にautoPiPを無効化（安全策）
      PipBridge.setAutoPiP(enabled: false);
      UpdateService.checkForUpdate(context);
      _initDeepLinks();
      unawaited(SharedEdgeService.scanLibrary(ref.read(loopItemsProvider.notifier)));
      unawaited(ref.read(thumbnailQueueProvider.notifier).restoreOnLaunch());
      unawaited(ref.read(loopItemsProvider.notifier).renamePlaceholders());
      unawaited(ref.read(channelFillProvider.notifier).start());
    });
  }

  void _initDeepLinks() {
    // 起動時のリンクも、購読した直後にこのストリームへ 1 回流れてくる（app_links 6 以降）。
    // getInitialLink も読むと、同じリンクで受信の画面が 2 枚重なる
    _linkSub = _appLinks.uriLinkStream.listen(_handleUri, onError: (_) {});
  }

  void _handleUri(Uri uri) {
    if (!mounted) return;
    final data = ShareService.decode(uri.toString());
    if (data == null) {
      AppToast.instance.show(AppSnackBar.info(context.l10n.invalidShareUrl));
      return;
    }
    showShareImportDialog(context, ref, data);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AvSyncLog.note('画面 ${state.name}');
    if (state == AppLifecycleState.inactive) {
      // バックグラウンド移行前: PlayerScreenもミニプレイヤーも非アクティブならPiP無効化
      if (playerScreenActive) return; // PlayerScreen表示中は触らない
      final miniState = ref.read(miniPlayerProvider);
      if (!miniState.active || miniState.item == null) {
        PipBridge.setAutoPiP(enabled: false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const ListScreen();
}
