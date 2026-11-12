import 'package:msx/msx_home_futures/msx_widgets/msx_funding_activity.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_index.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_risk_fund.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_risk_limits.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page_fee.dart';

class MSXFuturesInformationTabPage extends StatelessWidget {
  //是否显示切换交易对
  final bool showSelect;

  //交易对
  final String symbol;

  //fapi或dapi，合约类型
  final String futuresTypeApi;

  //合约指数列表的参数，interval
  final String interval;

  final Color? textLabelColor;
  final Color? lineLabelColor;
  final Color? unselectedTextLabelColor;

  const MSXFuturesInformationTabPage({super.key,
    required this.showSelect,
    required this.symbol,
    required this.futuresTypeApi,
    required this.interval,
    this.textLabelColor,
    this.lineLabelColor,
    this.unselectedTextLabelColor});

  @override
  Widget build(BuildContext context) {
    List<Widget> tabs = []; //tab指示器
    List<Widget> bodyList = []; //tab指示器下面的内容Widget

    tabs.add(Tab(text: context
        .l10n()
        .futures_funding_fee_history, height: 30));
    tabs.add(
        Tab(text: context
            .l10n()
            .futures_risk_protection_fund, height: 30));
    tabs.add(Tab(text: context
        .l10n()
        .futures_contract_index, height: 30));
    tabs.add(Tab(text: context
        .l10n()
        .futures_trading_rules, height: 30));
    tabs.add(Tab(text: context
        .l10n()
        .futures_risk_limits, height: 30));

    bodyList.add(MSXFuturesInformationTabPageFee(
        showSelect: showSelect,
        symbol: symbol,
        futuresTypeApi: futuresTypeApi));
    bodyList.add(MSXFuturesInformationTabPageRiskFund(
        showSelect: showSelect,
        symbol: symbol,
        futuresTypeApi: futuresTypeApi));
    bodyList.add(MSXFuturesInformationTabPageIndex(
      showSelect: showSelect, symbol: symbol, futuresTypeApi: futuresTypeApi,
      interval: interval,
    ));
    // 旧独立信息页同样按 DefaultTabController 的选择暂停隐藏的资金费行。
    bodyList.add(MSXFundingTabVisibility(
      index: 3,
      child: MSXFuturesInformationTabPageTradingRules(
        showSelect: showSelect,
        symbol: symbol,
        futuresTypeApi: futuresTypeApi,
      ),
    ));
    bodyList.add(MSXFuturesInformationTabPageRiskLimits(
        showSelect: showSelect,
        symbol: symbol,
        futuresTypeApi: futuresTypeApi));

    return DefaultTabController(
      // 标签数量
        length: tabs.length,
        child: Scaffold(
            appBar: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                // 多个标签时滚动加载
                isScrollable: true,
                // 标签指示器的颜色
                indicatorColor: lineLabelColor ?? context.cvColors().main,
                // 标签的颜色
                labelColor: textLabelColor ?? context.cvColors().textFirst,
                // 未选中标签的颜色
                unselectedLabelColor: unselectedTextLabelColor ?? context.cvColors().textDisable,
                // 指示器的大小
                indicatorSize: TabBarIndicatorSize.label,
                // 指示器的权重，即线条高度
                indicatorWeight: 3.0,
                // 未选择样式
                unselectedLabelStyle: const TextStyle(fontSize: 14),
                // 选择的样式
                labelStyle: const TextStyle(fontSize: 14),
                tabs: tabs
            ),
            // 标签页所对应的页面
            body: TabBarView(children: bodyList)));
  }
}
