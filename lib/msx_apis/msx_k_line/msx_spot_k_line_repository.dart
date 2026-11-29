import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_api_paths.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';

class MSXSpotRepository {
  MSXSpotRepository({this.product = MSXSpotProduct.spot});

  final MSXSpotProduct product;
  MSXSpotApiPaths get _paths => MSXSpotApiPaths(product);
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
      logger.e(e);
    }
    return null;
  }

  /// 查询币种ticker
  Future<MSXTickerModel?> symbolTicker({required String symbol}) async {
    final result = await MSXRequest().get(
        path: _paths.ticker24h,
        queryParameters: _paths.ticker24hQuery(symbol: symbol));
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
      return result
          .map((e) => MSXSpotTrade.fromJson(e, symbol: symbol))
          .toList();
    }
    return null;
  }

  /// 24h统计行情
  Future<List<MSXSpotTicker24h>?> tickers24hFromCache() async {
    return MSXSpotTickerCacheManager().get24HTickerFromCache();
  }

  /// RWA 现货交易对配置和 ext_info。只按 symbol 查询，不传 assetType。
  Future<MSXRwaSpotSymbolSnapshot?> rwaSpotSymbol({required String symbol}) async {
    final result = await MSXRequest().get(
      path: '$_spotV4Market/public/symbol',
      queryParameters: {
        'symbol': symbol,
      },
    );
    return MSXRwaSpotSymbolSnapshot.parse(result, symbol);
  }

  /// RWA 现货交易时段。symbolId 来自交易对配置 id，响应里的 data 由请求层拆出。
  Future<MSXRwaSpotSession?> rwaSpotSession({required int symbolId}) async {
    final result = await MSXRequest().get(
      path: msxRwaSpotSessionPath,
      queryParameters: {'symbolId': symbolId},
    );
    return MSXRwaSpotSession.parse(
      result,
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// 24h统计行情。RWA 现货传 [assetType]=1，解析仍走现货 ticker。
  Future<List<MSXSpotTicker24h>?> ticker24h({
    String? symbol,
    List<String>? symbols,
    int? assetType,
  }) async {
    final result = await _ticker24hResult(
      symbol: symbol,
      symbols: symbols,
      assetType: assetType,
    );
    if (result is List) {
      return result.map((e) => MSXSpotTicker24h.fromJson(e)).toList();
    }
    return null;
  }

  /// 24h 原始行情。RWA 列表自己套开盘价，不能走现货 ticker 模型里的开盘价缓存。
  /// [gzip] 为 true 时请求压缩响应，只给 RWA 首屏这类全量行情使用。
  Future<List<Map<String, dynamic>>> ticker24hMaps({
    String? symbol,
    List<String>? symbols,
    int? assetType,
    bool gzip = false,
  }) async {
    final result = await _ticker24hResult(
      symbol: symbol,
      symbols: symbols,
      assetType: assetType,
      gzip: gzip,
    );
    if (result is! List) {
      return [];
    }
    return [
      for (final item in result)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<dynamic> _ticker24hResult({
    String? symbol,
    List<String>? symbols,
    int? assetType,
    bool gzip = false,
  }) {
    final query = {
      'symbol': symbol,
      'symbols': symbols,
      // 不传 assetType 会返回全部品种，币币默认传 0。
      'assetType': assetType ?? msxCryptoSpotAssetType,
    };
    final path = '$_spotV4Market/public/ticker/24h';
    // 仅 RWA 首屏的全量行情开启 gzip（约 106KB 压缩到 11KB），其余调用保持原请求。
    return gzip
        ? MSXRequest().getGzipJson(path: path, queryParameters: query)
        : MSXRequest().get(path: path, queryParameters: query);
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
          .map((e) =>
              MSXSpotKline.fromJson(e, symbol: symbol, interval: interval))
          .toList();
    }
    return null;
  }

  /// 深度信息
  Future<MSXSpotDepth?> depth({required String symbol, int? limit}) async {
    final result = await MSXRequest().get(
        path: '$_spotV4Market/public/depth',
        queryParameters: {'symbol': symbol, 'limit': limit});
    return result != null
        ? MSXSpotDepth.fromJson(result, symbol: symbol)
        : null;
  }

  /// 深度信息
  Future<MSXSpotDepth?> getCallActuionDepth(
      {required String symbol, int? limit}) async {
    final result = await MSXRequest().get(
        path: _preDepth, queryParameters: {'symbol': symbol, 'limit': limit});
    return result != null
        ? MSXSpotDepth.fromJson(result, symbol: symbol)
        : null;
  }

  // MARK: - ACCOUNT

  /// 收藏列表。RWA 现货传 [assetType]=1，不传时币币默认按 0 查询。
  Future<List<MSXSpotSymbolStar>?> getSymbolStar({int? assetType}) async {
    final result = await MSXRequest().get(
      path: '$_spotV4Account/symbol-star/list',
      // 不传 assetType 会混入 RWA 收藏，币币默认传 0。
      queryParameters: {'assetType': assetType ?? msxCryptoSpotAssetType},
    );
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

  /// 取消收藏。单个取消不区分资产类型。
  Future<dynamic> deleteSymbolStar({required String symbol}) async {
    await MSXRequest()
        .delete(path: '$_spotV4Account/symbol-star/cancel/$symbol',
            routeTemplate: '$_spotV4Account/symbol-star/cancel/:symbol');
    return;
  }

  /// 按完整列表覆盖收藏。RWA 现货必须传 [assetType]=1，否则只会改币币收藏。
  Future<void> editSymbolStar({
    required String symbols,
    int? assetType,
  }) async {
    await MSXRequest().post(
      path: '$_spotV4Account/symbol-star/edit',
      data: {
        'symbols': symbols,
        // 不传 assetType 整表覆盖可能影响 RWA 收藏，币币默认传 0。
        'assetType': assetType ?? msxCryptoSpotAssetType,
      },
    );
  }

  // MARK: - BALANCE

  /// 获取币种介绍
  Future<MSXCurrencyInfo?> getCurrencyInfo({required String currency}) async {
    final result = await MSXRequest()
        .get(path: '$_spotV4Balance/public/currency-info/$currency',
            routeTemplate: '$_spotV4Balance/public/currency-info/:currency');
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
  Future<MSXCurrencyOverview?> currencyOverview(
      {required String currency}) async {
    final result = await MSXRequest()
        .get(path: '/ex/price/public/currency/price/$currency',
            routeTemplate: '/ex/price/public/currency/price/:currency');
    return result != null ? MSXCurrencyOverview.fromJson(result) : null;
  }

  // MARK: - 板块

  /// 获取所有板块。RWA 现货传 [assetType]=1。
  Future<List<MSXPlateConfig>?> plate({int? assetType}) async {
    final result = await MSXRequest().get(
      path: '$_spotV4Market/public/plate',
      // 不传 assetType 会返回全部品种，币币默认传 0。
      queryParameters: {'assetType': assetType ?? msxCryptoSpotAssetType},
    );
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
