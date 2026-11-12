import 'package:msx/msx_home_futures/msx_widgets/msx_funding_activity.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_contract_index_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_funding_rate_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_risk_fund_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_risk_limits_list.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart';

class MSXJCFuturesInforsPage extends ConsumerStatefulWidget {
  const MSXJCFuturesInforsPage({
    super.key,
    this.index = 0,
    required this.coinType,
    required this.symbol,
  });

  final int index;

  //
  final MSXKlineMarketType coinType;

  //
  final String symbol;

  @override
  ConsumerState<MSXJCFuturesInforsPage> createState() =>
      MSX_JCFuturesInforsPageState();
}

class MSX_JCFuturesInforsPageState extends ConsumerState<MSXJCFuturesInforsPage>
    with SingleTickerProviderStateMixin {
  //
  late TabController _tabController;

  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  String get _symbol {
    return widget.symbol;
  }

  @override
  void initState() {
    super.initState();
    _initUI();
  }

  @override
  void dispose() {
    super.dispose();
    _tabController.dispose();
  }

  void _initUI() {
    _tabController = TabController(
        length: MSXJCFuturesInforsPageType.values.length, vsync: this);
    if (widget.index >= 0 && widget.index <= 4) {
      setState(() {
        _tabController.animateTo(widget.index);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    double tabHeight = 30;
    double indicatorWeight = 8;
    double contentHeight = kJCScreenUtil.screenHeight -
        tabHeight -
        kJCScreenUtil.navBarHeight -
        indicatorWeight;
    final List<Widget> tabs = [];
    for (var element in MSXJCFuturesInforsPageType.values) {
      tabs.add(Tab(
        text: element.title(context),
        height: tabHeight,
      ));
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
            // 合约信息
            title: context.l10n().futures_information,
            bottom: PreferredSize(
                preferredSize: const Size.fromHeight(42),
                child: Container(
                  alignment: Alignment.centerLeft,
                  child: TabBar(
                      onTap: (index) {},
                      controller: _tabController,
                      isScrollable: true,
                      indicator: const MSXJCCustomIndicator(),
                      padding: const EdgeInsets.fromLTRB(10, 10, 0, 0),
                      labelPadding: const EdgeInsets.fromLTRB(11, 0, 11, 0),
                      labelColor: context.cvColors().textFirst,
                      unselectedLabelColor: context.cvColors().textDisable,
                      labelStyle: context.font14().copyWith(
                            fontWeight: MSXFontWeightXT.w500,
                          ),
                      unselectedLabelStyle: context.font14().copyWith(
                            fontWeight: MSXFontWeightXT.w500,
                          ),
                      tabs: tabs),
                ))),
        body: Column(
          children: [
            SizedBox(
              width: kJCScreenUtil.screenWidth,
              height: contentHeight,
              child: TabBarView(
                controller: _tabController,
                children: [
                  // 资金费率
                  MSXJCFuturesFundingRateList(
                    coinType: _coinType,
                    symbol: _symbol,
                  ),
                  // 风险保障基金
                  MSXJCFuturesRiskFundList(
                    coinType: _coinType,
                    symbol: _symbol,
                  ),
                  // 合约指数
                  MSXJCFuturesContractIndexList(
                    coinType: _coinType,
                    symbol: _symbol,
                  ),
                  // 交易规则
                  // 缓存的规则 Tab 只有选中时才允许资金费计时和刷新。
                  MSXFundingTabVisibility(
                    controller: _tabController,
                    index: 3,
                    child: MSXJCFuturesTradingRulesList(
                      coinType: _coinType,
                      symbol: _symbol,
                    ),
                  ),
                  // 风险限额
                  MSXJCFuturesRiskLimitsList(
                    coinType: _coinType,
                    symbol: _symbol,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
