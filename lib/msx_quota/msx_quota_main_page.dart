import 'package:msx/msx_quota/msx_duo_market_browser.dart';
import 'dart:async';

import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_quota/msx_quota_open_target.dart';
import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// 行情主页面。顶部是美股和加密货币，搜索在两个市场上都保留。
class MSXQuotaMainPage extends StatefulWidget {
  const MSXQuotaMainPage({super.key});

  @override
  State<MSXQuotaMainPage> createState() => MSXQuotaMainPageState();
}

class MSXQuotaMainPageState extends State<MSXQuotaMainPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  late final TabController tabController;
  StreamSubscription<MSXMarketTabSelectEvent>? _marketSubscription;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  @override
  void initState() {
    super.initState();
    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
    // 默认停在美股。加密货币等用户切过去，或被外部跳转带过去。
    tabController = TabController(length: 2, vsync: this);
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
        if (target == null || target.rootIndex == tabController.index) {
          return;
        }
        if (target.rootIndex >= 0 && target.rootIndex < tabController.length) {
          tabController.animateTo(target.rootIndex);
        }
      });
    });
  }

  @override
  void dispose() {
    _trackStayTime();
    _marketSubscription?.cancel();
    tabController.dispose();
    super.dispose();
  }

  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXQuotaMainTracker.trackQuotaStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Favorites',
      );
      _visibleTimestamp = null;
    }
  }

  /// 顶部市场 Tab：美股在前，加密货币在后，靠左排列。
  /// 短下划线贴住底部分割线。Tab 在 44 高度里垂直居中时，横线和下方长线之间会留出空隙。
  Widget _buildPrimaryTabBar(BuildContext context) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: Align(
        alignment: AlignmentDirectional.bottomStart,
        child: TabBar(
          tabAlignment: TabAlignment.start,
          controller: tabController,
          isScrollable: true,
          dividerHeight: 0,
          indicator: const MSXJCCustomIndicator(radius: 1),
          indicatorWeight: 0,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          labelPadding: const EdgeInsets.symmetric(horizontal: 8),
          labelStyle: context.cvColors().textFirst.s18W600,
          unselectedLabelColor: context.cvColors().textThird,
          unselectedLabelStyle: context.cvColors().textThird.s18W600,
          tabs: [
            Tab(text: context.l10n().stock_us, height: 40),
            Tab(text: context.l10n().encryption_currency, height: 40),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return VisibilityDetector(
      key: const Key('quota_main_page'),
      onVisibilityChanged: (VisibilityInfo info) {
        if (info.visibleFraction > 0.5) {
          _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        } else {
          _trackStayTime();
        }
      },
      child: Material(
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchBar(context),
                  _buildPrimaryTabBar(context),
                  const MSXCommonDividerLine(),
                  Expanded(
                    child: ExtendedTabBarView(
                      controller: tabController,
                      physics: const LessSpringClampingScrollPhysics(),
                      children: const [
                        MSXDuoMarketBrowser(child: MSXUsStockQuotaPage()),
                        MSXDuoMarketBrowser(child: MSXCryptoQuotaPage()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return InkWell(
      onTap: () {
        context.push(
          MSXWalletMainRouters.homeSearchPage(
            fromPageName: 'markets_search',
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(
            Radius.circular(9),
          ),
          color: context.cvColors().bgInput,
        ),
        height: 36,
        margin: const EdgeInsets.fromLTRB(
          MSXUIConstants.px_16,
          MSXUIConstants.px_6,
          MSXUIConstants.px_16,
          MSXUIConstants.px_6,
        ),
        padding: const EdgeInsets.only(left: MSXUIConstants.px_12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxHomeSearch, noDark: true),
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
            const SizedBox(width: MSXUIConstants.px_6),
            Expanded(
              child: Text(
                "🔥 ${context.l10n().search_input_hint_new}",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textDisable.s14W500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        FocusManager.instance.primaryFocus?.unfocus();
        try {
          MSXCurrencyConfigRepository().updateCurrencyConfig();
        } catch (e, s) {
          logger.e('行情页刷新币种配置失败', error: e, stackTrace: s);
        }
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.push:
      case LifecycleEvent.pop:
      case LifecycleEvent.active:
      case LifecycleEvent.inactive:
        break;
    }
  }
}
