import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_buy_coin_view.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_list_child_view.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_list_trade_view.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_event_funds_history_list_view.dart';

class MSXSpotFundsHistoryMainPage extends StatefulWidget {
  const MSXSpotFundsHistoryMainPage({Key? key, required this.tag}) : super(key: key);

  final MSXSpotFundsHistoryTag tag;

  @override
  State<MSXSpotFundsHistoryMainPage> createState() => MSX_SpotFundsHistoryMainPageState();
}

class MSX_SpotFundsHistoryMainPageState extends State<MSXSpotFundsHistoryMainPage>
    with TickerProviderStateMixin {
  late TabController _tabController;

  final _tabItems = [
    MSXSpotFundsHistoryTag.Deposit,
    MSXSpotFundsHistoryTag.Withdraw,
    MSXSpotFundsHistoryTag.MSXTransfer,
    // MSXSpotFundsHistoryTag.ExchangeXT,
    // MSXSpotFundsHistoryTag.OTCBuy,
    // MSXSpotFundsHistoryTag.NFT,
    MSXSpotFundsHistoryTag.Trade,
    MSXSpotFundsHistoryTag.Distribute,
    if (Global.channelConfigModel?.appConfig?.hideWealthManagement == false) MSXSpotFundsHistoryTag.Financial,
    MSXSpotFundsHistoryTag.launchpad,
    // MSXSpotFundsHistoryTag.StakingLending,
    // MSXSpotFundsHistoryTag.Event,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabItems.length, vsync: this);
    final index = _tabItems.indexOf(widget.tag);
    _tabController.animateTo(index);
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
          // Expanded(
          //     child:
          //     TabBarView(
          //         controller: _tabController,
          //         children: _tabItems
          //             .map((e) => MSXKeepAliveWrapper(
          //                   child: e == MSXSpotFundsHistoryTag.OTCBuy
          //                       ? const MSXSpotFundsHistoryBuyCoinView()
          //                       : e == MSXSpotFundsHistoryTag.Trade
          //                           ? const MSXSpotFundsHistoryListTradeView()
          //                           : MSXSpotFundsHistoryListChildView(tag: e),
          //                 ))
          //             .toList())
          // ),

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
      case MSXSpotFundsHistoryTag.OTCBuy:
        return const MSXSpotFundsHistoryBuyCoinView();
      case MSXSpotFundsHistoryTag.Trade:
        return const MSXSpotFundsHistoryListTradeView();
      default:
        return MSXSpotFundsHistoryListChildView(tag: tag);
    }
  }
}
