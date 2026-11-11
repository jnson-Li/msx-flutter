import 'package:go_router/go_router.dart';
import 'package:msx/msx_router/msx_generated_typed_params.dart';
import 'package:msx/msx_router/msx_generated_route_paths.dart';

/// 路由参数解析器
/// 提供从查询参数到强类型参数的转换API，无需参数校验
class MSXRouteParameterParser {
  /// 解析现货K线页面参数
  static MSXKlineSpotParams parseKlineSpotParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXKlineSpotParams(
      market: params['market'] ?? '',
      type: params['type'],
    );
  }

  /// 解析合约K线页面参数
  static MSXKlineFuturesParams parseKlineFuturesParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXKlineFuturesParams(
      market: params['market'] ?? '',
      type: params['type'],
    );
  }

  /// 解析福利中心页面参数
  static MSXWelfareCenterParams parseWelfareCenterParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXWelfareCenterParams(
      index: params['index'] != null ? int.tryParse(params['index']!) : null,
    );
  }

  /// 解析行情-现货参数
  static MSXMarketSpotParams parseMarketSpotParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXMarketSpotParams(
      index: params['index'],
    );
  }

  /// 解析现货交易页面参数
  static MSXTradeSpotParams parseTradeSpotParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXTradeSpotParams(
      market: params['market'] ?? '',
      side: params['side'],
    );
  }

  /// 解析现货交易页面参数
  static MSXTradeSpotParams parseTradeStockParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXTradeSpotParams(
      market: params['market'] ?? '',
      side: params['side'],
    );
  }

  /// 解析永续合约交易页面参数
  static MSXFuturesUsdMParams parseFuturesUsdMParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXFuturesUsdMParams(
      market: params['market'],
      side: params['side'],
    );
  }

  /// 解析我的带单主页参数
  static MSXFuturesCopyTradeLeaderParams parseFuturesCopyTradeLeaderParams(
      GoRouterState state) {
    final params = state.queryParams;
    return MSXFuturesCopyTradeLeaderParams(
      type: params['type'],
      accountId: params['accountId'] ?? '',
    );
  }

  /// 解析资金历史记录页面参数
  static MSXWalletsFundingRecordsParams parseWalletsFundingRecordsParams(
      GoRouterState state) {
    final params = state.queryParams;
    return MSXWalletsFundingRecordsParams(
      index: params['index'],
    );
  }

  /// 解析合约订单记录页面参数
  static MSXFuturesHistoryRecordParams parseFuturesHistoryRecordParams(
      GoRouterState state) {
    final params = state.queryParams;
    return MSXFuturesHistoryRecordParams(
      coinType:
          params['coinType'] != null ? int.tryParse(params['coinType']!) : null,
      index: params['index'] != null ? int.tryParse(params['index']!) : null,
    );
  }

  /// 解析充值页面参数
  static MSXDepositParams parseDepositParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXDepositParams(
      currency: params['currency'] ?? '',
    );
  }

  /// 解析划转页面参数
  static MSXTransferParams parseTransferParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXTransferParams(
      from: params['from'] ?? '',
      to: params['to'] ?? '',
      currency: params['currency'] ?? '',
    );
  }

  /// 解析合约信息页面参数
  static MSXFuturesInfoParams parseFuturesInfoParams(GoRouterState state) {
    final params = state.queryParams;
    return MSXFuturesInfoParams(
      symbol: params['symbol'] ?? '',
    );
  }

  /// 通用解析方法 - 根据路由路径解析参数
  static dynamic parseParamsByPath(String path, GoRouterState state) {
    switch (path) {
      case '/kline/spot':
        return parseKlineSpotParams(state);
      case '/kline/futures':
        return parseKlineFuturesParams(state);
      case '/welfare-center':
        return parseWelfareCenterParams(state);
      case '/market/spot':
        return parseMarketSpotParams(state);
      case '/trade/spot':
        return parseTradeSpotParams(state);
      case '/trade/stock':
        return parseTradeSpotParams(state);
      case '/futures/usd-m':
        return parseFuturesUsdMParams(state);
      case '/futures/copy-trade/leader':
        return parseFuturesCopyTradeLeaderParams(state);
      case '/wallets/funding-records':
        return parseWalletsFundingRecordsParams(state);
      case '/futures/history-record':
        return parseFuturesHistoryRecordParams(state);
      case '/deposit':
        return parseDepositParams(state);
      case '/transfer':
        return parseTransferParams(state);
      case '/futures/info':
        return parseFuturesInfoParams(state);
      default:
        return null;
    }
  }

  /// 使用枚举路径解析参数
  static dynamic parseParamsByEnum(
      MSXGeneratedRoutePaths routePath, GoRouterState state) {
    return parseParamsByPath(routePath.path, state);
  }
}
