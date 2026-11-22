import 'package:msx/msx_apis/msx_on_chain/msx_on_chain_trade_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';

class MSXOnChainHistoryOrderController extends GetxController {
  static const String onChainHistoryOrderListUpdate =
      'onChainHistoryOrderListUpdate';

  List<MSXOnChainOrderModel> listData = [];

  int pageNo = 1;
  int pageSize = 20;

  bool hasNext = true;
  bool isLoading = true;

  String chain;
  String chainCoinSymbol;
  String symbol;
  String address;

  MSXOnChainHistoryOrderController(
      {required this.chain, required this.chainCoinSymbol, required this.symbol, required this.address});

  MSXOnChainTradeRepository tradeRepository = MSXOnChainTradeRepository();

  Future<void> loadData(bool isRefresh) async {
    if (isRefresh) {
      pageNo = 1;
    } else {
      pageNo++;
    }

    MSXOnChainOrderResponse? response = await tradeRepository.getOnChainHistoryOrder(
      entrustType: MSXOnChainEntrustType.history,
      // chain: chain,
      // symbol: symbol,
      // address: address,
      pageNum: pageNo,
      pageSize: pageSize,
    );

    if (isRefresh) {
      listData.clear();
    }
    if (response?.items?.isNotEmpty ?? false) {
      listData
          .addAll(response?.items ?? []);
    }
    isLoading = false;
    hasNext =
        listData.length < (response?.total ?? 0);

    update([onChainHistoryOrderListUpdate]);
  }
}
