import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_page/msx_optional_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_future/msx_fav_future_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_futures_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_spot_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_list.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_open_target.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// 美股行情：总览、财报日历、分红日历。
/// 两个日历顶部都是当前设备时区的周历。财报下面有范围和发布时间，分红只有范围。
class MSXUsStockQuotaPage extends StatefulWidget {
  const MSXUsStockQuotaPage({
    super.key,
    this.celebritySource,
    this.indexSource,
    this.macroSource,
    this.sectionBuilder,
  });

  /// 总览名人持仓数据源。测试注入；为空时请求公开接口。
  final MSXQuotaCelebritySource? celebritySource;

  /// 总览三大指数概览。测试注入；为空时请求公开接口。
  final MSXQuotaIndexSource? indexSource;

  /// 总览精选宏观。测试注入；为空时请求公开接口。
  final MSXQuotaMacroSource? macroSource;

  /// 测试替换点：按下标创建 0 总览、1 财报日历、2 分红日历。
  /// 生产环境保持 null，使用真实页面。
  @visibleForTesting
  final Widget Function(BuildContext context, int index)? sectionBuilder;

  @override
  State<MSXUsStockQuotaPage> createState() => _MSXUsStockQuotaPageState();
}

class _MSXUsStockQuotaPageState extends State<MSXUsStockQuotaPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabController;
  StreamSubscription<MSXMarketTabSelectEvent>? _marketSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _marketSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      // 粘性事件可能在 initState 里同步回放，等这一帧结束后再切 Tab。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final target = resolveMSXQuotaOpenTarget(
          firstTab: event.firstTab,
          secondTab: event.secondTab,
        );
        if (target == null || target.market != MSXQuotaRootMarket.usStock) {
          return;
        }
        _animateTo(target.usSection);
      });
    });
  }

  @override
  void dispose() {
    _marketSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _animateTo(int index) {
    if (index < 0 || index >= _tabController.length) {
      return;
    }
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXQuotaTextTabBar(
          controller: _tabController,
          underlined: true,
          labels: [
            context.l10n().wallet_overview,
            context.l10n().quota_earnings_calendar,
            context.l10n().quota_dividend_calendar,
          ],
        ),
        Expanded(
          child: ExtendedTabBarView(
            controller: _tabController,
            children: widget.sectionBuilder == null
                ? [
                    MSXQuotaHotRankPage(
                      celebritySource: widget.celebritySource,
                      indexSource: widget.indexSource,
                      macroSource: widget.macroSource,
                    ),
                    const MSXQuotaEarningsCalendarPage(),
                    const MSXQuotaDividendCalendarPage(),
                  ]
                : [
                    for (var i = 0; i < 3; i++)
                      widget.sectionBuilder!(context, i),
                  ],
          ),
        ),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// 美股总览。顶部是三大指数、名人持仓和宏观数据，下面是热门榜单。
class MSXQuotaHotRankPage extends StatefulWidget {
  const MSXQuotaHotRankPage({
    super.key,
    this.celebritySource,
    this.indexSource,
    this.macroSource,
    this.hotRankPageBuilder,
  });

  /// 名人持仓数据源，测试时注入；为空时请求公开接口。
  final MSXQuotaCelebritySource? celebritySource;

  /// 三大指数概览，测试时注入；为空时请求公开接口。
  final MSXQuotaIndexSource? indexSource;

  /// 精选宏观，测试时注入；为空时请求公开接口。
  final MSXQuotaMacroSource? macroSource;

  /// 测试替换点：按下标创建 0 自选、1 RWA 现货、2 RWA 合约三个榜单。
  /// [generation] 是自选的重建次数，切换语言后递增。生产环境保持 null，使用真实榜单页。
  @visibleForTesting
  final Widget Function(BuildContext context, int index, int generation)?
      hotRankPageBuilder;

  @override
  State<MSXQuotaHotRankPage> createState() => _MSXQuotaHotRankPageState();
}

class _MSXQuotaHotRankPageState extends State<MSXQuotaHotRankPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabController;
  StreamSubscription<MSXMarketTabSelectEvent>? _marketSubscription;
  StreamSubscription<MSXLanChangeNotify>? _lanSubscription;

  Widget? _optionalPage;
  Widget? _rwaSpotPage;
  Widget? _rwaFuturesPage;
  int _optionalGeneration = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabTick);
    _marketSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final target = resolveMSXQuotaOpenTarget(
          firstTab: event.firstTab,
          secondTab: event.secondTab,
        );
        if (target?.market != MSXQuotaRootMarket.usStock ||
            target?.hotRank == null) {
          return;
        }
        _show(target!.hotRank!);
      });
    });
    _lanSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      // 自选气泡文案在创建时写入，切换语言后换一个新实例。
      _optionalGeneration++;
      _optionalPage = null;
      if (_tabController.index == 0) {
        _show(0);
      } else {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _show(0);
      }
    });
  }

  @override
  void dispose() {
    _marketSubscription?.cancel();
    _lanSubscription?.cancel();
    _tabController.removeListener(_onTabTick);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabTick() {
    if (_tabController.indexIsChanging) {
      return;
    }
    _show(_tabController.index);
  }

  /// 只创建当前看到的榜单，避免一进美股就同时打 RWA 现货和合约的板块接口。
  void _show(int index) {
    if (!mounted || index < 0 || index >= _tabController.length) {
      return;
    }
    var created = false;
    switch (index) {
      case 0:
        if (_optionalPage == null) {
          _optionalPage = _createPage(0);
          created = true;
        }
        break;
      case 1:
        if (_rwaSpotPage == null) {
          _rwaSpotPage = _createPage(1);
          created = true;
        }
        break;
      case 2:
        if (_rwaFuturesPage == null) {
          _rwaFuturesPage = _createPage(2);
          created = true;
        }
        break;
    }
    if (created) {
      setState(() {});
    }
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
  }

  /// 创建某个榜单页。测试注入了构造器时用它，否则使用真实榜单。
  Widget _createPage(int index) {
    final builder = widget.hotRankPageBuilder;
    if (builder != null) {
      return builder(context, index, _optionalGeneration);
    }
    switch (index) {
      case 0:
        return _buildOptional();
      case 1:
        return const MSXRwaSpotQuotaPage();
      default:
        return const MSXRwaFuturesQuotaPage();
    }
  }

  Widget _buildOptional() {
    // 美股自选只有 RWA 现货和 RWA 合约，气泡文案用「现货 / 合约」。
    return MSXOptionalQuotaPage(
      key: ValueKey('us-optional-$_optionalGeneration'),
      mediumCompact: true,
      tabs: [
        MSXQuotaItemModel(name: context.l10n().flutter_spot, id: 'rwaSpot'),
        MSXQuotaItemModel(
          name: context.l10n().flutter_futures,
          id: 'rwaFutures',
        ),
      ],
      pages: const [
        MSXFavRwaSpotList(index: 0),
        MSXFavRwaFuturesList(index: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 顶部接三大指数、名人持仓和宏观数据；列表在顶部时下拉刷新，不先把总览拉回来。
    return MSXQuotaHotRankScroll(
      pinnedHeaderHeight: 40.5,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverToBoxAdapter(
            child: MSXQuotaOverviewSections(
              celebritySource: widget.celebritySource,
              indexSource: widget.indexSource,
              macroSource: widget.macroSource,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              // 三大板块底部已经留了 16，标题这里只补设计稿的 4。
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                context.l10n().quota_hot_rank,
                style: context.cvColors().textFirst.s16W600,
              ),
            ),
          ),
          // 热门榜单二级 Tab：文字样式，选中项不画短横线，不再用灰色胶囊。
          // 总览滚出后吸顶固定；高度 = Tab 40 + 分割线 0.5。
          SliverPersistentHeader(
            pinned: true,
            delegate: MSXQuotaPinnedHeaderDelegate(
              height: 40.5,
              color: context.cvColors().bgFirst,
              child: MSXQuotaTextTabBar(
                controller: _tabController,
                underlined: true,
                labels: [
                  context.l10n().futures_favorites,
                  context.l10n().home_rwa_spot,
                  context.l10n().home_rwa_futures,
                ],
              ),
            ),
          ),
        ];
      },
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) => handleMSXQuotaPageScrollEnd(
          notification,
          _tabController,
          _show,
        ),
        child: ExtendedTabBarView(
          controller: _tabController,
          children: [
            _optionalPage ?? const MSXSpotListSkeleton(),
            _rwaSpotPage ?? const MSXSpotListSkeleton(),
            _rwaFuturesPage ?? const MSXSpotListSkeleton(),
          ],
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// 加密货币行情：自选、币币现货、币币合约。合约开关不再藏起币币合约。
class MSXCryptoQuotaPage extends StatefulWidget {
  const MSXCryptoQuotaPage({
    super.key,
    this.tabBuilder,
  });

  /// 测试替换点：按下标创建 0 自选、1 币币现货、2 币币合约。
  /// 生产环境保持 null，使用真实页面。
  @visibleForTesting
  final Widget Function(BuildContext context, int index)? tabBuilder;

  @override
  State<MSXCryptoQuotaPage> createState() => _MSXCryptoQuotaPageState();
}

class _MSXCryptoQuotaPageState extends State<MSXCryptoQuotaPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tabController;
  StreamSubscription<MSXMarketTabSelectEvent>? _marketSubscription;
  StreamSubscription<MSXLanChangeNotify>? _lanSubscription;

  Widget? _optionalPage;
  Widget? _spotPage;
  Widget? _futuresPage;
  int _optionalGeneration = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabTick);
    _marketSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final target = resolveMSXQuotaOpenTarget(
          firstTab: event.firstTab,
          secondTab: event.secondTab,
        );
        if (target?.market != MSXQuotaRootMarket.crypto ||
            target?.cryptoTab == null) {
          return;
        }
        _show(target!.cryptoTab!);
      });
    });
    _lanSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      _optionalGeneration++;
      _optionalPage = null;
      if (_tabController.index == 0) {
        _show(0);
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _marketSubscription?.cancel();
    _lanSubscription?.cancel();
    _tabController.removeListener(_onTabTick);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabTick() {
    if (_tabController.indexIsChanging) {
      return;
    }
    _show(_tabController.index);
  }

  /// 币币现货和币币合约各自会拉板块并订阅行情，切到对应 Tab 再创建。
  void _show(int index) {
    if (!mounted || index < 0 || index >= _tabController.length) {
      return;
    }
    var created = false;
    switch (index) {
      case 0:
        if (_optionalPage == null) {
          _optionalPage = widget.tabBuilder?.call(context, 0) ?? _buildOptional();
          created = true;
        }
        break;
      case 1:
        if (_spotPage == null) {
          _spotPage =
              widget.tabBuilder?.call(context, 1) ?? const MSXSpotQuotaPage();
          created = true;
        }
        break;
      case 2:
        if (_futuresPage == null) {
          _futuresPage = widget.tabBuilder?.call(context, 2) ??
              const MSXFutureQuotaPage();
          created = true;
        }
        break;
    }
    if (created) {
      setState(() {});
    }
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
  }

  Widget _buildOptional() {
    // 加密货币自选只保留币币现货和币币合约，不再放「全部」、股票和链上。
    return MSXOptionalQuotaPage(
      key: ValueKey('crypto-optional-$_optionalGeneration'),
      bubbleTop: 8,
      bubbleBottom: 8,
      tabs: [
        MSXQuotaItemModel(name: context.l10n().flutter_spot, id: 'spot'),
        MSXQuotaItemModel(name: context.l10n().flutter_futures, id: 'futures'),
      ],
      pages: const [
        MSXFavSpotList(index: 0),
        MSXFavFutureList(index: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 加密货币不是默认页。真正露出来后再建自选，避免和美股热门榜单一起打收藏接口。
    return VisibilityDetector(
      key: const Key('crypto_quota_page'),
      onVisibilityChanged: (info) {
        if (info.visibleFraction < 0.5) {
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          if (_optionalPage == null &&
              _spotPage == null &&
              _futuresPage == null) {
            _show(_tabController.index);
          }
        });
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXQuotaTextTabBar(
            controller: _tabController,
            underlined: true,
            labels: [
              context.l10n().futures_favorites,
              context.l10n().quota_crypto_spot,
              context.l10n().futures_crypto_contract,
            ],
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) => handleMSXQuotaPageScrollEnd(
                notification,
                _tabController,
                _show,
              ),
              child: ExtendedTabBarView(
                controller: _tabController,
                children: [
                  _optionalPage ?? const MSXSpotListSkeleton(),
                  _spotPage ?? const MSXSpotListSkeleton(),
                  _futuresPage ?? const MSXSpotListSkeleton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// 只处理这一层 TabBarView 自己的横向翻页，忽略里面板块和列表的滚动。
bool _isOwnHorizontalPage(ScrollNotification notification) {
  return notification.depth == 0 &&
      notification.metrics.axis == Axis.horizontal;
}

/// 处理 TabBarView 翻页停稳：停在整数页时回调 [onPageSettled]，用来懒创建该页。
///
/// 点 Tab 跨页切换（自选 <-> RWA 合约）时，ExtendedTabBarView 会先 jumpToPage 到
/// 与目标相邻的中间页，再动画到目标页。这次 jump 同样会发出停在整数页的结束通知，
/// 此时 [controller] 还在切换动画中（indexIsChanging），页面并不是用户翻到的，
/// 不能当成翻页结果去切换 Tab，否则中间 Tab 会被短暂选中，表现为文字闪一下。
/// 用户手势翻页时控制器不在切换中，仍正常回调。
bool handleMSXQuotaPageScrollEnd(
  ScrollNotification notification,
  TabController controller,
  ValueChanged<int> onPageSettled,
) {
  if (!_isOwnHorizontalPage(notification)) {
    return false;
  }
  final metrics = notification.metrics;
  if (notification is! ScrollEndNotification ||
      metrics is! PageMetrics ||
      metrics.page == null ||
      controller.indexIsChanging) {
    return false;
  }
  final page = metrics.page!;
  if ((page - page.roundToDouble()).abs() < 1e-6) {
    onPageSettled(page.round());
  }
  return false;
}
