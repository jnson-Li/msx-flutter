import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_route_resume_gate.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_favorites.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_gainers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_hot.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_losers.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_ranking_list_new.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_horizontal_tab_swipe.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_tab_slide_switcher.dart';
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

  /// 当前可见榜单的二级 Tab 控制器登记处，左右滑动时先切二级、到头再切一级。
  final MSXRankingSubTabRegistry _subTabRegistry = MSXRankingSubTabRegistry();

  /// 当前这张榜单占住的订阅代数。旧卡片销毁时用自己的代数停止，不能取消新卡片。
  int? _followGeneration;
  bool _followHeld = false;

  /// 从个人中心返回时，visible 在转场开始就到了。榜单重拉要等动画结束。
  final MSXRouteResumeGate _resumeGate = MSXRouteResumeGate();
  Animation<double>? _secondaryAnimation;

  /// 行情推送会反复通知榜单刷新。页面创建后沿用同一个实例，避免把列表状态拆掉。
  int? _contentIndex;
  Widget? _content;

  @override
  void initState() {
    logic = Get.put(MSXMarketRankingListController());

    _tabController =
        TabController(length: 5, vsync: this, initialIndex: logic.mainTabIndex);
    _tabController.addListener(() {
      if (!mounted) {
        return;
      }
      // 点击 Tab 的瞬间控制器就切到了新索引（indexIsChanging 为 true 表示指示条还在动画中）。
      // 内容区必须此时就刷新，榜单才会和 Tab 高亮、短横线同时开始左右滑动；
      // 若等到动画结束再刷新，就会出现「Tab 已到位，列表才开始滑」的僵硬感。
      // 二级 Tab 的监听没有这个提前返回，所以没有该问题。
      setState(() {});
      if (_tabController.indexIsChanging) {
        // 保存索引和埋点只在切换结束后做一次，避免动画期间重复触发。
        return;
      }
      // 只记录一级页签。二级页签由各榜单自己记住，这里不能再把它重置成 0，
      // 否则从别的一级页签切回来时，二级总会回到第一个。
      logic.saveTabIndex(_tabController.index, null);
      // 排行榜 tabbar 点击埋点
      _trackRankingTabClick(_tabController.index);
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
  void didChangeDependencies() {
    _secondaryAnimation = ModalRoute.of(context)?.secondaryAnimation;
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _resumeGate.cancel();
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
          // 一级 Tab 内容区：左右滑动先切二级 Tab，二级到头再切一级 Tab
          // （与行情页加密货币一致）。高度仍跟列表走，不用 TabBarView。
          MSXRankingSubTabScope(
            registry: _subTabRegistry,
            child: MSXHorizontalTabSwipe(
              controller: _tabController,
              innerController: () => _subTabRegistry.current,
              // 一级 Tab 切换时，整块榜单左右滑动过渡。这里不包左右内边距：
              // 滑动的裁剪框必须铺满屏幕宽度，内容才不会在离屏幕边缘 16 处被截断。
              // 左右 16 的内边距由各榜单自己加：固定部分（胶囊 Tab、表头、查看更多）
              // 直接加，二级滑动的列表放进 MSXTabSlideSwitcher.contentPadding。
              child: MSXTabSlideSwitcher(
                index: _tabController.index,
                child: _buildContent(),
              ),
            ),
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

  /// 返回动画还在走时先不拉榜单，等覆盖页完全收回再占住订阅。
  void _scheduleHoldRankingFollow() {
    _resumeGate.runWhenSettled(_secondaryAnimation, () {
      if (!mounted) return;
      _holdRankingFollow();
    });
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
        // visible 在返回动画开始时就到，重拉推迟到转场结束。
        _scheduleHoldRankingFollow();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
      case LifecycleEvent.pop:
        _resumeGate.cancel();
        _releaseRankingFollow();
        break;
    }
  }
}
