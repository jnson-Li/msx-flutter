import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_favorites.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_gainers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_hot.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_losers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_new.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view_shimmer.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_custom_indicator.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

class MSXHomeMarketRankingListView extends StatefulWidget {
  MSXHomeMarketRankingListView({Key? key}) : super(key: key);

  @override
  State<MSXHomeMarketRankingListView> createState() =>
      MSXHomeMarketRankingListViewState();
}

class MSXHomeMarketRankingListViewState
    extends State<MSXHomeMarketRankingListView>
    with LifecycleAware, LifecycleMixin, SingleTickerProviderStateMixin {
  late MSXMarketRankingListController logic;

  late TabController _tabController;
  StreamSubscription? _appTabSubscription;

  /// 当前这张榜单占住的订阅代数。旧卡片销毁时用自己的代数停止，不能取消新卡片。
  int? _followGeneration;
  bool _followHeld = false;

  /// 行情推送会反复通知榜单刷新。页面创建后沿用同一个实例，避免把列表状态拆掉。
  int? _contentIndex;
  Widget? _content;

  @override
  void initState() {
    logic = Get.put(MSXMarketRankingListController());

    _tabController =
        TabController(length: 5, vsync: this, initialIndex: logic.mainTabIndex);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        return;
      }
      logic.saveTabIndex(_tabController.index, 0);
      // 排行榜 tabbar 点击埋点
      _trackRankingTabClick(_tabController.index);
      if (mounted) {
        setState(() {});
      }
    });

    logic.initCacheTabIndex().then((v) {
      setState(() {
        _tabController.index = logic.mainTabIndex;
      });
    });
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      if (event.type == 'home' && event.index == 0) {
        _holdRankingFollow();
      } else {
        _releaseRankingFollow();
      }
    });

    // 排行榜列表曝光埋点。首帧结束后再确认订阅仍在，
    // 重装后卡片重建时，旧卡片的停止会落在新卡片启动之后。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _trackRankingListExposure();
      if (_followHeld) {
        _holdRankingFollow();
      }
    });

    super.initState();
  }

  @override
  void dispose() {
    _appTabSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  /// 排行榜主tab点击埋点
  void _trackRankingTabClick(int index) {
    String objText = _getMainTabTextByIndex(index);

    MSXHomeEventsTracker.trackExploreCoinListClick(
      objId: MSXHomeElementIds.exploreCoinList,
      objText: objText,
      buttonName: 'TabClick',
    );
  }

  /// 根据主tab索引获取obj_text
  String _getMainTabTextByIndex(int index) {
    switch (index) {
      case 0:
        return 'Favorite';
      case 1:
        return 'Hot';
      case 2:
        return 'NewListing';
      case 3:
        return 'Gainers';
      case 4:
        return 'Losers';
      default:
        return 'Favorite';
    }
  }

  /// 排行榜列表曝光埋点
  void _trackRankingListExposure() {
    MSXHomeEventsTracker.trackExploreCoinListShow(
      objId: MSXHomeElementIds.exploreCoinList,
      objText: 'Coin_List',
      buttonName: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 10, bottom: 12),
      child: Column(
        children: [
          _buildTabBar(context),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  /// 按当前一级 Tab 直接排内容，高度跟列表走，不再用固定高度把查看更多顶到底部。
  /// 榜单数据到了只通知 controller。这里必须跟着刷新，否则重装后第一次 setState
  /// 仍看到未就绪，骨架会一直留着，直到切走首页再回来才重建。
  Widget _buildContent() {
    return GetBuilder<MSXMarketRankingListController>(
      id: MSXMarketRankingListController.rankingListDataUpdate,
      builder: (current) {
        if (!current.isDataReady) {
          return _buildShimmer();
        }
        final index = _tabController.index.clamp(0, 4);
        if (_content == null || _contentIndex != index) {
          _contentIndex = index;
          _content = _rankingPage(index);
        }
        return _content!;
      },
    );
  }

  Widget _rankingPage(int index) {
    switch (index) {
      case 1:
        return MSXRankingListHot();
      case 2:
        return const MSXRankingListNew();
      case 3:
        return MSXRankingListGainers();
      case 4:
        return MSXRankingListLosers();
      default:
        return MSXRankingListFavorites();
    }
  }

  Widget _buildShimmer() {
    return SizedBox(
      child: Column(
        children: List.generate(8, (index) {
          return MSXRankingListSymbolViewShimmer();
        }).toList(),
      ),
    );
  }

  /// 一级 Tab：高 44、左右 16、项间距 24，选中 16 medium，底部 16×3 指示条和 0.5 分割线。
  Widget _buildTabBar(BuildContext context) {
    final labelStyle =
        context.cvColors().textFirst.s16W500.copyWith(height: 1.3);
    final unselectedStyle =
        context.cvColors().textThird.s16W500.copyWith(height: 1.3);
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.cvColors().borderSubtle,
            width: 0.5,
          ),
        ),
      ),
      child: TabBar(
        dividerHeight: 0,
        tabAlignment: TabAlignment.start,
        controller: _tabController,
        isScrollable: true,
        indicator: MSXSpotCustomIndicator(radius: 0),
        indicatorWeight: 0,
        labelPadding: const EdgeInsets.only(right: 24),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textThird,
        labelStyle: labelStyle,
        unselectedLabelStyle: unselectedStyle,
        tabs: [
          Tab(
            text: context.l10n().futures_favorites,
            height: 44,
          ),
          Tab(
            text: context.l10n().home_hot_coin_list,
            height: 44,
          ),
          Tab(
            height: 44,
            child: Container(
              clipBehavior: Clip.none,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Text(context.l10n().home_new_coin_list),
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Visibility(
                      visible: logic.hasNewComing(),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: context.cvColors().red,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Tab(
            text: context.l10n().home_increase_list,
            height: 44,
          ),
          Tab(
            text: context.l10n().home_decrease_list,
            height: 44,
          ),
        ],
      ),
    );
  }

  /// 占住榜单订阅。重复进入只换代，不把已经发出的列表请求取消。
  void _holdRankingFollow() {
    _followHeld = true;
    _followGeneration = logic.beginTopMarketFollow();
  }

  /// 离开首页或卡片销毁时放开。代数过期时 controller 会留下新卡片的请求。
  void _releaseRankingFollow() {
    final generation = _followGeneration;
    _followHeld = false;
    _followGeneration = null;
    if (generation == null) {
      return;
    }
    logic.endTopMarketFollow(generation);
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _holdRankingFollow();
        break;
      case LifecycleEvent.visible:
        // 首次 push 后如果插入过一次不可见，不能把这次 visible 丢掉，否则加载已被取消且不会再拉。
        _holdRankingFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
      case LifecycleEvent.pop:
        _releaseRankingFollow();
        break;
    }
  }
}
