import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_list_child_view.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_list_trade_view.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';

/// 路由参数：值为 `0` 时隐藏充值、提现 Tab（币币现货入口），缺失或其他值都展示。
const spotFundsHistoryDepositWithdrawQuery = 'depositWithdraw';

bool spotFundsHistoryIncludeDepositWithdraw(String? queryValue) => queryValue != '0';

/// 币币现货已不承接充提，从币币现货进入时不展示充值、提现。
@visibleForTesting
List<MSXSpotFundsHistoryTag> spotFundsHistoryTabs(
        {bool includeDepositWithdraw = true}) =>
    [
      if (includeDepositWithdraw) MSXSpotFundsHistoryTag.Deposit,
      if (includeDepositWithdraw) MSXSpotFundsHistoryTag.Withdraw,
      MSXSpotFundsHistoryTag.MSXTransfer,
      // MSXSpotFundsHistoryTag.ExchangeXT,
      // MSXSpotFundsHistoryTag.NFT,
      MSXSpotFundsHistoryTag.Trade,
      // MSXSpotFundsHistoryTag.Distribute,
      MSXSpotFundsHistoryTag.launchpad,
      // MSXSpotFundsHistoryTag.Event,
    ];

/// 路由带入未展示的 Tab 时回到第一个 Tab。
@visibleForTesting
int spotFundsHistoryInitialIndex(List<MSXSpotFundsHistoryTag> tabs, MSXSpotFundsHistoryTag tag) {
  final index = tabs.indexOf(tag);
  return index < 0 ? 0 : index;
}

class MSXSpotFundsHistoryMainPage extends StatefulWidget {
  const MSXSpotFundsHistoryMainPage(
      {Key? key,
      required this.tag,
      this.includeDepositWithdraw = true,
      this.product = MSXSpotProduct.spot})
      : super(key: key);

  final MSXSpotFundsHistoryTag tag;
  final bool includeDepositWithdraw;

  /// 决定「交易记录」走币币/RWA 成交接口；充值 Tab 在 RWA 时附带 `bizType=16`。
  final MSXSpotProduct product;

  @override
  State<MSXSpotFundsHistoryMainPage> createState() => MSX_SpotFundsHistoryMainPageState();
}

class MSX_SpotFundsHistoryMainPageState extends State<MSXSpotFundsHistoryMainPage>
    with TickerProviderStateMixin {
  late TabController _tabController;

  late final _tabItems = spotFundsHistoryTabs(
      includeDepositWithdraw: widget.includeDepositWithdraw);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabItems.length, vsync: this);
    _tabController.animateTo(spotFundsHistoryInitialIndex(_tabItems, widget.tag));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: MSXJCAppBar(
        title: context.l10n().wallet_title_funding_history,
      ),
      body: DefaultTabController(
        length: _tabItems.length,
        child: Column(mainAxisSize: MainAxisSize.max, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                controller: _tabController,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                // indicatorWeight: 2,
                // indicator: indic,
                indicator: const MSXJCCustomIndicator(),
                labelStyle: context.font14().copyWith(
                    fontWeight: MSXFontWeightXT.medium, color: context.cvColors().textFirst),
                unselectedLabelStyle: context.font14().copyWith(
                    fontWeight: MSXFontWeightXT.medium, color: context.cvColors().textSecond),
                isScrollable: true,
                tabs: _tabItems.map((e) => Tab(text: e.name(context), height: 40)).toList(),
                labelPadding: const EdgeInsets.fromLTRB(0, 0, MSXUIConstants.px_16, 0)),
          ),
          const SizedBox(height: 1),
          Expanded(
              child: TabBarView(
                  controller: _tabController,
                  children: _tabItems.map((e) => MSXKeepAliveWrapper(child: _buildHistoryView(e))).toList()
              )
          ),
        ]),
      ),
    );
  }
  // 私有辅助方法
  Widget _buildHistoryView(MSXSpotFundsHistoryTag tag) {
    switch (tag) {
      case MSXSpotFundsHistoryTag.Trade:
        return MSXSpotFundsHistoryListTradeView(product: widget.product);
      default:
        return MSXSpotFundsHistoryListChildView(
          tag: tag,
          product: widget.product,
        );
    }
  }
}
