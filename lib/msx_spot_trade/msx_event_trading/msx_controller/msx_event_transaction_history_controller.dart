import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_event_trade/msx_event_trade_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_trade_model.dart';

class MSXEventTransactionHistoryController extends GetxController {
  final Rx<MSXEventTradeStatsModel?> eventStatsModel = Rx<MSXEventTradeStatsModel?>(null);
  final Rx<MSXEventTradeOrderModel?> historyOrderModel = Rx<MSXEventTradeOrderModel?>(null);
  final RxList<MSXEventTradeOrderData?> historyList = RxList<MSXEventTradeOrderData?>([]);
  final MSXEventTradeRepository _eventTradeRepository = MSXEventTradeRepository();
  final RefreshController refreshController = RefreshController(initialRefresh: false);

  //当日实时统计与阈值快照
  void getOrderStats() async {
    _eventTradeRepository.getOrderStats().then((value) {
      if (value != null) {
        eventStatsModel.value = value;
      }
    });
  }

  void getOpenOrderList({bool isRefresh = false, bool showLoading = false}) {
    if (showLoading) {
      MSXLoading.show();
    }
    String fromId = !isRefresh && historyList.isNotEmpty ? historyList.last?.id?.toString() ?? '' : '';
    _eventTradeRepository
        .getHistoryOrderList(fromId: fromId)
        .then((MSXEventTradeOrderModel? historyOrderModel) {
      if (historyOrderModel != null) {
        if (isRefresh) {
          historyList.clear();
        }
        this.historyOrderModel.value = historyOrderModel;
        historyList.addAll(historyOrderModel.items ?? []);
        if (historyOrderModel.hasNext != true) {
          refreshController.loadNoData();
        }
        if (isRefresh) {
          refreshController.refreshCompleted();
        } else {
          refreshController.loadComplete();
        }
      }
    }).whenComplete(() {
      if (showLoading) {
        MSXLoading.dismiss();
      }
    });
  }
}
