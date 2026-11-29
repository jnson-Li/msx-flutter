import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_symbol.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

class MSXFuturesRepository {
  MSXFuturesRepository({
    required this.type,
    this.positionOrderRequest,
    this.orderWebSocketStatus,
  }) {
    _api = type.futuresTypeApi();
    switch (type) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.rwaFutures:
        _topDomain = 'app';
        break;
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        _topDomain = MSXAppInfoManager().getFuturesDemoTopDomain();
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.onChainType:
        _topDomain = 'app';
        break;
    }
  }

  /// 合约类型
  final MSXKlineMarketType type;
  final MSXRequest? positionOrderRequest;
  final String Function()? orderWebSocketStatus;

  // 路经相关
  late String _topDomain;
  late String _api;
  final String _version = 'ex';
  final String _marketPath = 'market';
  final String _userPath = 'user';

  String getTopDomain() => _topDomain;

  String getApi() => _api;

  /// 行情公共路径。RWA 合约详情实测走 `/ex/future-u/market`，交易和用户路径按各自业务段生成。
  String get _futuresMarket =>
      '/$_version/${msxFuturesPublicMarketApi(type)}/$_marketPath/public';

  /// 交易 api 路径
  String get _futuresTrade => '/$_version/$_api/trade';

  // MARK: - MARKET

  /// 获取交易对的最新成交信息
  Future<List<MSXFuturesTrade>?> deal(
      {required String symbol, required int num}) async {
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/deal',
        queryParameters: {'symbol': symbol, 'num': num});
    if (result is List) {
      return result.whereType<Map>().map((e) =>
          MSXFuturesTrade.fromJson(Map<String, dynamic>.from(e))).toList();
    }
    return null;
  }

  /// 获取指定交易对的行情信息
  Future<MSXFuturesTicker?> ticker({required String symbol}) async {
    if (symbol.isNullOrEmpty) {
      if (type == MSXKlineMarketType.rwaFutures) {
        return null;
      }
      symbol = "btc_usdt";
    }
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/ticker', queryParameters: {'symbol': symbol});
    if (result is! Map) {
      return null;
    }
    // RWA 条目在解析时走自己的今开表，这里不再套普通合约今开。
    return MSXFuturesTicker.fromJson(
      Map<String, dynamic>.from(result),
      applyOpenPrice: type != MSXKlineMarketType.rwaFutures,
    );
  }

  /// 单个交易对配置。RWA 的最高、最低、市值和公司名在 `ext_info`。
  Future<MSXRwaFuturesSymbolSnapshot?> symbolDetail({
    required String symbol,
  }) async {
    final result = await MSXRequest().get(
      path: '$_futuresMarket/symbol/detail',
      queryParameters: {'symbol': symbol},
    );
    return msxRwaFuturesSymbolDetailFromResponse(result, symbol);
  }

  /// RWA 合约交易时段。symbolId 是交易对详情的 id，结构和现货 session 相同。
  Future<MSXRwaSpotSession?> rwaContractSession({required int symbolId}) async {
    final result = await MSXRequest().get(
      path: msxRwaFuturesSessionPath,
      queryParameters: {'symbolId': symbolId},
    );
    return MSXRwaSpotSession.parse(
      result,
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// 获取全交易对的行情信息
  Future<List<MSXFuturesTicker>?> tickers() async {
    final result = await MSXRequest().get(path: '$_futuresMarket/q/tickers');
    if (result is List) {
      return result.map((e) => MSXFuturesTicker.fromJson(e)).toList();
    }
    return null;
  }

  /// 获取交易对的k线信息
  Future<List<MSXFuturesKline>?> kline(
      {required String symbol,
      required String interval,
      required int timezone,
      int? startTime,
      int? endTime,
      int? limit = 500,
      String? priceType,
      }) async {
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/kline',
        queryParameters: msxFuturesKlineQueryParameters(
          symbol: symbol,
          interval: interval,
          timezone: timezone,
          startTime: startTime,
          endTime: endTime,
          limit: limit,
          priceType: priceType,
        ));
    if (result is List) {
      return result
          .map((e) => MSXFuturesKline.fromJson(e, interval: interval))
          .toList();
    }
    return null;
  }

  /// 获取交易对的深度信息
  Future<MSXFuturesDepth?> depth(
      {required String symbol, required int level}) async {
    if (symbol.isNullOrEmpty) {
      return null;
    }
    final queryParameters = {'symbol': symbol, 'level': level};
    final result = await MSXRequest().get(
      path: '$_futuresMarket/q/depth',
      queryParameters: queryParameters,
      apiErrorHandler: (error) => true,
    );
    return result != null ? MSXFuturesDepth.fromJson(result) : null;
  }

  /// 获取单个交易对的指数价格
  Future<MSXFuturesMarkIndexPrice?> symbolIndexPrice(
      {required String symbol}) async {
    if (symbol.isNullOrEmpty) {
      if (type == MSXKlineMarketType.rwaFutures) {
        return null;
      }
      symbol = "btc_usdt";
    }
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/symbol-index-price',
        queryParameters: {'symbol': symbol});
    return result != null
        ? MSXFuturesMarkIndexPrice.fromJson(result,
            type: MSXFuturesMarkIndexPriceType.indexPrice)
        : null;
  }

  /// 获取所有交易对的标记价格
  Future<List<MSXFuturesMarkIndexPrice>?> markPrice({String? symbol}) async {
    var queryParameters = {'symbol': symbol};
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/mark-price', queryParameters: queryParameters);
    if (result is List) {
      return result
          .map((e) => MSXFuturesMarkIndexPrice.fromJson(e,
              type: MSXFuturesMarkIndexPriceType.markPrice))
          .toList();
    }
    return null;
  }

  /// 获取板块信息
  Future<List<MSXPlateConfig>?> plateList({bool isDelivery = true}) async {
    final result = await MSXRequest().get(
        path: '$_futuresMarket/plate/list',
        queryParameters: {'isDelivery': isDelivery}
    );
    if (result is List) {
      late List<MSXPlateConfig> values = result.map((e) => MSXPlateConfig.fromJson(e)).toList();
      return values;
    }
    return null;
  }

  // MARK: - USER

  /// 收藏接口的 assetType 参数；币本位、模拟盘没有该需求，返回 null。
  Map<String, String>? get _collectionAssetTypeQuery {
    final assetType = msxFuturesAssetTypeForMarketKey(type.futuresMarketKey());
    return assetType == null ? null : {'assetType': assetType};
  }

  /// 自选复用普通合约接口，RWA 列表通过 assetType 区分。
  String get _collectionPath => '/ex/$_api/$_userPath/user/collection';

  // 收藏交易对列表
  Future<List<String>?> collectionList() async {
    final result = await MSXRequest().get(
        path: '$_collectionPath/list', topDomain: _topDomain,
        // 币合约传 0、RWA 传 1；币本位、模拟盘保持原请求。
        queryParameters: _collectionAssetTypeQuery,
        apiErrorHandler: (error) => true);
    if (result is List) {
      return result.map((e) => e.toString()).toList();
    }
    return null;
  }

  /// 取消收藏交易对
  Future<bool?> collectionCancel({required String symbol}) async {
    final result = await MSXRequest().post(path: '$_collectionPath/cancel',
        data: {'symbol': symbol, ...?_collectionAssetTypeQuery});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 收藏交易对
  Future<bool?> collectionAdd({required String symbol}) async {
    final result = await MSXRequest().post(path: '$_collectionPath/add',
        data: {'symbol': symbol, ...?_collectionAssetTypeQuery});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 获取合约listerKey
  // Future<String?> listenKey() async {
  //   final result = await MSXRequest().get(
  //     path: '${type.futuresApiPath('user')}/user/listen-key',
  //     apiErrorHandler: (error) => true,
  //     isBehaviorTracker: true
  //   );
  //   return result;
  // }

  // MARK: - Position

  /// 获取交易对[symbol]或全部交易对的持仓信息
  Future<List<MSXFuturesPosition>?> positionList(
      {String? symbol,
      bool welfareAccountVersion = false,
      bool isDelivery = true,
      bool isPredict = true}) async {
    final result = await (positionOrderRequest ?? MSXRequest()).get(
        path: '$_futuresTrade/position/list',
        apiErrorHandler: (error) => true,
        queryParameters: {
          'symbol': symbol,
          'welfareAccountVersion': welfareAccountVersion,
          'isDelivery': isDelivery,
          'isPredict': isPredict
        });
    if (result is List) {
      return result.map((e) => MSXFuturesPosition.fromJson(e)).toList();
    }
    return null;
  }

  // MARK: - Order

  /// 查询全部委托
  Future<MSXFuturesOrderPaging?> orderEntrustList(
      {String? symbol,
      String? type,
      String? state,
      int? page,
      int? size,
      int? startTime,
      int? endTime,
      bool? forceClose,
      bool? welfareAccount}) async {
    Map<String, dynamic> params = {
      'type': type,
      'state': state,
    };
    if (symbol != null) {
      params['symbol'] = symbol;
    }
    if (page != null) {
      params['page'] = page;
    }
    if (size != null) {
      params['size'] = size;
    }
    if (startTime != null) {
      params['startTime'] = startTime;
    }
    if (endTime != null) {
      params['endTime'] = endTime;
    }
    if (forceClose != null) {
      params['forceClose'] = forceClose;
    }
    if (welfareAccount != null) {
      params['welfareAccount'] = welfareAccount;
    }
    final result = await (positionOrderRequest ?? MSXRequest()).get(
      path: '$_futuresTrade/order-entrust/list',
      queryParameters: params,
      apiErrorHandler: (error) => true,
    );
    return result != null ? MSXFuturesOrderPaging.fromJson(result) : null;
  }

  /// 查询成交明细
  Future<MSXFuturesTradeInfoPaging?> tradeList(
      {String? symbol,
      int? orderId,
      int? page,
      int? size,
      int? startTime,
      int? endTime,
      bool? welfareAccount}) async {
    var params = {
      'symbol': symbol,
      'orderId': orderId,
      'page': page,
      'size': size,
      'startTime': startTime,
      'endTime': endTime,
    };
    if (welfareAccount != null) {
      params['welfareAccount'] = welfareAccount;
    }
    final result = await (positionOrderRequest ?? MSXRequest())
        .get(path: '$_futuresTrade/order/trade-list', queryParameters: params);
    return result != null ? MSXFuturesTradeInfoPaging.fromJson(result) : null;
  }
}
