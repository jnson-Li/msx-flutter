import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';

/// 共享内存中的现货 Ticker Map
class MSXSharedFutureTickersMap extends GetxService {
  final RxMap<String, MSXTickerModel> tickersDataMapShared =
      RxMap<String, MSXTickerModel>(<String, MSXTickerModel>{});
}
