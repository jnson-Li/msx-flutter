import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';

class MSXFuturesRepository {
  MSXFuturesRepository({required this.type}) {
    _api = type.futuresTypeApi();
    switch (type) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
        _topDomain = 'app';
        break;
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        _topDomain = MSXAppInfoManager().getFuturesDemoTopDomain();
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _topDomain = 'app';
        break;
    }
  }

  /// 合约类型
  final MSXKlineMarketType type;

  // 路经相关
  late String _topDomain;
  late String _api;
  final String _version = 'ex';
  final String _marketPath = 'market';
  final String _userPath = 'user';
  final String _tradePath = 'trade';

  String getTopDomain() => _topDomain;

  String getApi() => _api;

  /// 市场 api 路径
  String get _futuresMarket => '/$_version/$_api/$_marketPath/public';

  /// 用户 api 路经
  String get _futuresUser => '/$_version/$_api/$_userPath';

  /// 交易 api 路径
  String get _futuresTrade => '/$_version/$_api/$_tradePath';

  // MARK: - MARKET

  /// 获取交易对的最新成交信息
  Future<List<MSXFuturesTrade>?> deal(
      {required String symbol, required int num}) async {
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/deal',
        queryParameters: {'symbol': symbol, 'num': num});
    if (result is List) {
      return result.map((e) => MSXFuturesTrade.fromJson(e)).toList();
    }
    return null;
  }

  /// 获取指定交易对的行情信息
  Future<MSXFuturesTicker?> ticker({required String symbol}) async {
    if (symbol.isNullOrEmpty) {
      symbol = "btc_usdt";
    }
    final result = await MSXRequest().get(
        path: '$_futuresMarket/q/ticker', queryParameters: {'symbol': symbol});
    return result != null ? MSXFuturesTicker.fromJson(result) : null;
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
      }) async {
    final result =
        await MSXRequest().get(path: '$_futuresMarket/q/kline', queryParameters: {
      'symbol': symbol,
      'interval': interval,
      'startTime': startTime,
      'endTime': endTime,
      'limit': limit,
      'timezone': timezone,
    });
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

  // 收藏交易对列表
  Future<List<String>?> collectionList() async {
    final result = await MSXRequest().get(path: '$_futuresUser/user/collection/list', topDomain: _topDomain, apiErrorHandler: (error) => true);
    if (result is List) {
      return result.map((e) => e.toString()).toList();
    }
    return null;
  }

  /// 取消收藏交易对
  Future<bool?> collectionCancel({required String symbol}) async {
    final result = await MSXRequest().post(path: '$_futuresUser/user/collection/cancel', data: {'symbol': symbol});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 收藏交易对
  Future<bool?> collectionAdd({required String symbol}) async {
    final result = await MSXRequest().post(path: '$_futuresUser/user/collection/add', data: {'symbol': symbol});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 获取合约listerKey
  // Future<String?> listenKey() async {
  //   final result = await MSXRequest().get(
  //     path: '$_futuresUser/user/listen-key',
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
    final result = await MSXRequest().get(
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
    final result = await MSXRequest().get(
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
    final result = await MSXRequest()
        .get(path: '$_futuresTrade/order/trade-list', queryParameters: params);
    return result != null ? MSXFuturesTradeInfoPaging.fromJson(result) : null;
  }
}
