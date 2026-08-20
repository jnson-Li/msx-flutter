import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';

/// 股票Tickers数据的全局共享Map
class MSXSharedStocksTickersMap extends GetxController {
  final RxMap<String, MSXTickerModel> tickersDataMapShared = <String, MSXTickerModel>{}.obs;
}