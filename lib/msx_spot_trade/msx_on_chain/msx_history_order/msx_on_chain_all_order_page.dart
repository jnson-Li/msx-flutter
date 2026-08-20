import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_history_order/msx_history_order_controller.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_history_order/msx_widget/msx_on_chain_history_order_item.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXOnChainAllOrderPage extends StatefulWidget {
  MSXOnChainAllOrderPage({
    super.key,
    required this.chain,
    required this.chainCoinSymbol,
    required this.symbol,
    required this.address,
  });

  String chain;
  String chainCoinSymbol;
  String symbol;
  String address;

  @override
  MSXOnChainAllOrderPageState createState() => MSXOnChainAllOrderPageState();
}

class MSXOnChainAllOrderPageState extends State<MSXOnChainAllOrderPage>
    with SingleTickerProviderStateMixin {
  late MSXOnChainHistoryOrderController controller;

  late RefreshController refreshController;

  @override
  void initState() {
    MSXOnChainTracker.trackNormalEvent('OnChain历史委托页面初始化');

    super.initState();
    refreshController = RefreshController(initialRefresh: false);
    controller = Get.put(MSXOnChainHistoryOrderController(
        chain: widget.chain, chainCoinSymbol: widget.chainCoinSymbol, symbol: widget.symbol, address: widget.address));
    controller.loadData(true);
  }
  @override
  void dispose() {
    MSXOnChainTracker.trackNormalEvent('OnChain历史委托页面销毁');

    Get.delete<MSXOnChainHistoryOrderController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().on_chain_trade_history_order_title,
      ),
      body: LifecycleWrapper(
          onLifecycleEvent: onLifecycleEvent, child: _getBody()),
    );
  }

  void onLifecycleEvent(LifecycleEvent event) {
    MSXOnChainTracker.trackPageView('OnChain历史委托页面生命周期: $event');
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  Widget _getBody() {
    return GetBuilder<MSXOnChainHistoryOrderController>(
      id: MSXOnChainHistoryOrderController.onChainHistoryOrderListUpdate,
        builder: (logic) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SmartRefresher(
              enablePullUp: controller.hasNext,
              enablePullDown: true,
              onRefresh: () async {
                await controller.loadData(true);
                refreshController.refreshCompleted();
              },
              onLoading: () async {
                await controller.loadData(false);
                refreshController.loadComplete();
              },
              controller: refreshController,
              child: controller.isLoading
                  ? const MSXSpotTraderListShimmerWidget()
                  : controller.listData.isEmpty
                  ? const MSXEmptyDataWidget()
                  : ListView.builder(
                shrinkWrap: true,
                itemCount: controller.listData.length,
                itemBuilder: (context, index) {
                  return MSXOnChainHistoryOrderItem(
                    order: controller.listData[index],
                  );
                },
              ),
            ),
          );
        });
  }
}
