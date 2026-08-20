
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
export 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';

import 'package:msx/msx_biz/msx_wallet/msx_models/msx_maxapy_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_app_recommend_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_kas_statistic_model.dart';
export 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
export 'package:msx/msx_futures/msx_models/msx_futures_model.dart';

extension on MSXFinanceRepository {

  // 获取理财产品列表
  String get _financeProductPath => '/ex/spot/balance/public/finance/product';
  // 根据ID查询理财产品
  // String get _financeProductIdPath => '/ex/spot/balance/public/finance/product/id';
  // 可用余额
  String get _balanceBalancesPath => "/ex/spot/balance/balances";
  // 持仓数据
  String get _productPositionPath => "/ex/spot/balance/finance/product-position";
  // 下单
  String get _financeOrderPath => "/ex/spot/order/finance/order";
  // 获取所有币种折算价格
  String get _priceCurrencyPath => "/ex/spot/balance/public/price/currency/convert";
  // 币种配置
  // String get _currenciesPath => "/ex/spot/balance/public/currencies";
  // 获取用户某个产品的收益
  String get _financeProductInterestPath => '/ex/spot/balance/finance/product-interest';
  // 获取KAS的历史数据
  String get _kasStatisticPath => '/ex/spot/balance/public/finance/product/kas-statistic';
  // 获取最大 apy，有值就显示入口
  String get _productAppMaxApyPath => '/ex/spot/balance/public/finance/product/app/max-apy';
  // 推荐产品
  String get _productAppRecommendPath => '/ex/spot/balance/public/finance/product/app/recommend';
  // 云算力币种导航栏
  String get _hashCurrencyPath => '/ex/spot/balance/public/finance/product/hash/currency';

}

extension MSXFuturesRepositoryPledgeMine on MSXFinanceRepository {

  // 获取理财产品列表
  Future<MSXJCFinanceProductResp?> getFinanceProductList({
    // 可选的
    bool? available,
    // 币种
    String? currency,
    // 产品大类：ALL ,SAVINGS ， STAKING ， HASH_RATE
    required MSXJCFinanceCategoryType categories,
    // 期限: ALL, FIX, FLEXIBLE
    MSXJCFinanceDurationType? duration,
    // 产品类型 DEMAND_SAVING, HASH_RATE, LAUNCH_POOL, NONE, POS_STAKING, RUSH, TIME_SAVING
    MSXJCFinanceProductType? financeProductType,
    //
    int fromPage = 1,
    // Default value : 10
    int limit = 20,
    // 匹配我的资产
    bool? matchMyAssets,
    // launch pool 的我的质押池
    bool? myStaked,
    // 是否被推荐
    bool? recommended,
    // 年化排序
    bool? sortByApy,
    // 收益币种
    String? interestCurrency,
    ///已订购的产品
    bool? subscribed,
    int? launchpoolStatus
  }) async {
    var params = {
      "categories" : categories.value,
      "limit" : "$limit",
      "fromPage": "$fromPage"
    };
    if (available != null) {
      params["available"] = available.toString();
    }
    if (currency != null) {
      params["currency"] = currency;
    }
    if (duration != null) {
      params["duration"] = duration.value;
    }
    if (financeProductType != null) {
      params["financeProductType"] = financeProductType.value;
    }
    if (matchMyAssets != null) {
      params["matchMyAssets"] = matchMyAssets.toString();
    }
    if (myStaked != null) {
      params["myStaked"] = myStaked.toString();
    }
    if (recommended != null) {
      params["recommended"] = recommended.toString();
    }
    if (sortByApy != null) {
      params["sortByApy"] = sortByApy.toString();
    }
    if (interestCurrency != null) {
      params["interestCurrency"] = interestCurrency;
    }
    if (subscribed != null) {
      params["subscribed"] = subscribed.toString();
    }
    if (launchpoolStatus != null) {
      params["launchpoolStatus"] = launchpoolStatus.toString();
    }
    final result = await MSXRequest().get(path: _financeProductPath, queryParameters: params);
    return result == null ? null : MSXJCFinanceProductResp.fromJson(result);
  }

  // 根据ID查询理财产品
  // - 理财宝（按币种维度排列）
  // categories=SAVING
  // currency={usdt}
  // - 新币挖矿（按groupid 组合）
  // categories=STAKING
  // financeProductType=LAUNCH_POOL
  // groupId={123456}
  // - 质押挖矿（按币种维度排列）
  // categories=STAKING
  // financeProductType=POS_STAKING
  // currency={usdt}
  // - 云算力（不排列，可以看成一个产品就是一列）
  // categories=HASH_RATE
  // financeProductType=HASH_RATE
  // productId = {123}
  Future<MSXJCFinanceProductItem?> getFinanceProductById({
    MSXJCFinanceCategoryType? categories,
    String? currency,
    MSXJCFinanceProductType? financeProductType,
    String? groupId,
    String? productId,
  }) async {
    Map<String, dynamic> params = {};
    if (categories != null) {
      params["categories"] = categories.value;
    }
    if (currency != null) {
      params["currency"] = currency;
    }
    if (financeProductType != null) {
      params["financeProductType"] = financeProductType.value;
    }
    if (groupId != null) {
      params["groupId"] = groupId;
    }
    if (productId != null) {
      params["productId"] = productId;
    }
    final result = await MSXRequest().get(path: _financeProductPath, queryParameters: params);
    final items = result["items"];
    if (items is List && items.isNotEmpty) {
      return MSXJCFinanceProductItem.fromJson(items.first);
    }
    return null;
  }

  // 获取币种资产
  Future<MSXSpotCoinAmountModel?> getCoinAmount({List<String>? coinName}) async {
    final result = await MSXRequest().get(path: _balanceBalancesPath, queryParameters: null);
    return result == null ? null : MSXSpotCoinAmountModel.fromJson(result);
  }

  // 获取持仓数据
  Future<Decimal> getProductPosition({
    required int productId
  }) async {
    var params = {
      "productId" : "$productId",
    };
    final result = await MSXRequest().get(path: _productPositionPath, queryParameters: params);
    return result == null ? 0.decimal : "$result".decimal;
  }

  // 申购下单
  Future<int?> orderFinanceOrder({
    required int productId,
    required Decimal amount,
    required String currency,
    Decimal? stakingAmount,
    String? stakingCurrency,
  }) async {
    var params = {
      "bizId": DateTime.now().millisecondsSinceEpoch,
      "productId": "$productId",
      "type": "SUBSCRIBE",
      "amount": amount,
      "currency": currency,
    };
    if (stakingAmount != null) {
      params["stakingAmount"] = stakingAmount;
    }
    if (stakingCurrency != null) {
      params["stakingCurrency"] = stakingCurrency;
    }
    final result = await MSXRequest().post(path: _financeOrderPath, data: params);
    return result is int ? result : null;
  }

  // 获取所有币种折算价格
  Future<Map?> getCurrencyConvert({
    String? converts = "usd,btc",
  }) async {
    var params = {
      "converts" : converts,
    };
    final result = await MSXRequest().get(path: _priceCurrencyPath, queryParameters: params);
    return result is Map ? result : null;
  }

  // 获取用户某个产品的收益
  Future<Decimal> getFinanceProductInterest({
    required String productId,
  }) async {
    var params = {
      "productId" : productId,
    };
    final result = await MSXRequest().get(path: _financeProductInterestPath, queryParameters: params);
    return result == null ? 0.decimal : "$result".decimal;
  }

  // 获取KAS的历史数据
  Future<List<MSXJCKasStatisticModel>> getkasStatisticList() async {
    final result = await MSXRequest().get(path: _kasStatisticPath, queryParameters: null);
    if (result is List) {
      return result.map((e) => MSXJCKasStatisticModel.fromJson(e)).toList();
    } else {
      return [];
    }
  }

  Future<MSXJCAppMaxApyModel?> getProductAppMaxApyList({
    required int? currencyId
  }) async {
    var params = {
      "currencyId" : currencyId,
    };
    final result = await MSXRequest().get(path: _productAppMaxApyPath, queryParameters: params);
    return result == null ? null : MSXJCAppMaxApyModel.fromJson(result);
  }

  Future<MSXJCAppRecommendModel?> getProductAppRecommendPath({
    required int? currencyId
  }) async {
    var params = {
      "currencyId" : currencyId,
    };
    final result = await MSXRequest().get(path: _productAppRecommendPath, queryParameters: params);
    return result == null ? null : MSXJCAppRecommendModel.fromJson(result);
  }

  // 云算力币种导航栏
  Future<List<dynamic>> getHashCurrencyList() async {
    final result = await MSXRequest().get(
        path: _hashCurrencyPath, queryParameters: null);
    if (result is List) {
      return result;
    } else {
      return [];
    }
  }

}

// 理财申购接口提示（lokalise平台翻译)
// SUCCESS(comment:"成功"),
// @Tag(2)
// FINANCE_ORDER_001(comment:"重复请求"),
// @Tag(3)
// FINANCE_ORDER_002(comment:"资金不足"),
// @Tag(4)
// FINANCE_ORDER_003(comment:"理财产品额度已满"),
// @Tag(5)
// FINANCE_ORDER_004(comment:"持仓不足"),
// @Tag(6)
// FINANCE_ORDER_005(comment:"不支持操作"),
// @Tag(7)
// FINANCE_ORDER_086(comment:"持仓超过个人上限"),
// @Tag(8)
// FINANCE_ORDER_007(comment:"下单额度不满足要求"),
// @Tag(9)
// FINANCE_ORDER_008(comment:"抢购未开启"),
// @Tag(10)
// FINANCE_ORDER_009(comment:"当日清算中"),
// @Tag(11)
// FINANCE_ORDER_010(comment:"仅限新手购买"),
// @Tag(12)
// FINANCE_ORDER_012(comment:"申购条件不满足");
