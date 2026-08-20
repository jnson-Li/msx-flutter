import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_favorites.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_gainers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_hot.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_losers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_new.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view_shimmer.dart';
import 'package:get/get.dart';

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
      logic.saveTabIndex(_tabController.index, 0);
      // 排行榜 tabbar 点击埋点
      _trackRankingTabClick(_tabController.index);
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
      padding: EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 12),
      // decoration: BoxDecoration(
      //   color: context.cvColors().bgSecondTwo,
      // ),
      child: Column(
        children: [
          _buildTabBar(context),
          _buildContent(logic),
        ],
      ),
    );
  }

  Widget _buildContent(MSXMarketRankingListController controller) {
    if (controller.isDataReady) {
      return SizedBox(
        height: logic.currentHeight,
        child: TabBarView(
          controller: _tabController,
          children: [
            MSXRankingListFavorites(),
            MSXRankingListHot(),
            MSXRankingListNew(),
            MSXRankingListGainers(),
            MSXRankingListLosers(),
          ],
        ),
      );
    } else {
      return _buildShimmer();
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

  Widget _buildTabBar(BuildContext context) {
    return Container(
      height: 40,
      alignment: Alignment.centerLeft,
      // padding: EdgeInsets.only(left: 4, right: 4),
      child: TabBar(
        dividerHeight: 0,
        tabAlignment: TabAlignment.start,
        controller: _tabController,
        isScrollable: true,
        indicator: MSXSpotCustomIndicator(radius: 1),
        labelPadding: EdgeInsets.fromLTRB(0, 0, 16, 0),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textThird,
        labelStyle: context.cvColors().textFirst.s16W500,
        unselectedLabelStyle: context.cvColors().textThird.s16W500,
        tabs: [
          Tab(
            text: context.l10n().futures_favorites,
            height: 36,
          ),
          Tab(
            text: context.l10n().home_hot_coin_list,
            height: 36,
          ),
          Tab(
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
                              color: context.cvColors().red),
                        )),
                  ),
                ],
              ),
            ),
            height: 36,
          ),
          Tab(
            text: context.l10n().home_increase_list,
            height: 36,
          ),
          Tab(
            text: context.l10n().home_decrease_list,
            height: 36,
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
