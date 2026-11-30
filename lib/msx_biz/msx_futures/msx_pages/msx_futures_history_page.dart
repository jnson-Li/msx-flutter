import 'package:msx/msx_extension/msx_color_extensions.dart';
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
    double indicatorWeight = 3;
    double contentHeight = kJCScreenUtil.screenHeight -
        overBottomHeight -
        kJCScreenUtil.navBarHeight -
        indicatorWeight;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
          title: context.l10n().recent_deal_record,
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(33 + 1), // 1为border底部的高度
              child: Container(
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: context.cvColors().borderSubtle, width: 0.5),
                  ),
                ),
                child: Consumer(builder: (context, ref, child) {
                  final total = ref.watch(currentTotalProvider);
                  return TabBar(
                      dividerHeight: 0,
                      tabAlignment: TabAlignment.start,
                      controller: _tabController,
                      isScrollable: true,
                      indicatorWeight: indicatorWeight,
                      indicator: const MSXJCCustomIndicator(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
                      // this.left, this.top, this.right, this.bottom
                      labelPadding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
                      labelColor: context.cvColors().textFirst,
                      unselectedLabelColor: context.cvColors().textSecond,
                      labelStyle: context.cvColors().textFirst.s14W500,
                      unselectedLabelStyle: context.cvColors().textSecond.s14W500,
                      tabs: [
                        _buildHistoryTab(
                          context.l10n().current_ordering, // "当前委托",
                          count: total >= 0 ? total : null,
                          height: tabHeight,
                        ),
                        _buildHistoryTab(
                          MSXJCHistoryPageType.history.title(context), // "历史委托",
                          height: tabHeight,
                        ),
                        _buildHistoryTab(
                          MSXJCHistoryPageType.position.title(context), // "仓位历史",
                          height: tabHeight,
                        ),
                        _buildHistoryTab(
                          MSXJCHistoryPageType.capital.title(context), // "资金流水",
                          height: tabHeight,
                        ),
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

  /// 统一 Tab 文案行高并贴底对齐（3px 指示条上沿上方留出 6px 间距），标题与数量括号间距固定为 2。
  Widget _buildHistoryTab(String title, {int? count, required double height}) {
    const tabStrut = StrutStyle(
      fontSize: 14,
      height: 20 / 14,
      forceStrutHeight: true,
    );
    return Tab(
      height: height,
      child: Align(
        alignment: Alignment.bottomCenter,
        widthFactor: 1.0,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: count != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      softWrap: false,
                      strutStyle: tabStrut,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '($count)',
                      softWrap: false,
                      strutStyle: tabStrut,
                    ),
                  ],
                )
              : Text(
                  title,
                  softWrap: false,
                  strutStyle: tabStrut,
                ),
        ),
      ),
    );
  }
}
