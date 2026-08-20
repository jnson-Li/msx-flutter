import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_asset_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_calc_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_order_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_trade_setting_model.dart';

class MSXOnChainTradeRepository {
  /// 获取交易对详情
  //String get _getMarketTokenDetail => "/cedefi/public/api/ex/market/token/detail";

  /// 预创建订单
  //String get _requestOrderCalc => "/cedefi/private/api/ex/order/calc";

  /// 创建订单
  //String get _requestOrderCreate => "/cedefi/private/api/ex/order/create";

  /// 获取资产列表
  //String get _getOnChainAssetList => "/cedefi/private/api/ex/asset/list";

  /// 获取链上资产持仓列表
  //String get _getOnChainAssetPositionList => "/cedefi/private/api/ex/asset/positions/list";

  /// 获取订单列表
  //String get _getOrderList => "/cedefi/private/api/ex/order/list";

  /// 交易设置
  //String get _getTradeSettings => "/cedefi/private/api/ex/user/trade/settings";

  /// 获取交易设置
  Future<MSXOnChainTradeSettingModel?> getOnChainTradeSettings(
      String chain) async {
    // final resultJson = await MSXRequest().get(
    //   path: _getTradeSettings,
    //   queryParameters: {'chain': chain},
    //   isBehaviorTracker: true,
    // ).onError((error, stackTrace) {
    //   // logger.e(error.toString());
    // });
    // return resultJson == null
    //     ? null
    //     : MSXOnChainTradeSettingModel.fromJson(resultJson);
    return null;
  }

  /// 更新交易设置
  /// slippage 滑点百分比
  /// priorityLevel 优先级别 1:普通 2:快速 3:极速
  Future putOnChainTradeSettings(
    String chain, {
    String? slippage,
    int? priorityLevel,
  }) async {
    Map<String, dynamic>? requestMap = {};
    if (slippage != null) {
      requestMap['slippage'] = slippage;
      // 暂时不区分下单方向、订单类型，所以四个值都设置为一样
      requestMap['LimitOrderSlippage4Buy'] = slippage;
      requestMap['LimitOrderSlippage4Sell'] = slippage;
      requestMap['MarketOrderSlippage4Buy'] = slippage;
      requestMap['MarketOrderSlippage4Sell'] = slippage;
    }
    if (priorityLevel != null) {
      requestMap['priorityLevel'] = priorityLevel;
    }
    requestMap['chain'] = chain;

    // final resultJson = await MSXRequest().put(
    //   path: _getTradeSettings,
    //   data: requestMap,
    //   isBehaviorTracker: true,
    // ).onError((error, stackTrace) {
    //   // logger.e(error.toString());
    // });
    // return resultJson;
    return null;
  }

  /// 预创建订单
  /// chain 区块链名称
  /// symbol 代币
  /// address 代币合约地址
  /// orderType 订单类型 1: 市价 2:限价
  /// direction 方向 1: 买入 2:卖出
  /// orderAmount 订单金额
  /// valueInUsdt USDT价值
  /// tokenQuantity Token数量（代币数量）
  Future<MSXOnChainCalcOrderModel?> requestOrderCalc(
      {required String chain,
      required String symbol,
      required String address,
      required int orderType,
      required int direction,
      String? orderAmount,
      String? valueInUsdt,
      String? tokenQuantity}) async {
    final requestMap = {
      'chain': chain,
      'symbol': symbol,
      'address': address,
      'orderType': orderType,
      'direction': direction,
    };

    if (orderAmount != null) {
      requestMap['orderAmount'] = orderAmount;
    }

    if (valueInUsdt != null) {
      requestMap['valueInUsdt'] = valueInUsdt;
    }

    if (tokenQuantity != null) {
      requestMap['tokenQuantity'] = tokenQuantity;
    }
    // final resultJson = await MSXRequest().post(
    //   path: _requestOrderCalc,
    //   data: requestMap,
    //   apiErrorHandler: (error) => true,
    //   isBehaviorTracker: true,
    // );
    // return resultJson == null
    //     ? null
    //     : MSXOnChainCalcOrderModel.fromJson(resultJson);
    return null;
  }

  /// 创建订单
  /// chain 区块链名称
  /// symbol 代币
  /// address 代币合约地址
  /// orderType 订单类型 1: 市价 2:限价
  /// direction 方向 1: 买入 2:卖出
  /// orderAmount 订单金额 （买入必填）
  /// tokenQuantity token 数量（卖出必填）
  Future requestOrderCreate({
    required String chain,
    required String symbol,
    required String address,
    required int orderType,
    required int direction,
    String? orderAmount,
    String? tokenQuantity,
    String? minAmountOut,
  }) async {
    final requestMap = {
      'chain': chain,
      'symbol': symbol,
      'address': address,
      'orderType': orderType,
      'direction': direction,
    };

    if (orderAmount != null) {
      requestMap['orderAmount'] = orderAmount;
    }

    if (tokenQuantity != null) {
      requestMap['tokenQuantity'] = tokenQuantity;
    }

    if (minAmountOut != null) {
      requestMap['minAmountOut'] = minAmountOut;
    }

    // final resultJson = await MSXRequest().post(
    //   path: _requestOrderCreate,
    //   data: requestMap,
    //   isBehaviorTracker: true,
    //   apiErrorHandler: (error) => true,
    // );
    // return resultJson;
    return null;
  }

  /// 获取资产列表
  Future<List<MSXSpotAssetModel>?> getOnChainAssetList() async {
    // final resultJson = await MSXRequest()
    //     .get(path: _getOnChainAssetList)
    //     .onError((error, stackTrace) {
    //   logger.e(error.toString());
    // });
    // if (resultJson is List) {
    //   return resultJson.map((e) => MSXSpotAssetModel.fromJson(e)).toList();
    // }
    return [];
  }

  /// 获取资产持仓列表
  Future<List<MSXOnChainAssetModel>?> getOnChainAssetPositionList() async {
    // final resultJson = await MSXRequest().get(
    //   path: _getOnChainAssetPositionList,
    //   isBehaviorTracker: false,
    //   apiErrorHandler: (error) {
    //     return true;
    //   },
    // ).onError((error, stackTrace) {
    //   logger.e(error.toString());
    // });
    // if (resultJson is List) {
    //   return resultJson.map((e) => MSXOnChainAssetModel.fromJson(e)).toList();
    // }
    return [];
  }

  /// 查询委托单
  /// entrustType 委托类型 current:当前委托 history:历史委托
  /// chain 区块链名称
  /// symbol 代币
  /// address 代币合约地址
  Future<List<MSXOnChainOrderModel>?> getOnChainTradeEntrust(
      {String? chain,
      String? symbol,
      String? address,
      int? pageNum,
      int? pageSize,
      required MSXOnChainEntrustType entrustType}) async {
    final requestMap = {
      'type': entrustType.value,
      'pageNum': pageNum ?? 1,
      'pageSize': pageSize ?? 100,
    };

    if (chain != null) {
      requestMap['chain'] = chain;
    }
    if (symbol != null) {
      requestMap['symbol'] = symbol;
    }
    if (address != null) {
      requestMap['address'] = address;
    }

    // try {
    //   final resultJson = await MSXRequest().get(
    //     queryParameters: requestMap,
    //     path: _getOrderList,
    //     isBehaviorTracker: false,
    //   );
    //   final items = resultJson["items"];
    //   if (items is List) {
    //     return items.map((e) => MSXOnChainOrderModel.fromJson(e)).toList();
    //   }
    //   return [];
    // } catch (e) {
    // }
    return null;
  }

  /// 查询委托单
  /// entrustType 委托类型 current:当前委托 history:历史委托
  /// chain 区块链名称
  /// symbol 代币
  /// address 代币合约地址
  Future<MSXOnChainOrderResponse?> getOnChainHistoryOrder(
      {String? chain,
      String? symbol,
      String? address,
      int? pageNum,
      int? pageSize,
      required MSXOnChainEntrustType entrustType}) async {
    final requestMap = {
      'type': entrustType.value,
      'pageNum': pageNum ?? 1,
      'pageSize': pageSize ?? 100,
    };

    if (chain != null) {
      requestMap['chain'] = chain;
    }
    if (symbol != null) {
      requestMap['symbol'] = symbol;
    }
    if (address != null) {
      requestMap['address'] = address;
    }

    // try {
    //   final resultJson = await MSXRequest().get(
    //     queryParameters: requestMap,
    //     path: _getOrderList,
    //   );
    //
    //   return MSXOnChainOrderResponse.fromJson(resultJson);
    // } catch (e) {
    // }
    return null;
  }
}
