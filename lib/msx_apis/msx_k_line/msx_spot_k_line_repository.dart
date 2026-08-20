import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

class MSXSpotRepository {
  final String _spotV4Market = '/ex/spot/market';

  final String _spotV4Account = '/ex/spot/account';

  final String _spotV4Balance = '/ex/spot/balance';

  final String _spotV4Order = '/ex/spot/order';

  /// 盘前交易最新价格
  String get _preOrderPrice => '/ex/spot/market/public/pre-order/price';

  /// 盘前交易深度
  String get _preDepth => '/ex/spot/market/public/depth/pre';

  // MARK: - MARKET

  /// 服务器时间
  Future<int?> time() async {
    try {
      final result = await MSXRequest().get(path: '$_spotV4Market/public/time');
      return result['serverTime'];
    } catch (e) {
    }
    return null;
  }

  /// 查询币种ticker
  Future<MSXTickerModel?> symbolTicker({required String symbol}) async {
    final result = await MSXRequest().get(
        path: '$_spotV4Market/public/ticker/24h',
        queryParameters: {'symbol': symbol});
    MSXSpotTicker24h spotTicker24h = MSXSpotTicker24h.fromJson(result[0]);
    return spotTicker24h.toTickerModel();
  }

  /// 查询集合竞价币对最新价格
  Future getCallAuctionOrderTickerPrice() async {
    final result = await MSXRequest().get(path: _preOrderPrice);
    logger.i(result);
  }

  /// 查询近期成交列表
  Future<List<MSXSpotTrade>?> tradeRecent(
      {required String symbol, int? limit}) async {
    final result = await MSXRequest().get(
        path: '$_spotV4Market/public/trade/recent',
        queryParameters: {'symbol': symbol, 'limit': limit});
    if (result is List) {
      return result.map((e) => MSXSpotTrade.fromJson(e, symbol: symbol)).toList();
    }
    return null;
  }

  /// 24h统计行情
  Future<List<MSXSpotTicker24h>?> tickers24hFromCache() async {
    return MSXSpotTickerCacheManager().get24HTickerFromCache();
  }

  /// 24h统计行情
  Future<List<MSXSpotTicker24h>?> ticker24h(
      {String? symbol, List<String>? symbols}) async {
    // final result = await MSXRequest().get(
    //     path: '$_spotV4Market/public/ticker/24h',
    //     queryParameters: {'symbol': symbol, 'symbols': symbols});
    // if (result is List) {
    //   return result.map((e) => MSXSpotTicker24h.fromJson(e)).toList();
    // }
    return null;
  }

  /// k线数据
  Future<List<MSXSpotKline>?> kline({
    required String symbol,
    required String interval,
    required int timezone,
    int? startTime,
    int? endTime,
    int? limit = 500,
  }) async {
    final result = await MSXRequest()
        .get(path: '$_spotV4Market/public/kline', queryParameters: {
      'symbol': symbol,
      'interval': interval,
      'startTime': startTime,
      'endTime': endTime,
      'limit': limit,
      'timezone': timezone,
    });
    if (result is List) {
      return result
          .map((e) => MSXSpotKline.fromJson(e, symbol: symbol, interval: interval))
          .toList();
    }
    return null;
  }

  /// 深度信息
  Future<MSXSpotDepth?> depth({required String symbol, int? limit}) async {
    final result = await MSXRequest().get(
        path: '$_spotV4Market/public/depth',
        queryParameters: {'symbol': symbol, 'limit': limit});
    return result != null ? MSXSpotDepth.fromJson(result, symbol: symbol) : null;
  }

  /// 深度信息
  Future<MSXSpotDepth?> getCallActuionDepth(
      {required String symbol, int? limit}) async {
    final result = await MSXRequest().get(
        path: _preDepth, queryParameters: {'symbol': symbol, 'limit': limit});
    return result != null ? MSXSpotDepth.fromJson(result, symbol: symbol) : null;
  }

  // MARK: - ACCOUNT

  /// 收藏列表
  Future<List<MSXSpotSymbolStar>?> getSymbolStar() async {
    final result =
        await MSXRequest().get(path: '$_spotV4Account/symbol-star/list');
    if (result is List) {
      return result.map((e) => MSXSpotSymbolStar(symbol: e)).toList();
    }
    return null;
  }

  /// 加入收藏
  Future<dynamic> addSymbolStar({required String symbol}) async {
    await MSXRequest().post(
        path: '$_spotV4Account/symbol-star/add',
        queryParameters: {'symbol': symbol});
    return;
  }

  /// 取消收藏
  Future<dynamic> deleteSymbolStar({required String symbol}) async {
    await MSXRequest().delete(path: '$_spotV4Account/symbol-star/cancel/$symbol');
    return;
  }

  // MARK: - BALANCE

  /// 获取币种介绍
  Future<MSXCurrencyInfo?> getCurrencyInfo({required String currency}) async {
    final result = await MSXRequest()
        .get(path: '$_spotV4Balance/public/currency-info/$currency');
    return result != null ? MSXCurrencyInfo.fromJson(result) : null;
  }

  /// 是否支持新版本（Coingecko 是否收录）
  Future<bool?> currencySupported({required String currency}) async {
    final result = await MSXRequest().get(
        path: '/ex/price/public/currency/supported',
        queryParameters: {'currency': currency});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 概览和价格变化百分比
  Future<MSXCurrencyOverview?> currencyOverview({required String currency}) async {
    final result =
        await MSXRequest().get(path: '/ex/price/public/currency/price/$currency');
    return result != null ? MSXCurrencyOverview.fromJson(result) : null;
  }

  // MARK: - 板块

  /// 获取所有板块
  Future<List<MSXPlateConfig>?> plate() async {
    final result = await MSXRequest().get(path: '$_spotV4Market/public/plate');
    if (result is List) {
      return result.map((e) => MSXPlateConfig.fromJson(e)).toList();
    }
    return null;
  }

  // MARK: - Order

  /// 当前订单查询
  Future<List<MSXSpotOrderInfo>?> getOpenOrder(
      {String? symbol, String? bizType, String? side}) async {
    final result = await MSXRequest().get(
        path: '$_spotV4Order/open-order',
        queryParameters: {'symbol': symbol, 'bizType': bizType, 'side': side});
    if (result is List) {
      return result.map((e) => MSXSpotOrderInfo.fromJson(e)).toList();
    }
    return null;
  }

  /// 历史订单查询
  Future<MSXSpotOrderInfoPaging?> getHistoryOrder({
    String? symbol,
    String? bizType,
    String? side,
    String? state,
    String? type,
    String? fromId,
    String? direction,
    int? limit,
    int? stratTime,
    int? endTime,
    bool? hiddenCanceled,
  }) async {
    final result = await MSXRequest()
        .get(path: '$_spotV4Order/history-order', queryParameters: {
      'symbol': symbol,
      'bizType': bizType,
      'side': side,
      'state': state,
      'type': type,
      'fromId': fromId,
      'direction': direction,
      'limit': limit,
      'stratTime': stratTime,
      'endTime': endTime,
      'hiddenCanceled': hiddenCanceled,
    });
    return result != null ? MSXSpotOrderInfoPaging.fromJson(result) : null;
  }

  /// 历史成交查询
  Future<MSXSpotTradeInfoPaging?> getTrade({
    String? symbol,
    String? bizType,
    String? orderSide,
    String? orderType,
    String? orderId,
    String? fromId,
    String? direction,
    int? limit,
    int? startTime,
    int? endTime,
  }) async {
    final result =
        await MSXRequest().get(path: '$_spotV4Order/trade', queryParameters: {
      'symbol': symbol,
      'bizType': bizType,
      'orderSide': orderSide,
      'orderType': orderType,
      'orderId': orderId,
      'fromId': fromId,
      'direction': direction,
      'limit': limit,
      'startTime': startTime,
      'endTime': endTime,
    });
    return result != null ? MSXSpotTradeInfoPaging.fromJson(result) : null;
  }
}
