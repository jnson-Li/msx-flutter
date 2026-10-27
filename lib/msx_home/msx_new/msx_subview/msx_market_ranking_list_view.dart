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
        logic.startTopMarketFollow();
      } else {
        logic.stopTopMarketFollow();
      }
    });

    // 排行榜列表曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackRankingListExposure();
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
            child: _buildContent(logic),
          ),
        ],
      ),
    );
  }

  /// 按当前一级 Tab 直接排内容，高度跟列表走，不再用固定高度把查看更多顶到底部。
  Widget _buildContent(MSXMarketRankingListController controller) {
    if (!controller.isDataReady) {
      return _buildShimmer();
    }
    final pages = <Widget>[
      MSXRankingListFavorites(),
      MSXRankingListHot(),
      MSXRankingListNew(),
      MSXRankingListGainers(),
      MSXRankingListLosers(),
    ];
    final index = _tabController.index.clamp(0, pages.length - 1);
    return pages[index];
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

  bool isPushed = false;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        isPushed = true;
        logic.startTopMarketFollow();
        break;
      case LifecycleEvent.visible:
        if (isPushed) {
          isPushed = false;
          return;
        }
        logic.startTopMarketFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        logic.stopTopMarketFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
