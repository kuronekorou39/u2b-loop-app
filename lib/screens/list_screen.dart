import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/constants.dart';
import '../core/storage/app_boxes.dart';
import '../core/theme/app_theme.dart';
import '../core/ui/app_dialogs.dart';
import '../core/ui/app_sheets.dart';
import '../core/ui/app_snack_bar.dart';
import '../core/utils/channel_name.dart';
import '../core/utils/dormancy.dart';
import '../core/utils/item_filter.dart';
import '../core/utils/item_groups.dart';
import '../models/loop_item.dart';
import '../models/playlist.dart';
import '../models/tag.dart';
import '../providers/channel_fill_provider.dart';
import '../providers/data_provider.dart';
import '../providers/mini_player_provider.dart';
import '../providers/player_provider.dart';
import '../services/playback/pip_bridge.dart';
import '../widgets/bulk_tag_sheet.dart';
import '../widgets/empty_hint.dart';
import '../widgets/glass_controls.dart';
import '../widgets/glass_panel.dart';
import '../widgets/glass_scaffold.dart';
import '../widgets/reorder_handle.dart';
import 'detail_screen.dart';
import 'home/add_to_playlist_sheet.dart';
import 'home/item_views.dart';
import 'home/playlist_tab.dart';
import 'home/tag_filter_bar.dart';
import 'home/tag_manager_tab.dart';
import 'home/youtube_import_flow.dart';
import 'settings_screen.dart';

/// ホーム。3 つのタブ（タグ / 曲 / プレイリスト）と、曲タブの検索・絞り込み・並び替え。
/// 「表示」（リスト / グリッド）と「複数選択」はどのタブにもある（選べるものはタブごと:
/// タグは検索・色変更・削除、曲はプレイリスト追加・タグ・削除、プレイリストは複製と削除）。
/// 曲とプレイリストは長押しで選択に入り、タグはタップで選ぶ（長押しは並べ替え）。
/// 外して 0 件になったら選択は終わる。
///
/// 中身はタブごとに分かれている: タグ [TagManagerTab]、プレイリスト [PlaylistTab]、
/// 曲の一覧 [ItemCollectionView]、取り込み [YouTubeImportFlow]、
/// 絞り込みの計算 [ItemFilter]。ここに残るのはタブ・選択・検索の状態と見出し。
///
/// 見出し（ロゴの行・タブ・曲タブの検索とタグ）は一覧を下へ送ると上へ抜けて隠れ、
/// 戻すと出てくる（横画面だと見出しだけで一覧が 1 行しか見えなかった）。
/// 一覧は見出しの分だけ広がり、指の下の中身は動かさない（[_onScroll]）
class ListScreen extends ConsumerStatefulWidget {
  const ListScreen({super.key});

  @override
  ConsumerState<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends ConsumerState<ListScreen>
    with TickerProviderStateMixin {
  static const _tabTags = 0;
  static const _tabItems = 1;
  static const _tabPlaylists = 2;
  // 2 = プレイリスト（switch の既定）

  late final TabController _tabController;
  int get _tab => _tabController.index;

  // 表示モード（タブごと）。次に開いたときも同じ表示にする
  ItemViewMode _itemViewMode = ItemViewMode.fromName(
      AppBoxes.settings.get(SettingsKeys.homeItemView) as String?);
  TagViewMode _tagViewMode = TagViewMode.fromName(
      AppBoxes.settings.get(SettingsKeys.homeTagView) as String?,
      legacyGrid: AppBoxes.settings
          .get(SettingsKeys.homeTagGrid, defaultValue: false) as bool);
  /// 曲をチャンネルごとにまとめるか（次に開いたときも同じ）と、開いているまとまり
  bool _groupByChannel = AppBoxes.settings
      .get(SettingsKeys.homeGroupByChannel, defaultValue: false) as bool;
  final _openGroups = <String>{};
  bool _playlistGrid = AppBoxes.settings
      .get(SettingsKeys.homePlaylistGrid, defaultValue: false) as bool;

  /// 並べ替えモードにしているタブ（タグ・プレイリスト。null = オフ）。
  /// 見出しのボタンでオンオフし、タブを離れたら切る
  int? _reorderingTab;

  void _toggleReordering() {
    setState(() {
      _reorderingTab = _reorderingTab == _tab ? null : _tab;
      // 選択とは同時に使わない
      _selectMode = false;
      _selectedIds.clear();
    });
  }

  void _setItemViewMode(ItemViewMode mode) {
    setState(() => _itemViewMode = mode);
    AppBoxes.settings.put(SettingsKeys.homeItemView, mode.name);
  }

  void _toggleGroupByChannel() {
    setState(() => _groupByChannel = !_groupByChannel);
    AppBoxes.settings.put(SettingsKeys.homeGroupByChannel, _groupByChannel);
  }

  void _setTagViewMode(TagViewMode mode) {
    setState(() => _tagViewMode = mode);
    AppBoxes.settings.put(SettingsKeys.homeTagView, mode.name);
  }

  void _togglePlaylistGrid() {
    setState(() => _playlistGrid = !_playlistGrid);
    AppBoxes.settings.put(SettingsKeys.homePlaylistGrid, _playlistGrid);
  }

  // 複数選択（いま開いているタブのもの。タブを移ると解除）
  final Set<String> _selectedIds = {};

  /// 選択に入ったまま全部外したとき（まだ何も選んでいなくても選択中として扱う）
  bool _selectMode = false;
  bool get _isSelecting => _selectMode || _selectedIds.isNotEmpty;

  String _searchQuery = '';

  /// 縦画面で検索とタグの絞り込みの行を出しているか（既定は隠す。出すと曲タブだけ
  /// 一覧が下がり、タブを移るたびに高さがずれて見えた）
  bool _searchOpen = false;
  ItemSortField _sortField = ItemSortField.updated;
  bool _sortDescending = true;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode(skipTraversal: true);

  // --- 見出しの出し入れ ---

  /// 見出しの隠れている高さ（0 = 全部見えている、[_headerExtent] = 全部隠れた）
  double _headerHidden = 0;

  /// 隠れる部分（ロゴの行から下）の本来の高さ。描画後に測る
  double _headerExtent = 0;
  final _headerKey = GlobalKey();

  /// 指を離したとき途中なら、近い方（出す / 隠す）へ寄せる
  late final AnimationController _headerSnap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 180))
    ..addListener(() => setState(() => _headerHidden = _headerSnapTween
        .transform(Curves.easeOutCubic.transform(_headerSnap.value))));
  Tween<double> _headerSnapTween = Tween(begin: 0, end: 0);

  void _animateHeaderTo(double hidden) {
    _headerSnap.stop();
    if ((hidden - _headerHidden).abs() < 0.5) {
      if (hidden != _headerHidden) setState(() => _headerHidden = hidden);
      return;
    }
    _headerSnapTween = Tween(begin: _headerHidden, end: hidden);
    _headerSnap.forward(from: 0);
  }

  /// 一覧のスクロールに合わせて見出しを出し入れする。下へ送ると隠れ、戻すと出る
  /// （一番上でさらに引いても出る）。指で動かしている間は、見出しが縮んだ / 伸びた分だけ
  /// 一覧の位置を直し、中身が指から離れないようにする
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final extent = _headerExtent;
    if (extent <= 0) return false;
    if (n is ScrollStartNotification) {
      _headerSnap.stop();
    } else if (n is ScrollUpdateNotification) {
      final delta = _deltaWithoutBounce(n);
      final ctx = n.context;
      final position = n.dragDetails == null || ctx == null
          ? null
          : Scrollable.maybeOf(ctx)?.position;
      if (delta > 0 && _headerHidden < extent) {
        final c = math.min(delta, extent - _headerHidden);
        setState(() => _headerHidden += c);
        position?.correctPixels(position.pixels - c);
      } else if (delta < 0 && _headerHidden > 0) {
        final c = math.min(-delta, _headerHidden);
        setState(() => _headerHidden -= c);
        position?.correctPixels(position.pixels + c);
      }
    } else if (n is OverscrollNotification &&
        n.overscroll < 0 &&
        _headerHidden > 0) {
      setState(() =>
          _headerHidden = math.max(0, _headerHidden + n.overscroll));
    } else if (n is ScrollEndNotification) {
      if (_headerHidden > 0 && _headerHidden < extent) {
        final hide = _headerHidden > extent / 2 &&
            n.metrics.pixels > n.metrics.minScrollExtent;
        _animateHeaderTo(hide ? extent : 0);
      }
    }
    return false;
  }

  /// 端で引きすぎた一覧が跳ね返る分（iOS）を除いた移動量。跳ね返りを数えると、
  /// 一番上へ勢いよく戻したときに見出しが隠れたままになる。一番上でさらに引く分は残す
  static double _deltaWithoutBounce(ScrollUpdateNotification n) {
    final delta = n.scrollDelta ?? 0;
    final to = n.metrics.pixels;
    final from = to - delta;
    return delta > 0
        ? math.max(0, to - math.max(from, n.metrics.minScrollExtent))
        : math.min(0, to - math.min(from, n.metrics.maxScrollExtent));
  }

  /// 見出しの本来の高さを測る（タブで中身が変わる）
  void _measureHeader() {
    final h = _headerKey.currentContext?.size?.height;
    if (h == null || (h - _headerExtent).abs() < 0.5) return;
    setState(() {
      _headerExtent = h;
      _headerHidden = _headerHidden.clamp(0.0, h);
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 3, vsync: this, initialIndex: _tabItems);
    _tabController.addListener(() {
      // 選択はタブごとなので、移ったら解除（選択中はスワイプできないが、戻るで解除し
      // 忘れた場合などの保険）
      if (_tabController.indexIsChanging && _isSelecting) {
        _selectMode = false;
        _selectedIds.clear();
      }
      if (_tabController.index != _reorderingTab) _reorderingTab = null;
      // 曲タブを離れるとき、検索語もタグの絞り込みも無ければ検索の行は閉じる
      // （使っていない行を、戻ってきたときに出したままにしない）
      if (_tabController.index != _tabItems &&
          _searchOpen &&
          _searchQuery.isEmpty &&
          ref.read(tagFilterProvider).isEmpty) {
        _searchOpen = false;
        _searchFocusNode.unfocus();
      }
      // タブを移ったら見出しは出す（隠れたままだとタブが押せない）
      if (_headerHidden > 0) _animateHeaderTo(0);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _headerSnap.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // --- アイテム操作 ---

  /// 曲を開く。[anchor] はタップした行・カード（取得に失敗した曲はそこにメニュー）
  void _openDetail(LoopItem item, BuildContext anchor) {
    if (_isSelecting) {
      _toggleSelectId(item.id);
      return;
    }
    if (item.isFetching) {
      AppToast.instance.show(
        AppSnackBar.info(context.l10n.stillFetching),
      );
      return;
    }
    if (item.hasError) {
      _showItemMenu(item, anchor);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(itemId: item.id)),
    );
  }

  /// 曲の行の ⋮ と、取得に失敗した曲のタップから。行・カードの脇に出す
  /// （見出しは行が開けなかったときの下のシートだけ）
  void _showItemMenu(LoopItem item, BuildContext anchor) {
    AppSheets.actions(
      context,
      anchor: anchor,
      title: item.title,
      subtitle: item.hasError ? context.l10n.infoFailed : null,
      actions: [
        if (item.hasError)
          SheetAction(
            icon: Icons.refresh,
            label: context.l10n.retry,
            onTap: () => ref.read(loopItemsProvider.notifier).retryFetch(item),
          ),
        SheetAction(
          icon: Icons.delete_outline,
          label: context.l10n.delete,
          destructive: true,
          onTap: () => _deleteItem(item),
        ),
      ],
    );
  }

  Future<void> _deleteItem(LoopItem item) async {
    final confirmed = await AppDialogs.confirmDelete(context,
        message: context.l10n.deleteTitleConfirm(item.title));
    if (confirmed) {
      ref.read(loopItemsProvider.notifier).delete(item.id);
    }
  }

  // --- 複数選択（タブ共通） ---

  /// 選択の切り替え。外して 0 件になったら選択をやめる
  void _toggleSelectId(String id) {
    setState(() {
      if (!_selectedIds.remove(id)) {
        _selectedIds.add(id);
      } else if (_selectedIds.isEmpty) {
        _selectMode = false;
      }
    });
  }

  /// 選んだタグで曲を絞り込む（曲タブへ移る）。いまの絞り込みは消さずに「含む」として足す
  void _searchBySelectedTags() {
    final ids = ref
        .read(tagsProvider)
        .where((t) => _selectedIds.contains(t.id))
        .map((t) => t.id)
        .toList();
    ref.read(tagFilterProvider.notifier).update(
        (s) => {...s, for (final id in ids) id: true});
    _clearSelection();
    // 絞り込んでいると分かるよう、タグの行を出す（検索欄にはフォーカスしない）
    setState(() => _searchOpen = true);
    _tabController.animateTo(_tabItems);
  }

  void _startSelectId(String id) {
    setState(() {
      _selectMode = true;
      _selectedIds.add(id);
    });
  }

  // --- チャンネルごとのまとまり ---

  void _toggleGroup(ItemGroup group) => setState(() {
        if (!_openGroups.remove(group.key)) _openGroups.add(group.key);
      });

  /// まとまりの曲をまとめて選ぶ（全部選んであれば外す）
  void _selectGroup(ItemGroup group) {
    final ids = group.items.map((i) => i.id);
    setState(() {
      if (_selectedIds.containsAll(ids)) {
        _selectedIds.removeAll(ids);
        if (_selectedIds.isEmpty) _selectMode = false;
      } else {
        _selectMode = true;
        _selectedIds.addAll(ids);
      }
    });
  }

  void _showGroupMenu(ItemGroup group, BuildContext anchor) {
    // 絞り込みで隠れている曲の名前もそろえて変える
    final members = [
      for (final i in ref.read(loopItemsProvider))
        if (ItemGroups.keyOf(i) == group.key) i,
    ];
    final notifier = ref.read(loopItemsProvider.notifier);
    AppSheets.actions(
      context,
      anchor: anchor,
      title: group.name!,
      actions: [
        SheetAction(
          icon: Icons.select_all,
          label: context.l10n.selectAll,
          onTap: () => _selectGroup(group),
        ),
        SheetAction(
          icon: Icons.edit,
          label: context.l10n.rename,
          onTap: () async {
            final name = await AppDialogs.prompt(context,
                title: context.l10n.channelName,
                initialValue: group.name!,
                maxLength: AppLimits.titleMaxLength);
            if (name == null || name == group.name) return;
            await notifier.setChannel(members.map((i) => i.id), name);
            _keepGroupOpen(group.key, ChannelName.key(name));
          },
        ),
        if (members.any((i) => i.customChannel != null && i.channelName != null))
          SheetAction(
            icon: Icons.undo,
            label: context.l10n.channelRestoreName,
            onTap: () => notifier.setChannel(members.map((i) => i.id), null),
          ),
      ],
    );
  }

  /// 名前を変えて別のまとまりになっても、開いていたなら開いたままにする
  void _keepGroupOpen(String from, String to) {
    if (!mounted || !_openGroups.remove(from)) return;
    setState(() => _openGroups.add(to));
  }

  void _selectAll(Iterable<String> ids) {
    setState(() => _selectedIds.addAll(ids));
  }

  void _clearSelection() {
    setState(() {
      _selectMode = false;
      _selectedIds.clear();
    });
  }

  Future<void> _deleteSelectedItems() async {
    final count = _selectedIds.length;
    final confirmed = await AppDialogs.confirmDelete(context,
        message: context.l10n.deleteSelectedConfirm(count));
    if (!confirmed) return;
    final ids = Set<String>.from(_selectedIds);
    _clearSelection();
    for (final id in ids) {
      await ref.read(loopItemsProvider.notifier).delete(id);
    }
  }

  void _showBulkTagSheet() {
    _searchFocusNode.unfocus();
    BulkTagSheet.show(context, ref, _selectedIds.toList())
        .then((_) => _searchFocusNode.unfocus());
  }

  void _showAddToPlaylistSheet() {
    _searchFocusNode.unfocus();
    showAddItemsToPlaylistSheet(
      context,
      ref,
      itemIds: _selectedIds.toList(),
      onAdded: _clearSelection,
    );
  }

  // === Build ===

  @override
  Widget build(BuildContext context) {
    final allItems = ref.watch(loopItemsProvider);
    final tags = ref.watch(tagsProvider);
    final playlists = ref.watch(playlistsProvider);
    final filterTagIds = ref.watch(tagFilterProvider);

    final items = ItemFilter.apply(allItems,
        tagFilter: filterTagIds,
        cachedVideoIds: filterTagIds.containsKey(ItemFilter.offlineId)
            ? ref.watch(cachedVideoIdsProvider).valueOrNull ?? const {}
            : const {},
        query: _searchQuery,
        sort: _sortField,
        descending: _sortDescending);

    // いまのタブで選べるものの ID（「全選択」に使う）
    final selectableIds = switch (_tab) {
      _tabTags => tags.map((t) => t.id),
      _tabItems => items.map((i) => i.id),
      _ => playlists.map((p) => p.id),
    };

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final theme = Theme.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureHeader();
    });
    final extent = _headerExtent;
    // 隠れる部分: ロゴの行・タブ（選択中は操作バー）・曲タブの検索とタグ。
    // 横画面は高さが足りないので、ロゴ・タブ・検索・ボタンを 1 行にまとめる
    // 並べ替えモードの間は、一覧のまわり（ロゴ・タブ）を暗くして触れなくし、使わないボタンは隠す。
    // タブも押せない（抜けるのは ⇅ か戻るキー）
    final reordering = _reorderingTab != null;
    final tabsOrSelection = SizedBox(
      // 選択に入っても下の一覧が動かないよう、高さを揃える
      height: _topBarHeight,
      child: _isSelecting
          ? _buildSelectionBar(selectableIds)
          : ReorderDim(
              reordering: reordering,
              child: GlassSegmentedTabs(
                controller: _tabController,
                labels: [context.l10n.tags, context.l10n.songs, context.l10n.playlists],
              ),
            ),
    );
    final logo = ReorderDim(
      reordering: reordering,
      child: Image.asset(
        'assets/images/logo.png',
        height: landscape ? 22 : 30,
        fit: BoxFit.contain,
      ),
    );
    final collapsible = Column(
      key: _headerKey,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (landscape) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xl),
            child: Row(
              children: [
                logo,
                const SizedBox(width: AppSpacing.xl),
                if (_isSelecting)
                  Expanded(child: tabsOrSelection)
                else ...[
                  SizedBox(width: _landscapeTabsWidth, child: tabsOrSelection),
                  const SizedBox(width: AppSpacing.md),
                  if (_tab == _tabItems)
                    Expanded(child: _buildSearchRow(inline: true, tags: tags))
                  else
                    const Spacer(),
                ],
                ..._buildAppBarActions(),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else ...[
          AppBar(
            primary: false,
            automaticallyImplyLeading: false,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: logo,
            actions: _buildAppBarActions(),
          ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: tabsOrSelection,
          ),
          const SizedBox(height: AppSpacing.md),
          // 検索とタグの絞り込み（見出しの検索ボタンで出す）
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _tab == _tabItems && _searchOpen
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSearchRow(),
                      // タグがあるあいだは常に出す（選ぶたびに一覧が下がらないように）
                      if (tags.isNotEmpty)
                        SelectedTagBar(
                            tags: tags, onClosed: _searchFocusNode.unfocus),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
    return PopScope(
      canPop: !_isSelecting &&
          _reorderingTab == null &&
          !ref.watch(miniPlayerProvider.select((s) => s.active)),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isSelecting) {
          _clearSelection();
        } else if (_reorderingTab != null) {
          setState(() => _reorderingTab = null);
        } else {
          _leaveWhilePlaying();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: theme.brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: GlassScaffold(
          showAppBar: false,
          body: SafeArea(
            top: false,
            bottom: false,
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.translucent,
              child: Column(
                children: [
                  // 状態バーの分は隠さない
                  SizedBox(height: MediaQuery.paddingOf(context).top),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: extent <= 0
                          ? 1
                          : (1 - _headerHidden / extent).clamp(0.0, 1.0),
                      child: collapsible,
                    ),
                  ),
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: TabBarView(
                        controller: _tabController,
                        // 選択中・並べ替えモード中は横に払ってもタブを移らない
                        physics: _isSelecting || reordering
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        children: [
                          TagManagerTab(
                            viewMode: _tagViewMode,
                            selecting: _isSelecting,
                            selectedIds: _selectedIds,
                            onToggleSelect: (t) => _toggleSelectId(t.id),
                            reordering: _reorderingTab == _tabTags,
                          ),
                          _buildItemsTab(items, filterTagIds),
                          PlaylistTab(
                            grid: _playlistGrid,
                            selecting: _isSelecting,
                            selectedIds: _selectedIds,
                            reordering: _reorderingTab == _tabPlaylists,
                            onToggleSelect: (p) => _toggleSelectId(p.id),
                            onLongPress: (p) => _startSelectId(p.id),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // キーボードが出ている間は FAB を出さない。出したままだとキーボードの上に
          // 逃げ、閉じるときは先に定位置へ飛んでキーボードの裏に隠れ、キーボードが
          // 下がりきってから下から現れる、という動きに見える
          floatingActionButton:
              // 選択中・並べ替えモード中は出さない
              _isSelecting || keyboardOpen || _reorderingTab != null
                  ? null
                  : ToastObstacle(child: _buildFab()),
        ),
      ),
    );
  }

  /// ミニプレイヤーが出ているホームで「戻る」: 鳴っていれば PiP で続ける。
  /// 止まっている・PiP に入れないならアプリを閉じる
  Future<void> _leaveWhilePlaying() async {
    final item = ref.read(miniPlayerProvider).item;
    final playing = ref.read(playerProvider).state.playing;
    if (playing && item != null) {
      try {
        await PipBridge.updatePlayState(true);
        if (await PipBridge.enterPiP(item)) return;
      } catch (e) {
        debugPrint('[ListScreen] PiP に入れない: $e');
      }
    }
    await SystemNavigator.pop();
  }

  Widget _buildFab() {
    return switch (_tab) {
      _tabTags => GreenButton(
          icon: Icons.new_label,
          size: 56,
          tooltip: context.l10n.createTag,
          onPressed: () => TagManagerTab.createTag(context, ref),
        ),
      _tabItems => GreenButton(
          icon: Icons.add,
          size: 56,
          tooltip: context.l10n.add,
          onPressed: () =>
              YouTubeImportFlow(context: context, ref: ref).showAddDialog(),
        ),
      _ => GreenButton(
          icon: Icons.playlist_add,
          size: 56,
          tooltip: context.l10n.createPlaylist,
          onPressed: () => PlaylistTab.createPlaylist(context, ref),
        ),
    };
  }

  /// 曲タブの一覧（検索・絞り込み・並び替えの行は見出しの中 [_buildSearchRow]）
  Widget _buildItemsTab(List<LoopItem> items, Map<String, bool> filterTagIds) {
    final allTags = ref.watch(tagsProvider);
    // 検索中は 1 曲を探しているので、まとめずにそのまま並べる
    final grouped = _groupByChannel && _searchQuery.trim().isEmpty;
    final filling = grouped ? ref.watch(channelFillProvider) : null;
    final now = DateTime.now();
    final trackingSince = AppBoxes.playTrackingSince;
    return items.isEmpty
              ? EmptyHint(
                  icon: Icons.music_note_outlined,
                  title: filterTagIds.isNotEmpty
                      ? context.l10n.noMatch
                      : context.l10n.noData,
                  subtitle: filterTagIds.isNotEmpty
                      ? context.l10n.changeFilter
                      : context.l10n.plusToAdd,
                )
              : ItemCollectionView(
                  items: items,
                  tags: allTags,
                  viewMode: _itemViewMode,
                  selectedIds: _selectedIds,
                  selecting: _isSelecting,
                  onOpen: _openDetail,
                  onLongPress: (item) => _startSelectId(item.id),
                  onToggleSelect: (item) => _toggleSelectId(item.id),
                  onMenu: _showItemMenu,
                  isFaded: (item) => Dormancy.isDormant(item,
                      now: now, trackingSince: trackingSince),
                  groups: grouped
                      ? ItemGroups.byChannel(items,
                          allItems: ref.watch(loopItemsProvider),
                          sort: _sortField,
                          descending: _sortDescending)
                      : null,
                  openGroups: _openGroups,
                  groupNote: filling == null
                      ? null
                      : context.l10n.channelFilling(filling.done, filling.total),
                  onToggleGroup: _toggleGroup,
                  onSelectGroup: _selectGroup,
                  onGroupMenu: _showGroupMenu,
                );
  }

  /// 横画面の 1 行の見出しで、タブに使う幅
  static const _landscapeTabsWidth = 340.0;

  /// 曲タブの検索の行（見出しの中。一覧と一緒に上へ抜ける）。
  /// [inline] は横画面の 1 行に入れるとき（外の余白なし。タグの絞り込みと並び替えも
  /// この行に入れる。縦は下の [SelectedTagBar] の行、並び替えは見出しのボタン）
  Widget _buildSearchRow({bool inline = false, List<Tag> tags = const []}) {
    return Padding(
          padding: inline
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, 0),
          child: Row(
            children: [
              Expanded(
                child: GlassSearchField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: (v) {
                    setState(() => _searchQuery = v);
                  },
                  onClear: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
              ),
              if (inline && tags.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.md),
                TagFilterButton(
                    tags: tags, onClosed: _searchFocusNode.unfocus),
              ],
              if (inline) ...[
                const SizedBox(width: AppSpacing.md),
                _sortMenu(const GlassPill(
                  onTap: null,
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.sort, size: AppIconSizes.md),
                )),
              ],
            ],
          ),
        );
  }

  /// 並び替えのメニュー（[child] を押すと開く。ボタンを隠さないよう脇に出す）。
  /// 上が項目、下が昇順・降順
  Widget _sortMenu(Widget child) => Builder(
        builder: (button) => Tooltip(
          message: context.l10n.sort,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => AppSheets.actions(
              context,
              anchor: button,
              actions: [
                for (final field in ItemSortField.values)
                  SheetAction(
                    label: field.label,
                    selected: _sortField == field,
                    onTap: () => setState(() => _sortField = field),
                  ),
                SheetAction.heading(context.l10n.order),
                SheetAction(
                  label: context.l10n.ascending,
                  selected: !_sortDescending,
                  onTap: () => setState(() => _sortDescending = false),
                ),
                SheetAction(
                  label: context.l10n.descending,
                  selected: _sortDescending,
                  onTap: () => setState(() => _sortDescending = true),
                ),
              ],
            ),
            child: child,
          ),
        ),
      );

  /// 縦画面の検索の行の出し入れ。閉じるときは検索語を消す（タグの絞り込みは残す）
  void _toggleSearch() {
    setState(() => _searchOpen = !_searchOpen);
    if (_searchOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      _searchFocusNode.unfocus();
      _searchController.clear();
      _searchQuery = '';
    }
  }

  /// 見出しの右側: 表示の切り替え（タブごと）・設定。
  /// 複数選択のボタンは置かない（長押しで入れる。v1.143.0 で外した）
  List<Widget> _buildAppBarActions() {
    final Widget viewButton = switch (_tab) {
      _tabTags => PopupMenuButton<TagViewMode>(
          icon: Icon(_tagViewMode.icon),
          tooltip: context.l10n.changeView,
          position: PopupMenuPosition.under,
          initialValue: _tagViewMode,
          onSelected: _setTagViewMode,
          itemBuilder: (_) => [
            for (final m in TagViewMode.values)
              CheckedPopupMenuItem(
                value: m,
                checked: m == _tagViewMode,
                child: Text(m.label),
              ),
          ],
        ),
      _tabItems => PopupMenuButton<ItemViewMode>(
          icon: Icon(_itemViewMode.icon),
          tooltip: context.l10n.changeView,
          position: PopupMenuPosition.under,
          initialValue: _itemViewMode,
          onSelected: _setItemViewMode,
          itemBuilder: (_) => [
            for (final m in ItemViewMode.values)
              CheckedPopupMenuItem(
                value: m,
                checked: m == _itemViewMode,
                child: Text(m.label),
              ),
            const PopupMenuDivider(),
            CheckedPopupMenuItem(
              checked: _groupByChannel,
              onTap: _toggleGroupByChannel,
              child: Text(context.l10n.groupByChannel),
            ),
          ],
        ),
      _ => IconButton(
          icon: Icon(_playlistGrid ? Icons.grid_view : Icons.view_list),
          onPressed: _togglePlaylistGrid,
          tooltip: _playlistGrid ? context.l10n.toListView : context.l10n.toGridView,
        ),
    };
    final portraitItems = _tab == _tabItems &&
        MediaQuery.orientationOf(context) == Orientation.portrait;
    // 並べ替えモード中に使わないボタン（設定）は隠す（場所は残すので ⇅ は動かない）。
    // 表示の切り替えはモード中も使える（リストとグリッドのどちらでも並べ替えられる）
    final reordering = _reorderingTab != null;
    Widget hideWhileReordering(Widget button) =>
        ReorderDim(reordering: reordering, hide: true, child: button);
    // 閉じていても絞り込み中なら緑（隠れた所で絞っていると分かるように）
    final filtering = _searchQuery.isNotEmpty ||
        ref.watch(tagFilterProvider).isNotEmpty;
    return [
      if (portraitItems) ...[
        IconButton(
          icon: Icon(_searchOpen ? Icons.search_off : Icons.search),
          color: filtering ? AppTheme.accentGreen : null,
          onPressed: _toggleSearch,
          tooltip: _searchOpen ? context.l10n.searchClose : context.l10n.search,
        ),
        _sortMenu(const Padding(
          padding: EdgeInsets.all(AppSpacing.sm),
          child: Icon(Icons.sort),
        )),
      ],
      // タグ・プレイリストの並べ替えモード（オンの間は緑）
      if (_tab == _tabTags || _tab == _tabPlaylists)
        IconButton(
          icon: const Icon(Icons.swap_vert),
          color: _reorderingTab == _tab ? AppTheme.accentGreen : null,
          onPressed: _toggleReordering,
          tooltip: _reorderingTab == _tab ? context.l10n.reorderDone : context.l10n.reorder,
        ),
      viewButton,
      hideWhileReordering(IconButton(
        icon: const Icon(Icons.settings, size: AppIconSizes.ml),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        ),
        tooltip: context.l10n.settingsTitle,
      )),
    ];
  }

  /// 複数選択中の操作バー（タブと同じ場所にガラスの板で出す）。操作はタブごと
  /// タブ（セグメント 36 + 上下の余白）と選択バーの高さ。切り替えても一覧が動かないように
  static const _topBarHeight = 44.0;

  Widget _buildSelectionBar(Iterable<String> selectableIds) {
    List<Tag> selectedTags() =>
        ref.read(tagsProvider).where((t) => _selectedIds.contains(t.id)).toList();
    List<Playlist> selectedPlaylists() => ref
        .read(playlistsProvider)
        .where((p) => _selectedIds.contains(p.id))
        .toList();

    final actions = switch (_tab) {
      _tabTags => [
          _selectionAction(Icons.search, context.l10n.search, _searchBySelectedTags),
          _selectionAction(Icons.palette_outlined, context.l10n.color, () async {
            await TagManagerTab.recolorTags(context, ref, selectedTags());
          }),
          _selectionAction(Icons.select_all, context.l10n.selectAllShort, () => _selectAll(selectableIds)),
          _selectionAction(Icons.delete_outline, context.l10n.delete, () async {
            if (await TagManagerTab.deleteTags(context, ref, selectedTags())) {
              _clearSelection();
            }
          }, color: Colors.red),
        ],
      _tabItems => [
          _selectionAction(Icons.playlist_add, context.l10n.addToPlShort, _showAddToPlaylistSheet),
          _selectionAction(Icons.new_label, context.l10n.tags, _showBulkTagSheet),
          _selectionAction(Icons.select_all, context.l10n.selectAllShort, () => _selectAll(selectableIds)),
          _selectionAction(Icons.delete_outline, context.l10n.delete, _deleteSelectedItems,
              color: Colors.red),
        ],
      _ => [
          _selectionAction(Icons.copy_outlined, context.l10n.duplicate, () async {
            await PlaylistTab.duplicatePlaylists(context, ref, selectedPlaylists());
            _clearSelection();
          }),
          _selectionAction(Icons.select_all, context.l10n.selectAllShort, () => _selectAll(selectableIds)),
          _selectionAction(Icons.delete_outline, context.l10n.delete, () async {
            if (await PlaylistTab.deletePlaylists(
                context, ref, selectedPlaylists())) {
              _clearSelection();
            }
          }, color: Colors.red),
        ],
    };

    return GlassPanel(
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, size: AppIconSizes.md),
            tooltip: context.l10n.selectionClear,
            visualDensity: VisualDensity.compact,
            onPressed: _clearSelection,
          ),
          Text(context.l10n.selectedCount(_selectedIds.length),
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }

  Widget _selectionAction(IconData icon, String label, VoidCallback onTap,
      {Color? color}) {
    // 押せる範囲を 44px 以上にし、押した波紋も出す
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: AppIconSizes.md, color: color),
            Text(label,
                style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: color ?? AppTheme.muted(context, alpha: 0.7))),
          ],
        ),
      ),
    );
  }
}
