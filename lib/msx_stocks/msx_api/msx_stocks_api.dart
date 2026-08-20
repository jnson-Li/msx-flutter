import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_model/msx_stocks_plate.dart';
import 'package:msx/msx_quota/msx_data/msx_quota_prefs.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_balance_model.dart';

class MSXStocksApi {
  //获取股票币种列表
  static Future<MSXCurrencyConfigVersion?> getStockCoinConfig({String? version}) async {
    // try {
    //   Map<String, dynamic> params = {};
    //   if (version != null) {
    //     params['version'] = version;
    //   }
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/balance/public/currencies',
    //     queryParameters: params,
    //   );
    //
    //   if (result is Map<String, dynamic>) {
    //     return MSXCurrencyConfigVersion.fromJson(result);
    //   }
    //   return null;
    // } catch (e) {}

    return null;
  }

  //获取股票交易对列表
  static Future<MSXSpotMarketConfigVersion?> getStocksSymbolList({String? version}) async {
    // try {
    //   Map<String, dynamic> params = {};
    //   if (version != null) {
    //     params['version'] = version;
    //   }
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/market/public/symbol',
    //     queryParameters: params,
    //   );
    //   if (result is Map<String, dynamic>) {
    //     return MSXSpotMarketConfigVersion.fromJson(result);
    //   }
    // } catch (e) {}

    return null;
  }

  static Future<MSXStockStateModel?> getStateSymbol(String symbol) async {
    // try {
    //   Map<String, dynamic> params = {};
    //   params['symbol'] = symbol;
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/market/public/equity/state',
    //     queryParameters: params,
    //   );
    //   if (result is Map<String, dynamic>) {
    //     return MSXStockStateModel.fromJson(result);
    //   }
    // } catch (e) {}

    return null;
  }

  static Future<MSXStockTransferLimit?> getStockTransferLimit() async {
    // try {
    //   final result = await MSXRequest().post(
    //     path: '/ex/spot/fund/equity/transfer/limit',
    //   );
    //   if (result is Map<String, dynamic>) {
    //     return MSXStockTransferLimit.fromJson(result);
    //   }
    // } catch (e) {}

    return null;
  }

  //获取股票交易对24H ticker
  static Future<List<MSXStocksTicker24h>> getStocks24HTicker() async {
    // try {
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/market/public/ticker/24h',
    //   );
    //   if (result is List) {
    //     return result.map((e) => MSXStocksTicker24h.fromJson(e)).toList();
    //   }
    // } catch (e) {}

    return [];
  }

  //当前挂单查询-限价，市价
  static Future<List<MSXSpotOrderInfo>?> getTradeEntrust(
      {required MSXBizType bizType, String symbol = ""}) async {
    // final resultJson = await MSXRequest()
    //     .get(path: "/ex/equity/order/open-order", queryParameters: {"symbol": symbol});
    // if (resultJson is List) {
    //   return resultJson.map((e) => MSXSpotOrderInfo.fromJson(e)).toList();
    // }
    return null;
  }

  /// 股票资产
  static Future<List<MSXStockAsset>?> getStockAssetData() async {
    // final result = await MSXRequest().get(path: "/ex/equity/balance/balances");
    // return result == null ? null : MSXWalletStockViewModel.fromJson(result).assets;
    return null;
  }

  /// 股票资产
  static Future<MSXStockAllProperty?> getStockAllProperties() async {
    // final result = await MSXRequest().get(path: "/ex/equity/market/public/global/config");
    // return result == null ? null : MSXStockAllProperty.fromJson(result);
    return null;
  }

  static Future<MSXStocksTicker24h?> getStockTicker(String symbol) async {
    // try {
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/market/public/ticker/24h',
    //     queryParameters: {'symbol': symbol},
    //   );
    //   if (result is List) {
    //     return result.map((e) => MSXStocksTicker24h.fromJson(e)).toList().firstOrNull;
    //   }
    // } catch (e) {}

    return null;
  }

  /// 股票兑换汇率接口，USDT-HKD
  static Future<double?> getCurrencyPrice(String from, String to) async {
    // try {
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/balance/public/price/currency/$from/convert/$to',
    //   );
    //   return (result as num).toDouble();
    // } catch (e) {}

    return null;
  }

  /// 股票兑换列表
  static Future<MSXStockConvertModel?> getStockConvertData() async {
    // try {
    //   final result = await MSXRequest().get(
    //     path: '/ex/equity/balance/exchange/currency/list',
    //   );
    //   if (result is Map) {
    //     return MSXStockConvertModel.fromJson(result);
    //   }
    // } catch (e) {}

    return null;
  }

  /// 股票兑换列表
  static Future<bool?> stockExchange({
    required String from,
    required String to,
    required String amount,
  }) async {
    // try {
    //   Map<String, dynamic> map = {};
    //
    //   map['bizId'] = DateTime.now().millisecondsSinceEpoch;
    //   map['currency'] = from;
    //   map['toCurrency'] = to;
    //   map['amount'] = amount;
    //
    //   final result = await MSXRequest().post(
    //     path: '/ex/equity/balance/exchange',
    //     data: map,
    //   );
    //   return true;
    // } catch (e) {}

    return false;
  }

  /// 收藏列表
  static Future<List<String>> getSymbolStar() async {
    // try {
    //   final result = await MSXRequest().get(path: '/ex/equity/account/symbol-star/list');
    //   if (result is List) {
    //     return result.map((e) => e.toString()).toList();
    //   }
    // } catch (e) {}

    return [];
  }

  /// 获取股票分区列表
  static Future<List<MSXStocksPlate>> getStocksPlateList() async {
    // final result = await MSXRequest().get(path: "/ex/equity/market/public/plate");
    // if (result is List) {
    //   List<MSXStocksPlate> values = result.map((e) => MSXStocksPlate.fromJson(e)).toList();
    //   return values;
    // }
    return [];
  }

  ///加入收藏/取消收藏，未登录时加入本地缓存，登录状态时请求接口 type:0 -> 存储 ; 1 -> 移除
  static Future changeOptional(String symbol, {required int type}) async {
    if (MSXUserInfoManager().isLogin()) {
      if (type == 0) {
        await addSymbolStar(symbol: symbol);
      } else {
        await deleteSymbolStar(symbol: symbol);
      }
    } else {
       MSXQuotaPrefs.setSymbolOptional(symbol, type: type);
    }
  }

  /// 加入收藏
  static Future<void> addSymbolStar({required String symbol}) async {
    // await MSXRequest()
    //     .post(path: '/ex/equity/account/symbol-star/add', queryParameters: {'symbol': symbol});
  }

  /// 取消收藏
  static Future<void> deleteSymbolStar({required String symbol}) async {
    // await MSXRequest().delete(path: '/ex/equity/account/symbol-star/cancel/$symbol');
  }

  /// 修改收藏列表(上面的变体)
  static Future<dynamic> editFavSymbolList(List<String> symbols) async {
    // var postStr = symbols.joinToString(separator: ',');
    // var result = await MSXRequest()
    //     .post(path: '/ex/equity/account/symbol-star/edit', data: {'symbols': postStr});
    // return result;
    return null;
  }

  /// k线数据
  static Future<List<MSXSpotKline>?> getKline({
    required String symbol,
    required String interval,
    int? startTime,
    int? endTime,
    int? limit = 500,
  }) async {
    // final result = await MSXRequest().get(path: '/ex/equity/market/public/kline', queryParameters: {
    //   'symbol': symbol,
    //   'interval': interval,
    //   'startTime': startTime,
    //   'endTime': endTime,
    //   'limit': limit,
    // });
    // if (result is List) {
    //   return result.map((e) => MSXSpotKline.fromJson(e, symbol: symbol, interval: interval)).toList();
    // }
    return null;
  }

  /// 深度信息
  static Future<MSXSpotDepth?> getDepth({required String symbol, int? limit}) async {
    // final result = await MSXRequest().get(
    //     path: '/ex/equity/market/public/depth',
    //     queryParameters: {'symbol': symbol, 'limit': limit});
    // return result != null ? MSXSpotDepth.fromJson(result, symbol: symbol) : null;
    return null;
  }

  static Future<List<MSXSpotTrade>?> tradeRecent({required String symbol, int? limit}) async {
    // final result = await MSXRequest().get(
    //     path: '/ex/equity/market/public/trade/recent',
    //     queryParameters: {'symbol': symbol, 'limit': limit});
    // if (result is List) {
    //   return result.map((e) => MSXSpotTrade.fromJson(e, symbol: symbol)).toList();
    // }
    return null;
  }

  /// 股票账户开户前置验证
  static Future<MSXStockAuthModel?> getAuthInfo() async {
    // final result = await MSXRequest().post(
    //     path: '/ex/equity/account/user/checkOpenAccount', queryParameters: {'platform': 'FFC'});
    // return result != null ? MSXStockAuthModel.fromJson(result) : null;
    return null;
  }

  /// 提交人工地址认证审核记录
  static Future<MSXStockAuthModel?> postAddressHumanAuth(
      {required int countryId,
      required String countryCode,
      required String addressDetailed,
      required List<Map<String, String>> images}) async {
    final result = await MSXRequest().post(path: '/ex/user/user/kyc/v2/address/human-auth', data: {
      'countryId': countryId,
      'countryCode': countryCode,
      'addressDetailed': addressDetailed,
      'addressAuthImages': images
    });
    return result != null ? MSXStockAuthModel.fromJson(result) : null;
  }
}
