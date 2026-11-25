
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_infors_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_futures/msx_pages/msx_futures_history_page.dart';

class MSXJCFuturesRouters {
  // 合约历史订单列表界面
  static const futuresHistoryRecordPage = "/futures/history-record";
  // 合约信息
  static const futuresInforsPage = "/futures/infors";

  //
  static String historyRecordPage({
    required MSXKlineMarketType coinType,
    String index = "0",
  }) {
    return "$futuresHistoryRecordPage?coinType=${coinType.value}&index=$index";
  }
  //
  static String inforsPage({
    required MSXKlineMarketType coinType,
    required String symbol,
    String index = "0",
  }) {
    return "$futuresInforsPage?coinType=${coinType.value}&symbol=$symbol&index=$index";
  }

  static final routerList = [
    GoRoute(
      path: futuresHistoryRecordPage,
      builder: (context, state) {
        final coinTypeValue = state.queryParams['coinType'];
        final index = state.queryParams['index']?.toInt() ?? 0;
        final coinType = MSXKlineMarketType.fromString(
          coinTypeValue,
        ) ?? MSXKlineMarketType.uType;
        return MSXJCFuturesHistoryPage(
          coinType: coinType,
          index: index,
        );
      },
    ),
    GoRoute(
      path: futuresInforsPage,
      builder: (context, state) {
        final symbol = state.queryParams['symbol'] ?? "";
        final coinTypeValue = state.queryParams['coinType'];
        final index = state.queryParams['index']?.toInt() ?? 0;
        final coinType = MSXKlineMarketType.fromString(coinTypeValue) ?? MSXKlineMarketType.uType;
        return MSXJCFuturesInforsPage(
          symbol: symbol,
          coinType: coinType,
          index: index,
        );
      },
    ),
  ];
}
