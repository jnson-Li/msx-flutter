import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_horizontal_safe_area.dart';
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
    _tabController.dispose();
    super.dispose();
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
    const double tabHeight = 30;
    final List<Widget> tabs = [];
    for (var element in MSXJCFuturesInforsPageType.values) {
      tabs.add(Tab(
        text: element.title(context),
        height: tabHeight,
      ));
    }
    final tabBar = TabBar(
      controller: _tabController,
      isScrollable: true,
      indicator: const MSXJCCustomIndicator(),
      padding: const EdgeInsetsDirectional.only(start: 9, top: 10),
      labelPadding: const EdgeInsets.symmetric(horizontal: 11),
      labelColor: context.cvColors().textFirst,
      unselectedLabelColor: context.cvColors().textDisable,
      labelStyle: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.w500,
          ),
      unselectedLabelStyle: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.w500,
          ),
      tabs: tabs,
    );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: MSXJCAppBar(title: context.l10n().futures_information),
      // 导航栏以下共用同一内容宽度，让标签、筛选栏和表格对齐。
      // Tab 内容占用剩余高度，底部和侧边安全区由页面统一处理。
      body: MSXHorizontalSafeArea(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 42, child: tabBar),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        MSXJCFuturesFundingRateList(
                          coinType: _coinType,
                          symbol: _symbol,
                        ),
                        MSXJCFuturesRiskFundList(
                          coinType: _coinType,
                          symbol: _symbol,
                        ),
                        MSXJCFuturesContractIndexList(
                          coinType: _coinType,
                          symbol: _symbol,
                        ),
                        MSXJCFuturesTradingRulesList(
                          coinType: _coinType,
                          symbol: _symbol,
                        ),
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
          ),
        ),
      ),
    );
  }
}
