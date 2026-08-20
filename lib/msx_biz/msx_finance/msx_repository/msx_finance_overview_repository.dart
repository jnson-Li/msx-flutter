import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_exceed_model.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';

/// 理财总览接口
class MSXFinanceOverviewRepository {
  /// api 路径
  String get _productPath => '/ex/spot/balance/public/finance/product';

  /// 获取理财产品列表
  String get _productList => _productPath;

  /// 查询理财产品根据ID
  // String get _productInfo => '$_productPath/id';

  /// 查询是否不是新用户
  String get _isNotNewUser => '$_productPath/not-novice';

  /// 查询用户现货资产
  String get _spotBalance => '$_productPath/spot-balance';

  /// 查询产品已经申请的
  // String get _subscribed => '$_productPath/subscribed';

  /// 自动申购开关
  String get _autoPurchase => '/ex/spot/order/finance/auto-subscribe';

  /// 申购/赎回
  String get _addOrder => "/ex/spot/order/finance/order";

  /// 产品持仓
  String get _productPosition => "/ex/spot/balance/finance/product-position";

  /// 条件是否满足（尊享产品）
  String get _checkEligibility => "/ex/spot/order/finance/checkEligibility";

  // v1/spot/balance/finance/exceed-subscribe?productId=15300697


  // 推荐产品
  Future<List<MSXFinanceProductGroup>> recommendProducts({
    required String category,
    String? financeProductType,
  }) async {
    var params = {
      "categories": category,
      "recommended": true,
      "showExclusive": true, //展示尊享产品
      "limit": -1,
      "fromPage": 1,
    };
    if (financeProductType != null) {
      params["financeProductType"] = financeProductType;
    }
    final result = await MSXRequest().get(path: _productList, queryParameters: params);
    try {
      final list = (result["items"] as List).map((e) => MSXFinanceProductGroup.fromMap(e)).toList();
      return list;
    } catch (e) {
      return Future.value([]);
    }
  }

  // 全部产品
  Future<List<MSXFinanceProductGroup>> allProducts({
    required String category,
    bool? matchMyAssets,
    bool? available,
  }) async {
    var params = {
      "categories": category,
      "duration": "ALL",
      "showExclusive": true, //展示尊享产品
      "limit": -1,
      "fromPage": 1,
    };
    if (matchMyAssets == true) {
      params["matchMyAssets"] = true;
    }

    if(available == true){
      params["available"] = true;
    }

    final result = await MSXRequest().get(path: _productList, queryParameters: params);
    try {
      final list = (result["items"] as List).map((e) => MSXFinanceProductGroup.fromMap(e)).toList();
      return list;
    } catch (e) {
      return Future.value([]);
    }
  }
  
  Future<MSXFinanceProductGroup?> getProductGroupByCurrency({
    required String category,
    required String currency,
  }) async {
    var params = {
      "categories": category,
      "currency": currency,
      "limit": -1,
      "fromPage": 1,
    };
    final result = await MSXRequest().get(path: _productList, queryParameters: params);
    try {
      final list = (result["items"] as List).map((e) => MSXFinanceProductGroup.fromMap(e)).toList();
      if (list.isNotEmpty) {
        return list.first;
      }
      return Future.value(null);
    } catch (e) {
      return Future.value(null);
    }
  }

  // 查询用户现货资产
  Future<MSXWalletSpotViewModel> spotBalance() async {
    final uid = MSXUserInfoManager().getUserInfo()?.userId?.toInt() ?? 0;
    var params = {
      "account-id": uid,
      "user-id": uid,
    };
    final result = await MSXRequest().get(path: _spotBalance, queryParameters: params);
    final model = MSXWalletSpotViewModel.fromJson(result);
    return model;
  }

  Future<bool?> isNotNewUser() async {
    // var params = {};
    try {
      final result = await MSXRequest().get(path: _isNotNewUser, queryParameters: {});
      if (result is bool) {
        return result;
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  Future<bool?> autoPurchase({
    required bool enabled,
    required int productId,
  }) async {
    var params = {"enabled": enabled, "productId": productId};
    try {
      final result = await MSXRequest().post(path: _autoPurchase, data: params);
      if (result is bool) {
        return result;
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  // 申购/赎回下单
  /// @param type 申购或者赎回[ SUBSCRIBE, REDEEM ]
  /// @param positionId 持仓 Id,赎回的时候需要
  /// @param amount 数量只有正数,没有负数
  /// @param currency 币种名称
  /// @param isRedeem 是否为赎回
  /// @param reInvest boolean 是否续投
  Future addOrder({
    required int productId,
    required String amount,
    required String currency,
    bool? isRedeem,
    int? positionId,
    bool? reInvest,
  }) async {
    var params = {
      "bizId": DateTime.now().millisecondsSinceEpoch,
      "productId": "$productId",
      "type": isRedeem == true ? "REDEEM" : "SUBSCRIBE",
      "amount": amount,
      "currency": currency,
      "reInvest": reInvest ?? false,
    };
    final result = await MSXRequest().post(path: _addOrder, data: params);
    return result;
  }

  Future<String?> productPosition({
    required int productId,
  }) async {
    var params = {"productId": productId};
    try {
      final result = await MSXRequest().get(path: _productPosition, queryParameters: params);
      if (result is String) {
        return result;
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> checkEligibility({
    required int productId,
  }) async {
    var params = {"productId": productId};
    try {
      final result = await MSXRequest().get(path: _checkEligibility, queryParameters: params);
      return result;
    } catch (error) {
      return null;
    }
  }
}
