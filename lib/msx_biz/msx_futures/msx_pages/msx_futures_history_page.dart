import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';

class MSXJCFuturesHistoryPage extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryPage({
    super.key,
    this.index = 0,
    required this.coinType,
  });

  final int index;
  //
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<MSXJCFuturesHistoryPage> createState() => MSX_JCFuturesHistoryPageState();
}

class MSX_JCFuturesHistoryPageState extends ConsumerState<MSXJCFuturesHistoryPage>
    with SingleTickerProviderStateMixin {
  //
  late TabController _tabController;
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();
  //
  late MSXScreenController _controller;

  @override
  void initState() {
    super.initState();
    _initData();
    _initUI();
  }

  @override
  void dispose() {
    super.dispose();
    _tabController.dispose();
    _controller.dispose();
  }

  void _initUI() {
    _controller = MSXScreenController();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      setState(() {});
      String eventName = 'OpenOrder';
      if (_tabController.index == 0) {
        eventName = 'OpenOrder';
      } else if (_tabController.index == 1) {
        eventName = 'OrderHistory';
      } else if (_tabController.index == 2) {
        eventName = 'PositionHistory';
      } else {
        eventName = 'Transaction';
      }
      MSXEventsTrackUtil.track(futuresPositionsTabClick,
          properties: {'to_tab': eventName, 'contract_type': widget.coinType.eventTrackType});
    });
    if (widget.index >= 0 && widget.index <= 3) {
      setState(() {
        _tabController.animateTo(widget.index, duration: Duration.zero);
      });
    }
  }

  void _initData() {

    final value = MSXMMKVUtil.getInt(_coinType.appLocalKey);
    final defaultUnit = _coinType.isUBased ? MSXUnitType.amount : MSXUnitType.cont;
    final unitType = MSXUnitType.fromInt(value, defaultUnit: defaultUnit);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _stateNotifier.updateUnitType(unitType);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    double tabHeight = 30;
    double overBottomHeight = 38;
    double indicatorWeight = 2;
    double contentHeight = kJCScreenUtil.screenHeight -
        overBottomHeight -
        kJCScreenUtil.navBarHeight -
        indicatorWeight;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
          // "U本位合约" : "币本位合约",
          title: _coinType == MSXKlineMarketType.rwaFutures
              ? context.l10n().home_rwa_futures
              : _coinType.isUBased
              ? context.l10n().futures_contract_u_f
              : context.l10n().futures_contract_c_f,
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(32 + 1), // 1为border底部的高度
              child: Container(
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: context.cvColors().borderSubtle, width: 0.5),
                  ),
                ),
                child: Consumer(builder: (context, ref, child) {
                  final total = ref.watch(currentTotalProvider);
                  final totalText = total >= 0 ? "($total)" : "";
                  return TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      indicator: const MSXJCCustomIndicator(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
                      // this.left, this.top, this.right, this.bottom
                      labelPadding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
                      labelColor: context.cvColors().textFirst,
                      unselectedLabelColor: context.cvColors().textSecond,
                      labelStyle: context.font14().copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                      unselectedLabelStyle: context.font14().copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                      tabs: [
                        Tab(
                          text: "${context.l10n().current_ordering}$totalText", // "当前委托",
                          height: tabHeight,
                        ),
                        Tab(
                          text: MSXJCHistoryPageType.history.title(context), // "历史委托",
                          height: tabHeight,
                        ),
                        Tab(
                          text: MSXJCHistoryPageType.position.title(context), // "仓位历史",
                          height: tabHeight,
                        ),
                        Tab(
                          text: MSXJCHistoryPageType.capital.title(context), // "资金流水",
                          height: tabHeight,
                        )
                      ]);
                }),
              )),
          actions: const [],
        ),
        body: MSXFuturesHistoryConfigGate(
          market: _coinType,
          child: Column(
          children: [
            SizedBox(
              width: kJCScreenUtil.screenWidth,
              height: contentHeight,
              child: TabBarView(
                controller: _tabController,
                children: [
                  MSXJCFuturesHistoryList(
                    coinType: _coinType,
                    pageType: MSXJCHistoryPageType.current,
                    controller: _controller,
                  ),
                  MSXJCFuturesHistoryList(
                    coinType: _coinType,
                    pageType: MSXJCHistoryPageType.history,
                    controller: _controller,
                  ),
                  MSXJCFuturesHistoryList(
                    coinType: _coinType,
                    pageType: MSXJCHistoryPageType.position,
                    controller: _controller,
                  ),
                  MSXJCFuturesHistoryList(
                    coinType: _coinType,
                    pageType: MSXJCHistoryPageType.capital,
                    controller: _controller,
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
