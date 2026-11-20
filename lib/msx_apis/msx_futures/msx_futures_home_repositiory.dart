import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_status.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_funding_rates_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_index_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_fund_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_limits_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_power_info_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_share_contact_model.dart';
import 'package:msx/msx_futures/msx_models/msx_rwa_contract_types.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_order_result.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_coin_adl_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';

import 'package:msx/msx_biz/msx_futures/msx_models/msx_futures_tradeinfo.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_balance_bills.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_tips_config_model.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';

export 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
export 'package:msx/msx_futures/msx_models/msx_futures_model.dart';
export 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

const int kRequestSize = 20;
const int kRequestSizeMax = 1000;

/// 合约交易前缀。RWA 走 U 本位网关下的专属 `/trade/rwa/*` 路由。
String futuresTradePath(MSXKlineMarketType type) =>
    type.futuresApiPath('trade');

/// 下单接口路径。普通合约保留原接口，RWA 按接口文档走 `/rwa/order/create`。
String futuresOrderCreatePath(MSXKlineMarketType type) =>
    '${futuresTradePath(type)}/order/create';

/// 追单接口路径。RWA 标识已包含在交易前缀中，后缀只追加订单路由。
String futuresFollowUpOrderPath(MSXKlineMarketType type) =>
    type == MSXKlineMarketType.rwaFutures
        ? '${futuresTradePath(type)}/order/follow-up'
        : '${futuresTradePath(type)}/order/follow-up';

/// RWA 行情复用 U 本位市场接口，assetType 用于限定 RWA 数据集。
Map<String, dynamic> futuresMarketAssetTypeParams(
  MSXKlineMarketType type,
) =>
    type == MSXKlineMarketType.rwaFutures
        ? const {'assetType': 'rwa'}
        : const {};

/// RWA 单笔平仓必须明确以只减仓方式提交；其他市场保持既有默认值。
String? futuresCloseReduceOnly(MSXKlineMarketType type) =>
    type == MSXKlineMarketType.rwaFutures ? 'true' : null;

/// 构造下单业务参数。RWA 合约不接受体验金/来源字段或数字资产类型扩展字段。
Map<String, dynamic> buildFuturesOrderCreateParams({
  required MSXKlineMarketType type,
  required String symbol,
  required String orderSide,
  required String orderType,
  required String origQty,
  required String positionSide,
  required String timeInForce,
  String? specId,
  String? welfareClose,
  String? price,
  String? marketOrderLevel,
  String? reduceOnly,
  String? isFastClose,
  bool? useMsxFee,
  Map<String, String>? stopPLParams,
}) {
  final isRwa = type == MSXKlineMarketType.rwaFutures;
  final params = <String, dynamic>{
    'symbol': symbol,
    'orderSide': orderSide,
    'orderType': orderType,
    'origQty': MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty)),
    'positionSide': positionSide,
    'timeInForce': timeInForce,
  };
  if (!isRwa && specId != null) params['specId'] = specId;
  if (!isRwa && welfareClose != null) params['welfareClose'] = welfareClose;
  if (price != null) params['price'] = price;
  if (marketOrderLevel != null) params['marketOrderLevel'] = marketOrderLevel;
  if (reduceOnly != null) params['reduceOnly'] = reduceOnly;
  if (!isRwa && isFastClose != null) params['sourceType'] = '1001';
  if (useMsxFee != null) params['useMsxFee'] = useMsxFee;
  if (!isRwa && orderType == 'MARKET' &&
      ((orderSide == 'SELL' && positionSide == 'LONG') ||
          (orderSide == 'BUY' && positionSide == 'SHORT'))) {
    params['sourceType'] = '1001';
  }
  if (stopPLParams != null) params.addAll(stopPLParams);
  if (isRwa) {
    // RWA 下单的禁用字段在最后统一清理，避免其他参数包意外覆盖进来。
    for (final key in const [
      'specId',
      'welfareClose',
      'sourceType',
      'assetType',
      'coType',
      'stockType',
      'instrumentId',
    ]) {
      params.remove(key);
    }
  }
  return params;
}

/// 成功信封可省略余额列表，结构错误交给交易页作为刷新失败处理。
List<MSXFuturesBalanceModel> parseFuturesTradingBalanceList(Object? result) {
  if (result == null) return [];
  if (result is! List) {
    throw const FormatException('Expected futures balance list');
  }
  return result.map((row) {
    final balance = _parseFuturesTradingBalanceRow(row);
    if (balance.coin.trim().isEmpty) {
      throw const FormatException('Missing futures balance coin');
    }
    return balance;
  }).toList();
}

MSXFuturesBalanceModel parseFuturesTradingBalanceDetail(Object? result) =>
    _parseFuturesTradingBalanceRow(result ?? <String, dynamic>{});

MSXFuturesBalanceModel _parseFuturesTradingBalanceRow(Object? row) {
  if (row is! Map<String, dynamic>) {
    throw const FormatException('Expected futures balance object');
  }
  return MSXFuturesBalanceModel.fromMap(row);
}

/// 全量持仓解析失败必须作为失败上报，不能伪装成空快照触发缓存过期清仓。
List<MSXFuturesPositionModel> parseFuturesPositionSnapshot(Object? result) {
  try {
    if (result is! List) throw const FormatException('Expected position list');
    return result.map((item) {
      final row = Map<String, dynamic>.from(item as Map);
      final symbol = row['symbol'];
      final side = row['positionSide'];
      final quantity = Decimal.tryParse('${row['positionSize']}');
      if (symbol is! String || symbol.trim().isEmpty ||
          side is! String || side.trim().isEmpty || quantity == null) {
        throw const FormatException('Invalid position identity or quantity');
      }
      MSXFuturesRefreshDiagnostics.log('position.http.updated-time', {
        'symbol': symbol,
        'side': side,
        ...MSXFuturesRefreshDiagnostics.positionUpdatedTimeMetadata(row),
      });
      return MSXFuturesPositionModel.fromMap(row);
    }).toList();
  } catch (error) {
    // 类型转换异常可能包含字段原文，只输出异常类型和结构信息。
    MSXFuturesRefreshDiagnostics.log('position.http.parse-error', {
      'responseType': result.runtimeType,
      'count': result is List ? result.length : null,
      'errorType': error.runtimeType,
    });
    throw const FormatException('Invalid futures position snapshot');
  }
}

bool liqEntrustHasNext = false;

extension on MSXFuturesRepository {
  String get _topDomain => getTopDomain();
  // String get _topDomain => "www";

  String get _api => getApi();

  /// api 路径
  String get _userPath => type.futuresApiPath('user');

  /// 与 Web 保持一致：共用的用户配置、协议及奖励接口不追加 RWA 段。
  String get _sharedUserPath => '/ex/$_api/user';

  String get _marketPath => type == MSXKlineMarketType.rwaFutures
      ? '/ex/future-u/market/public'
      : '/ex/$_api/market/public';

  String get _tradePath => futuresTradePath(type);

  String get _ctPath => type.futuresApiPath('ct');

  // 跟单path
  String get _futureCopyUrl => '/ex/future-u/copytrading';

  // MARK: - USER
  ///
  String get _userStepRate => '$_sharedUserPath/user/step-rate/getUserStepRate';

  /// 所有币种余额列表
  String get _allBalanceList => '$_userPath/balance/list';

  /// 单个币种余额
  String get _coinBalance => '$_userPath/balance/detail';

  /// 是否是特邀用户
  String get _powerInfo => '$_sharedUserPath/power/info';

  /// 所有交易对的杠杆分层
  String get _allSymbollLeverList => '$_marketPath/leverage/bracket/list';

  /// 单个交易对的杠杆分层
  // String get _symbolLeverBracket => '$_userPath/leverage/bracket/detail';
  String get _marketSymbolLeverBracket => '$_marketPath/leverage/bracket/detail';

  /// 可用体验金券
  String get _validCoupons => '$_sharedUserPath/welfare/future-coupon';

  /// 用户是否开通合约信息
  String get _isOpenFutures => '$_userPath/account/info';

  /// 开通合约
  String get _openFutures => '$_userPath/account/open';

  /// 开通合约是否需要推荐码
  String get _openCheckRegion => '$_sharedUserPath/account/region';

  /// 开通预测合约
  String get _openPridictFutures => '$_sharedUserPath/account/agreement/agree-predict';

  /// 是否已阅读预测合约协议
  String get _isReadPredictProtocol => '$_sharedUserPath/account/agreement/is-open-predict';

  /// 是否已阅读风险告知书
  String get _isReadRiskBook => '$_sharedUserPath/notice/has-view-notice/INNOVATION_PLATE';

  /// 请求阅读风险告知书
  String get _readRiskBook => '$_sharedUserPath/notice/view-notice/INNOVATION_PLATE';

  /// 领取模拟奖励
  String get _balanceMockReceive => '$_sharedUserPath/balance-mock/receive';

  /// 获取模拟奖励列表
  String get _balanceMockConfig => '$_sharedUserPath/balance-mock/config';

  // MARK: - MARKET
  /// 获取币种配置信息
  String get _allSymbolList => '$_marketPath/symbol/list';

  /// 资金费率
  String get _fundRate => '$_marketPath/q/funding-rate';

  /// 全币种行情
  String get _allCoinTicker => '$_marketPath/q/tickers';

  /// 指数价格
  String get _allIndexPrice => '$_marketPath/q/index-price';

  /// 单个交易对的行情
  String get _coinTicker => '$_marketPath/q/ticker';

  /// 指数价格
  String get _indexPrice => '$_marketPath/q/symbol-index-price';

  /// 标记价格
  String get _allMarkPrice => '$_marketPath/q/mark-price';

  ///
  String get _markPrice => '$_marketPath/q/symbol-mark-price';

  /// 市场提示配置
  String get _marketTipsConfig => '/ex/app/public/market-tips-config';

  /// 获取板块信息
  // String get _plateList => '$_marketPath/plate/list';

  /// MARK: - TRADE

  /// 持仓列表
  String get _positionList => '$_tradePath/position/list';

  /// 获取持仓ADL信息 （自动减仓）
  String get _getPositionAdl => '$_tradePath/position/adl';

  // 全部平仓
  String get _closeAllPositions => '$_tradePath/position/close-all';

  // 修改保证金
  String get _modifyMargin => '$_tradePath/position/margin';

  /// 修改持仓类型
  String get _updatePositionType => '$_tradePath/position/change-type';

  /// 调整持仓杠杆倍数
  String get _updatePositionLever => '$_tradePath/position/adjust-leverage';

  // 查询杠杆模式 设置杠杆模式，简约-高级
  // 杠杆模式是共用用户设置；具体仓位杠杆调整仍走 RWA 交易接口。
  String get _leverageModePath => '/ex/$_api/trade/position/leverage-mode';

  // 一键平仓
  String get _positionCloseAll => '$_tradePath/position/close-all';

  // 查询仓位开仓均价变更历史
  String get _copyTradeBillList => '$_tradePath/position/position-bill-list';

  // 仓位历史
  String get _positionHistory => '$_tradePath/position/list-history';

  /// 下单&反手下单
  String get _createOrder => futuresOrderCreatePath(type);

  // 计划委托下单
  String get _createPlanOrder => '$_tradePath/entrust/create-plan';

  // 撤销订单
  String get _cancelOrder => '$_tradePath/order/cancel';

  // 撤销指定交易对的所有订单
  String get _cancelAllOrder => '$_tradePath/order/cancel-all';

  // 跟踪委托下单
  String get _createTrackOrder => '$_tradePath/entrust/create-track';

  /// 查询全部跟踪委托
  String get _trackList => '$_tradePath/entrust/track-list';

  // 撤销所有跟踪委托
  String get _cancelAllTrack => '$_tradePath/entrust/cancel-all-track';

  // 撤销单个跟踪委托
  String get _cancelTrack => '$_tradePath/entrust/cancel-track';

  /// 查询全部委托 限价市价
  String get _entrustList => '$_tradePath/order-entrust/list';

  ///web 强平委托
  String get _liqEntrust => '$_tradePath/order/list-history';

  // 撤销委托
  String get _cancelEntrust => '$_tradePath/order-entrust/cancel';

  // 撤销所有委托
  String get _cancelAllEntrust => '$_tradePath/order/cancel-all';

  // 撤销所有计划委托
  String get _cancelAllPlanEntrust => '$_tradePath/entrust/cancel-all-plan';

  /// 止盈止损订单
  String get _stopProfitLossList => '$_tradePath/entrust/profit-list';

  // 创建止盈止损
  String get _createStopProfitLoss => '$_tradePath/entrust/create-profit';
  // 修改止盈止损
  String get _updateStopProfitLoss => '$_tradePath/entrust/update-profit-stop';

  // 撤销止盈止损
  String get _cancelStopPL => '$_tradePath/entrust/cancel-profit-stop';
  // 撤销所有止盈止损
  String get _cancelAllStopPL => '$_tradePath/entrust/cancel-all-profit-stop';
  // 撤销所有止盈止损
  String get _cancelBatchStopPL => '$_tradePath/entrust/batch/cancel-profit-stop';
  //
  String get _accountUrl => '/ex/spot/account/';

  /// MARK: - COPYTRADE
  // // 当前带单列表
  String get _currentLeaderList => '$_ctPath/copy-trade/leader-order-list';
  // 当前跟单列表
  // String get _currentFollowerList => '$_ctPath/copy-trade/follower-order-list';

  // 创建/修改跟单止盈止损
  String get _updateCopyTradeStopPL => '$_ctPath/copy-trade/update-profit-stop';
  // 带单/跟单平仓
  // String get _closeCopyTrade => '$_ctPath/copy-trade/close';
  // 带单/跟单平仓
  String get _closeCopyTrade => '$_futureCopyUrl/close-order';
  // 用户资金相关
  String get _shareTemplate => '$_userPath/share/template';
  // 获取交易对币种
  String get _symbolCoinsPath => '$_marketPath/symbol/coins';
  // 跟踪委托历史列表
  String get _trackListHistory => '$_tradePath/entrust/track-list-history';
  // 自动减仓
  String get _autoDeleverageHistory => '$_userPath/auto-deleverage/history';
  // 仓位接管
  String get _takerOverListHistory => '$_userPath/taker-over/list';
  // 计划委托
  String get _planListHistory => '$_tradePath/entrust/plan-list-history';
  // 查询成交明细
  String get _orderTradeList => '$_tradePath/order/trade-list';
  // 资金流水
  String get _balanceBillsHistory => '$_userPath/balance/bills';

  // 修改订单
  String get _updateOrderPath => '$_tradePath/order/update';
  // 修改订单
  String get _followUpOrderPath => futuresFollowUpOrderPath(type);
  // 获取收益率
  String get _orderReleaseMarginPath => '$_tradePath/order/release-margin';
  // 查询止盈止损价差保护开关是否开启
  String get _priceProtectionPath => '$_userPath/user/setting/price-protection';
  // 查询资金费率提醒开关是否开启
  String get _notifyFundingRateClearingPath =>
      '$_userPath/user/setting/notify/funding-rate-clearing';
  // 查询止盈止损提醒开关是否开启
  String get _notifyProfitTriggerPath => '$_userPath/user/setting/notify/profit-trigger';
  // 设置止盈止损提醒开关是否开启
  String get _notifyProfitTriggerUpdatePath =>
      '$_userPath/user/setting/notify/profit-trigger/update';
  // 查询合约订单成交提醒开关是否开启
  String get _notifyOrderExecutionPath => '$_userPath/user/setting/notify/order-execution';
  // 资金费率
  String get _fundingRateRecordPath => '$_marketPath/q/funding-rate-record';
  // 风险保障基金 交易规则
  String get _contractRiskBalancePath => '$_marketPath/contract/risk-balance';
  // 合约指数
  String get _qKlinePath => '$_marketPath/q/kline';
}

extension MSXFuturesRepositoryUser on MSXFuturesRepository {
  Future<MSXFuturesUserStepRateModel> userStepRate() async {
    final result = await MSXRequest()
        .get(path: _userStepRate, topDomain: _topDomain, apiErrorHandler: (error) => true);
    try {
      return MSXFuturesUserStepRateModel.fromMap(result);
    } catch (e) {
      return MSXFuturesUserStepRateModel.fromMap({});
    }
  }

  Future<List<MSXFuturesBalanceModel>> allBanlanceList({
    bool forTradingRefresh = false,
  }) async {
    var params = {"isPredict": true, "isDelivery": true};
    final result = await MSXRequest().get(
        path: _allBalanceList,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true);
    if (forTradingRefresh) return parseFuturesTradingBalanceList(result);
    if (result is! List) {
      return [];
    }
    return result.map((e) => MSXFuturesBalanceModel.fromMap(e)).toList();
  }

  Future<MSXFuturesBalanceModel> coinBanlance({
    required String coin,
    bool forTradingRefresh = false,
  }) async {
    var params = {"coin": coin};
    final result = await MSXRequest().get(
        path: _coinBalance,
        topDomain: _topDomain,
        queryParameters: params,
        isBehaviorTracker: true,
        apiErrorHandler: (error) => true);
    if (forTradingRefresh) return parseFuturesTradingBalanceDetail(result);
    return MSXFuturesBalanceModel.fromMap(result);
  }

  /// 获取特邀用户mode
  Future<MSXFuturesPowerInfoModel?> getPowInfo() async {
    final result = await MSXRequest().get(path: _powerInfo, apiErrorHandler: (error) => true);
    if (result != null) {
      return MSXFuturesPowerInfoModel.fromJson(result);
    }
    return null;
  }

  Future<List<MSXFuturesLeverageResult>> allSymbolLeverList() async {
    // var params = {};
    final result = await MSXRequest().get(
        path: _allSymbollLeverList,
        topDomain: _topDomain,
        queryParameters: futuresLeverageBracketParams(type),
        apiErrorHandler: (error) => true);
    return (result as List).map((e) => MSXFuturesLeverageResult.fromMap(e)).toList();
  }

  Future<MSXFuturesLeverageResult> symbolLeverBracket({required String symbol}) async {
    final params = futuresLeverageBracketParams(type, symbol: symbol);
    final result = await MSXRequest().get(
        path: _marketSymbolLeverBracket,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true);
    return MSXFuturesLeverageResult.fromMap(result);
  }

  Future<List<MSXFuturesCouponModel>> validCoupons({required String symbol}) async {
    var params = {"symbol": symbol};
    final result = await MSXRequest().get(
        path: _validCoupons,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true);
    return (result as List).map((e) => MSXFuturesCouponModel.fromJson(e)).toList();
  }

  Future<List<MSXFuturesPositionModel>> allPositionList({String? symbol}) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
      "welfareAccountVersion": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _positionList,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true);
    return parseFuturesPositionSnapshot(result);
  }

  Future<bool?> closeAllPositions(String? symbol) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await (positionOrderRequest ?? MSXRequest()).post(
        path: _closeAllPositions, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 修改保证金
  /// - Parameters:
  ///   - margin: 数量
  ///   - positionSide: 持仓方向：LONG;SHORT
  ///   - symbol: 交易对
  ///   - type: 调整方向（ADD：增加逐仓保证金；SUB：减少逐仓保证金）
  Future<bool?> modifyMargin({
    required String symbol,
    required String margin,
    required String positionSide,
    required String type,
  }) async {
    var params = {"symbol": symbol, "margin": margin, "positionSide": positionSide, "type": type};
    final result = await MSXRequest()
        .post(path: _modifyMargin, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  Future<bool?> isOpenFutures({MSXRequest? request}) async {
    // var params = {};
    final result = await (request ?? MSXRequest()).get(
        path: _isOpenFutures,
        topDomain: _topDomain,
        queryParameters: null,
        responseDecoder: decodeFuturesAccountStatusResponse,
        apiErrorHandler: (error) => true,
        isBehaviorTracker: true);
    return futuresAccountOpenStatus(result);
  }

  Future<bool?> openFutures({
    String? recommendCode,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    var params = recommendCode == null ? null : {"recommendCode": recommendCode};
    //todo 暂时去掉部分埋点
    // FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Futures_Open_click);
    final result = await MSXRequest().post(
        path: _openFutures,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: apiErrorHandler ?? (error) => true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  Future<bool?> openFuturesCheckRegion() async {
    // var params = {};
    try {
      final result = await MSXRequest()
          .get(path: _openCheckRegion, topDomain: _topDomain, apiErrorHandler: (error) => true);
      if (result is bool) {
        return result;
      }
    } catch (e) {
    }
    return null;
  }

  Future openPridictFutures() async {
    // var params = {};
    await MSXRequest().post(
        path: _openPridictFutures,
        topDomain: _topDomain,
        queryParameters: null,
        apiErrorHandler: (error) => true);
    return;
  }

  Future<bool?> isReadPredictProtocol() async {
    // var params = {};
    try {
      final result = await MSXRequest().get(
          path: _isReadPredictProtocol,
          topDomain: _topDomain,
          queryParameters: null,
          apiErrorHandler: (error) => false);
      if (result is bool) {
        return result;
      }
      return null;
    } catch (error) {
      if (error is MSXJCBizError) {
        if (error.code == "contract_not_open") {
          return false;
        }
      }
      return null;
    }
  }

  Future<bool?> isReadRiskBook() async {
    // var params = {};
    try {
      final result = await MSXRequest().get(
          path: _isReadRiskBook,
          topDomain: _topDomain,
          queryParameters: null,
          apiErrorHandler: (error) => true);
      if (result is bool) {
        return result;
      }
      return null;
    } catch (error) {
      if (error is MSXJCBizError) {
        if (error.code == "contract_not_open") {
          return false;
        }
      }
      return null;
    }
  }

  Future<dynamic> readRiskBook() async {
    // var params = {};
    final result = await MSXRequest().post(
        path: _readRiskBook,
        topDomain: _topDomain,
        queryParameters: null,
        apiErrorHandler: (error) => true);
    return result;
  }

  /// 仓位方向:LONG(多仓);SHORT(空仓),可用值:BOTH,LONG,SHORT
  Future<dynamic> updatePositionType({
    required String symbol,
    required String positionSide,
    required String positionType,
    bool? isAllSymbol,
  }) async {
    var params = {"symbol": symbol, "positionSide": positionSide, "positionType": positionType};
    if (isAllSymbol != null) {
      params['positionTypeAllSymbol'] = isAllSymbol.toString();
    }
    try {
      final result = await MSXRequest().post(
          path: _updatePositionType, topDomain: _topDomain, data: params, isBehaviorTracker: true);
      return result;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> updatePositionLever(
      {required String symbol, required String positionSide, required String leverage}) async {
    var params = {"symbol": symbol, "positionSide": positionSide, "leverage": leverage};
    final result = await MSXRequest().post(
        path: _updatePositionLever, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    return result;
  }

  /// 获取ADL信息（自动减仓）
  Future<List<MSXJCFuturesCoinAdlModel>> getPositionAdl(
      {required String symbol, bool welfareAccountVersion = false}) async {
    var params = {
      // "symbol": symbol,
      "welfareAccountVersion": welfareAccountVersion
    };
    final result = await MSXRequest().get(
        path: _getPositionAdl,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true);
    late List<MSXJCFuturesCoinAdlModel> adls =
        (result as List).map((e) => MSXJCFuturesCoinAdlModel.fromMap(e)).toList();
    return adls;
  }

  /// 领取模拟奖励
  Future<bool?> balanceMockReceive({required String symbol}) async {
    var params = {"coin": symbol};
    final result = await MSXRequest()
        .post(path: _balanceMockReceive, topDomain: _topDomain, queryParameters: params);
    if (result is String) {
      return true;
    }
    return null;
  }

  /// 获取模拟奖励配置
  Future<List<MSXFuturesBounsConfigModel>> getMockBonusConfig() async {
    final result = await MSXRequest().get(
      path: _balanceMockConfig,
      topDomain: _topDomain,
    );
    List<MSXFuturesBounsConfigModel> list = [];
    if (result is List) {
      list = result.map((e) => MSXFuturesBounsConfigModel.fromMap(e)).toList();
    }
    return list;
  }
}

extension MSXFuturesRepositoryMarket on MSXFuturesRepository {
  Future<List<MSXFuturesSymbolModel>> allSymbolList() async {
    var params = {"isPredict": true, "isDelivery": true};
    final result =
        await MSXRequest().get(path: _allSymbolList, topDomain: _topDomain, queryParameters: params);
    return (result as List).map((e) => MSXFuturesSymbolModel.fromMap(e)).toList();
  }

  // Future<List<FutureInfoItem>> allSymbolListByInfoItem() async {
  //   var params = {"isPredict": true, "isDelivery": true};
  //   final result = await MSXRequest().get(path: _allSymbolList, topDomain: _topDomain, queryParameters: params);
  //   return (result as List).map((e) => FutureInfoItem.fromMap(e)).toList();
  // }

  Future<MSXFuturesFundRateModel> symbolFundRate({required String symbol}) async {
    var params = {"symbol": symbol};
    final result =
        await MSXRequest().get(path: _fundRate, topDomain: _topDomain, queryParameters: params);
    return MSXFuturesFundRateModel.fromMap(result);
  }

  Future<List<MSXFuturesTickertModel>> allCoinTicker() async {
    final params = type == MSXKlineMarketType.rwaFutures
        ? futuresMarketAssetTypeParams(type)
        : <String, dynamic>{"isPredict": true, "isDelivery": true};
    final result =
        await MSXRequest().get(path: _allCoinTicker, topDomain: _topDomain, queryParameters: params);
    return (result as List).map((e) => MSXFuturesTickertModel.fromMap(e)).toList();
  }

  /// 全量查询省略 symbol，不能用空字符串代替；request 可注入以隔离网络验证。
  Future<List<MSXFuturesPriceModel>> allIndexPrice({String? symbol, MSXRequest? request}) async {
    final params = <String, dynamic>{
      if (symbol != null && symbol.trim().isNotEmpty) "symbol": symbol.trim(),
      ...futuresMarketAssetTypeParams(type),
    };
    final result =
        await (request ?? MSXRequest()).get(path: _allIndexPrice, topDomain: _topDomain, queryParameters: params);
    return (result as List).map((e) => MSXFuturesPriceModel.fromMap(e)).toList();
  }

  Future<MSXFuturesTickertModel?> symbolTicker({required String symbol}) async {
    if (symbol.isNullOrEmpty) {
      if (type == MSXKlineMarketType.rwaFutures) {
        return null;
      }
      symbol = "btc_usdt";
    }
    var params = <String, dynamic>{
      "symbol": symbol,
      ...futuresMarketAssetTypeParams(type),
    };
    final result =
        await MSXRequest().get(path: _coinTicker, topDomain: _topDomain, queryParameters: params);
    if (result != null) {
      return MSXFuturesTickertModel.fromMap(result);
    }
    return null;
  }

  Future<MSXFuturesPriceModel> oneIndexPrice({required String symbol}) async {
    final params = <String, dynamic>{
      "symbol": symbol,
      ...futuresMarketAssetTypeParams(type),
    };
    final result =
        await MSXRequest().get(path: _indexPrice, topDomain: _topDomain, queryParameters: params);
    return MSXFuturesPriceModel.fromMap(result).copyWith(type: MSXJCCoinSelectedPrice.INDEX);
  }

  Future<List<MSXFuturesPriceModel>> allMarkPrice() async {
    final params = futuresMarketAssetTypeParams(type);
    final result =
        await MSXRequest().get(path: _allMarkPrice, topDomain: _topDomain, queryParameters: params);
    return (result as List)
        .map((e) => MSXFuturesPriceModel.fromMap(e).copyWith(type: MSXJCCoinSelectedPrice.MARK))
        .toList();
  }

  Future<MSXFuturesPriceModel> oneMarkPrice({required String symbol}) async {
    final params = <String, dynamic>{
      "symbol": symbol,
      ...futuresMarketAssetTypeParams(type),
    };
    final result =
        await MSXRequest().get(path: _markPrice, topDomain: _topDomain, queryParameters: params);
    return MSXFuturesPriceModel.fromMap(result).copyWith(type: MSXJCCoinSelectedPrice.MARK);
  }

  /// 所有构建模式都查询实际币对，避免调试占位币对造成错误提示。
  Future<MSXFuturesMarketTipsConfigModel> marketTipsConfig({required String symbol, MSXRequest? request}) async {
    var params = {
      "bizType": 1, // 业务类型,0现货,1合约,默认0
      "marketName": symbol,
    };
    final result = await (request ?? MSXRequest())
        .get(path: _marketTipsConfig, topDomain: _topDomain, queryParameters: params);
    try {
      return MSXFuturesMarketTipsConfigModel.fromMap((result as List).first);
    } catch (e) {
      logger.d(e);
      return MSXFuturesMarketTipsConfigModel.fromMap({});
    }
  }

  // Future<int?> leaderApplyState() async {
  //   // var params = {};
  //   final result = await MSXRequest().get(
  //       path: _leaderApplyState,
  //       topDomain: _topDomain,
  //       queryParameters: {},
  //       apiErrorHandler: (error) => true);
  //   final status = result['status'];
  //   if (status is int) {
  //     return status;
  //   }
  //   return null;
  // }

  static const String futureCopyUrl = '/ex/future-u/copytrading';

  /// type: 查询类型,1:明细,2:汇总
  /// [symbol]	交易对，不传表示查询所有的交易对
  /// [type]	查询类型,1:明细,2:汇总
  Future<List<MSXFuturesLeaderOrderModel>> currentLeaderList(
      {required int? leaderAccountId, String? symbol, int? type}) async {
    Map<String, dynamic> queryParameters = {
      'type': type,
    };
    leaderAccountId?.let((self) => queryParameters['leaderAccountId'] = self);
    symbol?.let((self) => queryParameters['symbol'] = self);
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest().get(
        path: '$futureCopyUrl/leader/leader-order-page',
        queryParameters: queryParameters,
        apiErrorHandler: (error) => true);
    return (result as List).map((e) => MSXFuturesLeaderOrderModel.fromMap(e)).toList();
  }

  /// type: 查询类型,1:明细,2:汇总
  // Future<List<MSXFuturesLeaderOrderModel>> currentFollowerList({required int type}) async {
  //   var params = {"type": "$type"};
  //   final result = await MSXRequest().get(
  //       path: _currentFollowerList,
  //       topDomain: _topDomain,
  //       queryParameters: params,
  //       apiErrorHandler: (error) => true);
  //   return (result as List).map((e) => MSXFuturesLeaderOrderModel.fromMap(e)).toList();
  // }

  Future<List<MSXFuturesPositionBillModel>> copyTradeBillList({
    required String symbol,
    required String positionSide,
    String? id,
    String? direction,
    String? limit,
  }) async {
    var params = {
      "symbol": symbol,
      "positionSide": positionSide,
    };
    if (id != null) {
      params["id"] = id;
    }
    if (direction != null) {
      params["direction"] = direction;
    }
    if (limit != null) {
      params["limit"] = limit;
    }
    final result = await MSXRequest().get(
      path: _copyTradeBillList,
      topDomain: _topDomain,
      queryParameters: params,
    );
    return (result["items"] as List).map((e) => MSXFuturesPositionBillModel.fromMap(e)).toList();
  }

  /// 获取板块信息
// Future<MSXJCFuturesPlateModel> plateList(Bool isDelivery) async {
//   var params = {"isDelivery": isDelivery};
//   final result = await MSXRequest().get(path: _plateList, topDomain: _topDomain, queryParameters: params);
//   return MSXJCFuturesPlateModel.fromMap(result);
// }
}

extension MSXFuturesRepositoryTrade on MSXFuturesRepository {
  /// 下单
  /// - Parameters:
  ///   - orderSide: 买卖方向：BUY;SELL
  ///   - orderType: 订单类型：LIMIT；MARKET
  ///   - origQty: 数量（张）
  ///   - positionSide: 仓位方向：LONG;SHORT
  ///   - symbol: 交易对
  ///   - marketOrderLevel: （选）市价最优档：1：对手价；5，10，15挡
  ///   - specId: （选）体验金券ID
  ///   - welfareClose: （选）是否为体验金平仓
  ///   - price: （选）价格
  ///   - reduceOnly: （选）只减仓
  ///   - timeInForce: （选）有效方式：GTC;IOC;FOK;GTX
  ///   - isFastClose: （选）是否为闪电平仓
  ///   - useMsxFee: （选）是否使用 MSX 手续费抵扣
  ///
  ///   - triggerPriceType: （选）触发价格类型：MARK_PRICE(标记价格)；LATEST_PRICE(最新价格)
  ///   - triggerProfitPrice: （选）止盈价
  ///   - profitDelegateOrderType: （选）止盈委托订单类型:LIMIT 限价、MARKET市价
  ///   - profitDelegateTimeInForce: （选）"止盈委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX
  ///   - profitDelegatePrice: （选）止盈委托委托价格
  ///   - triggerStopPrice: （选）止损价
  ///   - stopDelegateOrderType: （选）止损委托订单类型:LIMIT 限价、MARKET市价
  ///   - stopDelegateTimeInForce: （选）"止损委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX
  ///   - stopDelegatePrice: （选）止损委托委托价格
  Future<bool?> createOrder({
    required String symbol,
    required String orderSide,
    required String orderType,
    required String origQty,
    required String positionSide,
    required String timeInForce,
    String? specId,
    String? welfareClose,
    String? price,
    String? marketOrderLevel,
    String? reduceOnly,
    String? isFastClose,
    bool? useMsxFee,
    Map<String, String>? stopPLParams,
    String? diagnosticTraceId,
    String? instrumentId,
    MSXStockType? stockType,
  }) async {
    // 入口日志先于参数序列化和 WS 状态读取，用于区分调用前求值失败与仓库内部失败。
    MSXFuturesRefreshDiagnostics.log('order.repository.enter', {
      'trace': diagnosticTraceId,
      'symbol': symbol,
      'orderType': orderType,
    });
    final params = buildFuturesOrderCreateParams(
      type: type,
      symbol: symbol,
      orderSide: orderSide,
      orderType: orderType,
      origQty: origQty,
      positionSide: positionSide,
      timeInForce: timeInForce,
      specId: specId,
      welfareClose: welfareClose,
      price: price,
      marketOrderLevel: marketOrderLevel,
      reduceOnly: reduceOnly,
      isFastClose: isFastClose,
      useMsxFee: useMsxFee,
      stopPLParams: stopPLParams,
    );
    // 在data中添加一个参数，表示socket是否链接成功
    params['futuresUserWSStatus'] = orderWebSocketStatus?.call() ??
        FuturesWsManager.userManager.wsService.connectStatus.toString();
    // 统一记录开平仓请求的张数和耗时，便于与后续持仓/委托刷新事件对时。
    final trace = diagnosticTraceId ??
        MSXFuturesRefreshDiagnostics.nextTraceId('create-order');
    final watch = Stopwatch()..start();
    MSXFuturesRefreshDiagnostics.log('order.http.start', {
      'trace': trace,
      'kind': 'order',
      'symbol': symbol,
      'side': orderSide,
      'positionSide': positionSide,
      'orderType': orderType,
      'quantity': params['origQty'],
      'price': price ?? 'market',
      'timeInForce': timeInForce,
      'welfareClose': welfareClose == 'true',
    });
    dynamic result;
    try {
      result = await (positionOrderRequest ?? MSXRequest()).post(
          path: _createOrder,
          topDomain: _topDomain,
          data: params,
          isBehaviorTracker: true);
      MSXFuturesRefreshDiagnostics.log('order.http.response', {
        'trace': trace,
        'kind': 'order',
        'elapsedMs': watch.elapsedMilliseconds,
        'resultType': result.runtimeType,
        'responseAccepted': true,
        'payloadValueAsBool':
            MSXFuturesOrderResult.parse(result) ?? 'unknown',
      });
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('order.http.error', {
        'trace': trace,
        'kind': 'order',
        'elapsedMs': watch.elapsedMilliseconds,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
    // responseWrapper 正常返回即表示 API 响应信封通过；data/result 只作为 payload，
    // 可能是 bool，也可能是字符串订单 ID，不能用 payload 类型决定刷新流程。
    return true;
  }

  /// 反手下单
  /// - Parameters:
  ///   - orderSide: 买卖方向：BUY;SELL
  ///   - orderType: 订单类型：LIMIT；MARKET
  ///   - origQty: 数量（张）
  ///   - positionSide: 仓位方向：LONG;SHORT
  ///   - symbol: 交易对
  ///   - marketOrderLevel: （选）市价最优档：1：对手价；5，10，15挡
  ///   - price: （选）价格
  ///   - reduceOnly: （选）只减仓
  ///   - timeInForce: （选）有效方式：GTC;IOC;FOK;GTX
  ///
  ///   - triggerPriceType: （选）触发价格类型：MARK_PRICE(标记价格)；LATEST_PRICE(最新价格)
  ///   - triggerProfitPrice: （选）止盈价
  ///   - triggerStopPrice: （选）止损价
  Future<bool?> createBackHandOrder({
    required String symbol,
    required String orderSide,
    required String orderType,
    required String origQty,
    required String positionSide,
    required String timeInForce,
    String? price,
    String? marketOrderLevel,
    String? reduceOnly,
    String? triggerPriceType,
    String? triggerProfitPrice,
    String? triggerStopPrice,
  }) async {
    var params = {
      "symbol": symbol,
      "orderSide": orderSide,
      "orderType": orderType,
      "origQty": MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty)),
      "positionSide": positionSide,
      "timeInForce": timeInForce
    };
    if (price != null) {
      params["price"] = price;
    }
    if (marketOrderLevel != null) {
      params["marketOrderLevel"] = marketOrderLevel;
    }
    if (reduceOnly != null) {
      params["reduceOnly"] = reduceOnly;
    }
    if (orderType == "MARKET") {
      params["sourceType"] = "4";
    }
    if (triggerPriceType != null) {
      params["triggerPriceType"] = triggerPriceType;
    }
    if (triggerProfitPrice != null) {
      params["triggerProfitPrice"] = triggerProfitPrice;
    }
    if (triggerStopPrice != null) {
      params["triggerStopPrice"] = triggerStopPrice;
    }
    await (positionOrderRequest ?? MSXRequest())
        .post(path: _createOrder, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    return true;
  }

  /// 计划委托
  Future<bool?> createPlanOrder({
    required String symbol,
    required String entrustType,
    required String orderSide,
    required String origQty,
    required String positionSide,
    required String timeInForce,
    required String stopPrice,
    required String triggerPriceType,
    String? price,
    bool? useMsxFee,
    Map<String, String>? stopPLParams,
    String? diagnosticTraceId,
  }) async {
    final Map<String, dynamic> params = {
      "symbol": symbol,
      "orderSide": orderSide,
      "entrustType": entrustType,
      "origQty": MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty)),
      "positionSide": positionSide,
      "timeInForce": timeInForce,
      "stopPrice": stopPrice,
      "triggerPriceType": triggerPriceType,
    };
    if (price != null) {
      params["price"] = price;
    }
    if (useMsxFee != null) {
      params["useMsxFee"] = useMsxFee;
    }
    // 止盈止损参数
    if (stopPLParams != null) {
      params.addAll(stopPLParams);
    }
    // 计划委托也使用相同事件格式，以便与普通委托刷新顺序对照。
    final trace = diagnosticTraceId ??
        MSXFuturesRefreshDiagnostics.nextTraceId('create-plan');
    final watch = Stopwatch()..start();
    MSXFuturesRefreshDiagnostics.log('order.http.start', {
      'trace': trace,
      'kind': 'plan',
      'symbol': symbol,
      'side': orderSide,
      'positionSide': positionSide,
      'orderType': entrustType,
      'quantity': params['origQty'],
    });
    dynamic result;
    try {
      result = await MSXRequest().post(
          path: _createPlanOrder,
          topDomain: _topDomain,
          data: params,
          isBehaviorTracker: true);
      MSXFuturesRefreshDiagnostics.log('order.http.response', {
        'trace': trace,
        'kind': 'plan',
        'elapsedMs': watch.elapsedMilliseconds,
        'resultType': result.runtimeType,
        'responseAccepted': true,
        'payloadValueAsBool':
            MSXFuturesOrderResult.parse(result) ?? 'unknown',
      });
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('order.http.error', {
        'trace': trace,
        'kind': 'plan',
        'elapsedMs': watch.elapsedMilliseconds,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
    return true;
  }

  /// 创建跟踪委托订单
  Future<bool?> createTrackOrder({
    required String symbol, // 交易对
    required String callback, // 回调幅度配置 1 比例 2 固定,可用值:FIXED,PROPORTION
    required String orderSide, // 订单方向：BUY;SELL,可用值:BUY,SELL
    required String origQty, // 数量（张）
    required String positionSide, // 持仓方向：LONG;SHORT,可用值:BOTH,LONG,SHORT
    required String positionType, // 仓位模式：CROSSED 全仓、ISOLATED 逐仓,可用值:CROSSED,ISOLATED
    required String
        triggerPriceType, // 触发价格类型：INDEX_PRICE(指数价格); MARK_PRICE(标记价格)；LATEST_PRICE(最新价格),可用值:INDEX_PRICE,LATEST_PRICE,MARK_PRICE
    required String callbackVal, // 回调幅度配置值,大于0
    String? activationPrice, // 激活价格,非必填
    bool? useMsxFee,
    String? diagnosticTraceId,
  }) async {
    final Map<String, dynamic> params = {
      "symbol": symbol,
      "callback": callback,
      "orderSide": orderSide,
      "origQty": MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty)),
      "positionSide": positionSide,
      "positionType": positionType,
      "triggerPriceType": triggerPriceType,
      "callbackVal": callbackVal,
    };
    if (activationPrice != null && activationPrice.isNotNullOrEmpty) {
      params["activationPrice"] = activationPrice;
    }
    if (useMsxFee != null) {
      params["useMsxFee"] = useMsxFee;
    }
    // 跟踪委托记录数量和接口耗时，不记录账号及鉴权信息。
    final trace = diagnosticTraceId ??
        MSXFuturesRefreshDiagnostics.nextTraceId('create-track');
    final watch = Stopwatch()..start();
    MSXFuturesRefreshDiagnostics.log('order.http.start', {
      'trace': trace,
      'kind': 'track',
      'symbol': symbol,
      'side': orderSide,
      'positionSide': positionSide,
      'quantity': params['origQty'],
    });
    dynamic result;
    try {
      result = await MSXRequest().post(
          path: _createTrackOrder,
          topDomain: _topDomain,
          data: params,
          isBehaviorTracker: true);
      MSXFuturesRefreshDiagnostics.log('order.http.response', {
        'trace': trace,
        'kind': 'track',
        'elapsedMs': watch.elapsedMilliseconds,
        'resultType': result.runtimeType,
        'responseAccepted': true,
        'payloadValueAsBool':
            MSXFuturesOrderResult.parse(result) ?? 'unknown',
      });
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('order.http.error', {
        'trace': trace,
        'kind': 'track',
        'elapsedMs': watch.elapsedMilliseconds,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
    return true;
  }

  Future<bool?> cancelOrder(String orderId) async {
    var params = {"orderId": orderId};
    final result = await MSXRequest().post(path: _cancelOrder, topDomain: _topDomain, data: params);
    if (result is bool) {
      return result;
    }
    return null;
  }

  Future<bool?> cancelAllOrder(String? symbol) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().post(path: _cancelAllOrder, topDomain: _topDomain, data: params);
    if (result is bool) {
      return result;
    }
    return null;
  }

  ///  state: 订单状态 NEW：新建订单（未成交）；PARTIALLY_FILLED：部分成交；FILLED：全部成交；CANCELED：
  /// 用户撤销；REJECTED：下单失败；EXPIRED：已过期；UNFINISHED：未完成；HISTORY：（历史）
  Future<List<MSXFuturesOrderModel>> entrustList(
      {String? symbol, required String state, required String type}) async {
    var params = {
      "state": state,
      "type": type,
      "size": 100,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _entrustList,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  /// 跟踪委托列表
  Future<List<MSXFuturesOrderModel>> trackList({
    String? symbol,
    required String state,
  }) async {
    var params = {
      "state": state,
      "size": 100,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
      path: _trackList,
      topDomain: _topDomain,
      queryParameters: params,
      apiErrorHandler: (error) => true,
    );
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  /// 撤销委托
  /// - Parameters:
  ///   - id: id
  ///   - type: 类型：ORDER(限价和市价委托);ENTRUST(计划委托)
  Future<bool?> cancelEntrust({required String id, required String type}) async {
    var params = {
      "id": id,
      "type": type,
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    final result = await MSXRequest().post(
        path: _cancelEntrust,
        topDomain: _topDomain,
        queryParameters: params,
        isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 撤销所有委托
  /// - Parameter symbol: 交易对（不传时撤销所有交易对委托）
  Future<bool?> cancelAllEntrust(String? symbol) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().post(
        path: _cancelAllEntrust,
        topDomain: _topDomain,
        data: params,
        headers: {"Content-Type": "application/x-www-form-urlencoded; charset=utf-8"},
        isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  Future<bool?> cancelAllPlanEntrust(String? symbol) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().post(
        path: _cancelAllPlanEntrust,
        topDomain: _topDomain,
        data: params,
        headers: {"Content-Type": "application/x-www-form-urlencoded; charset=utf-8"});
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 撤销所有跟踪委托
  Future<bool?> cancelAllTrack({String? symbol}) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().post(
        path: _cancelAllTrack,
        topDomain: _topDomain,
        data: params,
        headers: {"Content-Type": "application/x-www-form-urlencoded; charset=utf-8"},
        isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 撤销单个跟踪委托
  Future<bool?> cancelTrack({required String trackId}) async {
    var params = {
      "trackId": trackId,
    };
    final result = await MSXRequest()
        .post(path: _cancelTrack, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  Future<List<MSXFuturesOrderModel>> stopProfitLossList(
      {String? symbol, required String state}) async {
    var params = {
      "state": state,
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
      "size": 100,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _stopProfitLossList,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true,
        isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) {
      final m = MSXFuturesOrderModel.fromMap(e);
      return m;
    }).toList();
    return list;
  }

  /// 创建止盈止损
  ///symbol：币对
  ///origQty :数量
  ///positionSide：方向
  ///triggerPriceType：触发价格类型：MARK_PRICE(标记价格)；LATEST_PRICE(最新价格)
  ///closeType：平仓类型:FIXED 固定 ALL 全部
  ///stopPLParams: 止盈止损数据字典
  Future<bool?> createStopProfitLoss(
      {required String symbol,
      required String origQty,
      required String positionSide,
      required String triggerPriceType,
      required String closeType,
      required Map<String, String> stopPLParams}) async {
    var params = {
      "symbol": symbol,
      "origQty": MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty)),
      "positionSide": positionSide,
      "triggerPriceType": triggerPriceType,
      "closeType": closeType,
    };
    params.addAll(stopPLParams);
    final result = await MSXRequest().post(
        path: _createStopProfitLoss, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 更新止盈止损
  ///profitId: 订单ID
  ///origQty :数量
  ///positionSide：方向
  ///triggerPriceType：触发价格类型：MARK_PRICE(标记价格)；LATEST_PRICE(最新价格)
  ///closeType：平仓类型:FIXED 固定 ALL 全部
  ///stopPLParams: 止盈止损数据字典
  Future<bool?> updateStopProfitLoss(
      {required String profitId,
      required String origQty,
      required String closeType,
      required Map<String, String> stopPLParams}) async {
    var params = {
      "profitId": profitId,
      "origQty": MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty)),
      "closeType": closeType,
    };
    params.addAll(stopPLParams);
    final result = await MSXRequest().post(
        path: _updateStopProfitLoss, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 撤销止盈止损
  /// - Parameters:
  ///   - profitId: 止盈止损id
  Future<bool?> cancelStopPL({required String profitId}) async {
    var params = {
      "profitId": profitId,
    };
    final result = await MSXRequest()
        .post(path: _cancelStopPL, topDomain: _topDomain, data: params, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 撤销所有止盈止损
  /// - Parameters:
  ///   - symbol: 交易对（不传时撤销所有交易对）
  Future<bool?> cancelAllStopPL(String? symbol) async {
    var params = {
      "isPredict": true.toString(),
      "isDelivery": true.toString(),
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().post(
        path: _cancelAllStopPL,
        topDomain: _topDomain,
        data: params,
        headers: {"Content-Type": "application/x-www-form-urlencoded; charset=utf-8"},
        isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 撤销止盈止损
  /// - Parameters:
  /// symbol: 币对名
  /// positionSide: LONG SHORT 多，空
  ///  closeType
  Future<bool?> cancelProfitStopPL(
      {required String symbol, required String positionSide, required String closeType}) async {
    var params = {
      "symbol": symbol,
      "positionSide": positionSide,
      "closeType": closeType,
    };
    final result = await MSXRequest()
        .post(path: _cancelBatchStopPL, data: params, showNetError: true, isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 创建/更新 跟单止盈止损
  Future<bool?> updateCopyTradeStopPL({
    required bool isLeader,
    required String trackNo,
    required String triggerPriceType,
    required String triggerProfitPrice,
    required String triggerStopPrice,
  }) async {
    var params = {
      'isLeader': isLeader,
      "trackNo": trackNo,
      "triggerPriceType": triggerPriceType,
    };
    if (triggerProfitPrice.decimal > 0.decimal) {
      params["triggerProfitPrice"] = triggerProfitPrice;
    }
    if (triggerStopPrice.decimal > 0.decimal) {
      params["triggerStopPrice"] = triggerStopPrice;
    }
    final result = await MSXRequest().put(
      path: '$_futureCopyUrl/profit',
      data: params,
    );
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 带单-跟单平仓
  /// - Parameters:
  ///   - leaderOrder: 是否带单:true 带单,false 跟单
  ///   - trackNo: trackNo
  ///   - origQty: 平仓数据
  ///   - accountId,跟单员子账户id,或者带单员主账号id
  ///   - symbol 交易对
  ///   - positionSide 仓位方向 LONG/SHORT
  Future<bool?> closeCopyTrade({
    required bool isLeader,
    String? accountId,
    String? trackNo,
    String? origQty,
    String? symbol,
    String? positionSide,
  }) async {
    final serializedOrigQty = origQty == null
        ? null
        : MSXFuturesOrderQuantity.serialize(Decimal.parse(origQty));
    var params = {
      "isLeader": isLeader,
      "trackNo": trackNo,
      'origQty': serializedOrigQty,
      'accountId': accountId,
      'symbol': symbol,
      'positionSide': positionSide
    };
    params.removeWhere((key, value) => value == null);
    final result = await MSXRequest().post(path: _closeCopyTrade, data: params);
    if (result is bool) {
      return result;
    }
    return null;
  }

  // /// 带单一键平仓
  // /// - Parameters:
  // ///   - symbol: 交易对
  // ///   - closeLongShortType: 平仓方向:LONG;SHORT;BOTH
  // /// - Returns: 平仓结果
  // Future<bool?> closeAllCopyTrade({
  //   String? symbol,
  //   required String closeLongShortType,
  //   required bool leaderOrder,
  //   required String trackNo,
  // }) async {
  //   var params = {
  //     "closeLongShortType": closeLongShortType,
  //   };
  //   if (symbol != null) {
  //     params["symbol"] = symbol;
  //   }
  //   final result =
  //       await MSXRequest().post(path: _closeCopyTrade, topDomain: _topDomain, queryParameters: params);
  //   if (result is bool) {
  //     return result;
  //   }
  //   return null;
  // }

  /// 一键平仓
  Future<bool?> positionCloseAll(String symbol) async {
    var params = {"symbol": symbol, "isPredict": true, "isDelivery": true};
    final result =
        await MSXRequest().post(path: _positionCloseAll, topDomain: _topDomain, data: params);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 分享文案
  Future<List<MSXFuturesShareContactModel>> getShareTemplate() async {
    final result =
        await MSXRequest().get(path: _shareTemplate, topDomain: _topDomain, queryParameters: null);
    final list = (result as List).map((e) => MSXFuturesShareContactModel.fromMap(e)).toList();
    return list;
  }

  // 获取交易对币种
  // U本位
  // http://app.jc-qa.com/future-u/market/public/symbol/coins
  // 币本位
  // http://app.jc-qa.com/future-c/market/public/symbol/coins
  // 模拟U本位
  // https://app.jnjxckn.cn/fapp-mock/future-u/market/public/symbol/coins
  // 模拟币本位
  // https://app.jnjxckn.cn/fapp-mock/future-c/market/public/symbol/coins
  Future<List<String>> allCoinSymbolCoins() async {
    final result =
        await MSXRequest().get(path: _symbolCoinsPath, topDomain: _topDomain, queryParameters: null);
    if (result is List<dynamic>) {
      List<String> stringList = result.map((dynamic item) => item.toString()).toList();
      return stringList;
    }
    return [];
  }

  // 修改订单
  Future<bool?> updateOrder({
    // 订单ID
    required int orderId,
    // 目标数量（张）,必须携带
    required Decimal origQty,
    // 目标价格,必须携带
    required Decimal price,
    // 止盈委托订单类型:1限价、2市价,可用值:LIMIT,MARKET
    String? profitDelegateOrderType,
    // 止盈委托委托价格
    Decimal? profitDelegatePrice,
    // 止盈委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX,可用值:FOK,GTC,GTX,IOC
    String? profitDelegateTimeInForce,
    // 止损委托订单类型:1限价、2市价,可用值:LIMIT,MARKET
    String? stopDelegateOrderType,
    // 止损委托价格
    Decimal? stopDelegatePrice,
    // 止损委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX,可用值:FOK,GTC,GTX,IOC
    String? stopDelegateTimeInForce,
    // 触发价格类型 1、指数价格 2：标记价格（合理价格）；3：最新价',,可用值:INDEX_PRICE,LATEST_PRICE,MARK_PRICE
    String? triggerPriceType,
    // 止盈价格。买单，大于这个价格 卖单，小于这个价格
    Decimal? triggerProfitPrice,
    // 止损价格，反之
    Decimal? triggerStopPrice,
  }) async {
    var params = {
      "orderId": orderId,
      "origQty": MSXFuturesOrderQuantity.serialize(origQty),
      "price": price,
    };
    if (profitDelegateOrderType.isNotNullOrEmpty) {
      params["profitDelegateOrderType"] = profitDelegateOrderType ?? "";
    }
    if (profitDelegatePrice != null) {
      params["profitDelegatePrice"] = profitDelegatePrice;
    }
    if (profitDelegateTimeInForce.isNotNullOrEmpty) {
      params["profitDelegateTimeInForce"] = profitDelegateTimeInForce ?? "";
    }
    if (stopDelegateOrderType.isNotNullOrEmpty) {
      params["stopDelegateOrderType"] = stopDelegateOrderType ?? "";
    }
    if (stopDelegatePrice != null) {
      params["stopDelegatePrice"] = stopDelegatePrice;
    }
    if (stopDelegateTimeInForce.isNotNullOrEmpty) {
      params["stopDelegateTimeInForce"] = stopDelegateTimeInForce ?? "";
    }
    if (triggerPriceType.isNotNullOrEmpty) {
      params["triggerPriceType"] = triggerPriceType ?? "";
    }
    if (triggerProfitPrice != null) {
      params["triggerProfitPrice"] = triggerProfitPrice;
    }
    if (triggerStopPrice != null) {
      params["triggerStopPrice"] = triggerStopPrice;
    }
    final result = await (positionOrderRequest ?? MSXRequest()).post(
        path: _updateOrderPath,
        topDomain: _topDomain,
        queryParameters: params,
        headers: {"Content-Type": "application/x-www-form-urlencoded; charset=utf-8"},
        isBehaviorTracker: true);
    if (result is bool) {
      return result;
    }
    return null;
  }

  // 追加订单(限价GTC)
  // https://app-doc.jc-qa.com/thanos/thanos-biz-order/doc.html#/default/%E9%99%90%E4%BB%B7%E5%A7%94%E6%89%98%E5%92%8C%E5%B8%82%E4%BB%B7%E5%A7%94%E6%89%98/followUpUsingPOST
  Future<bool?> followUpOrder({
    // 订单ID
    required int orderId,
    // 目标数量（张）,必须携带
    required Decimal origQty,
    // 目标价格,必须携带
    // required Decimal price,
    // 止盈委托订单类型:1限价、2市价,可用值:LIMIT,MARKET
    String? profitDelegateOrderType,
    // 止盈委托委托价格
    Decimal? profitDelegatePrice,
    // 止盈委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX,可用值:FOK,GTC,GTX,IOC
    String? profitDelegateTimeInForce,
    // 止损委托订单类型:1限价、2市价,可用值:LIMIT,MARKET
    String? stopDelegateOrderType,
    // 止损委托价格
    Decimal? stopDelegatePrice,
    // 止损委托有效方式：1 GTC、2 FOK、3 IOC 4 GTX,可用值:FOK,GTC,GTX,IOC
    String? stopDelegateTimeInForce,
    // 触发价格类型 1、指数价格 2：标记价格（合理价格）；3：最新价',,可用值:INDEX_PRICE,LATEST_PRICE,MARK_PRICE
    String? triggerPriceType,
    // 止盈价格。买单，大于这个价格 卖单，小于这个价格
    Decimal? triggerProfitPrice,
    // 止损价格，反之
    Decimal? triggerStopPrice,
  }) async {
    var params = {
      "orderId": orderId,
      "origQty": MSXFuturesOrderQuantity.serialize(origQty),
      // "price": price,
    };
    if (profitDelegateOrderType.isNotNullOrEmpty) {
      params["profitDelegateOrderType"] = profitDelegateOrderType ?? "";
    }
    if (profitDelegatePrice != null && profitDelegatePrice > 0.decimal) {
      params["profitDelegatePrice"] = profitDelegatePrice;
    }
    if (profitDelegateTimeInForce.isNotNullOrEmpty) {
      params["profitDelegateTimeInForce"] = profitDelegateTimeInForce ?? "";
    }
    if (stopDelegateOrderType.isNotNullOrEmpty) {
      params["stopDelegateOrderType"] = stopDelegateOrderType ?? "";
    }
    if (stopDelegatePrice != null && stopDelegatePrice > 0.decimal) {
      params["stopDelegatePrice"] = stopDelegatePrice;
    }
    if (stopDelegateTimeInForce.isNotNullOrEmpty) {
      params["stopDelegateTimeInForce"] = stopDelegateTimeInForce ?? "";
    }
    if (triggerPriceType.isNotNullOrEmpty) {
      params["triggerPriceType"] = triggerPriceType ?? "";
    }
    if (triggerProfitPrice != null && triggerProfitPrice > 0.decimal) {
      params["triggerProfitPrice"] = triggerProfitPrice;
    }
    if (triggerStopPrice != null && triggerStopPrice > 0.decimal) {
      params["triggerStopPrice"] = triggerStopPrice;
    }
    final result = await MSXRequest().post(
        path: _followUpOrderPath,
        topDomain: _topDomain,
        queryParameters: params,
        headers: {"Content-Type": "application/x-www-form-urlencoded; charset=utf-8"},
        isBehaviorTracker: true);
    if (result is String) {
      return true;
    }
    return null;
  }

  // 跟踪委托历史列表 - 跟踪委托
  // http://app.jc-qa.com/future-u/trade/entrust/track-list-history
  // ["direction": "NEXT", "limit": 10]
  Future<List<MSXFuturesOrderModel>> trackListHistory({
    required String direction,
    String? symbol,
  }) async {
    var params = {
      "direction": direction,
      "limit": kRequestSize,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _trackListHistory,
        topDomain: _topDomain,
        queryParameters: params,
        isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  // 跟踪委托当前委托列表 - 跟踪委托
  Future<List<MSXFuturesOrderModel>> currentTrackListHistory({
    required String state,
    int page = 1,
    String? symbol,
  }) async {
    var params = {
      "state": state,
      "page": page,
      "size": state == "UNFINISHED" ? 100 : kRequestSize,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _trackList, topDomain: _topDomain, queryParameters: params, isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  // 跟踪委托历史列表 - 自动减仓
  // http://app.jc-qa.com/ex/future-u/user/auto-deleverage/history
  // ["startTime": 1690300800000, "page": 1, "size": 10, "endTime": 1705939199000]
  Future<List<MSXFuturesOrderModel>> autoDeleverageHistory({
    required int startTime,
    required int endTime,
    int page = 1,
    String? symbol,
  }) async {
    var params = {
      "startTime": "$startTime",
      "endTime": "$endTime",
      "page": page,
      "size": kRequestSize,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _autoDeleverageHistory,
        topDomain: _topDomain,
        queryParameters: params,
        isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  // 仓位接管
  Future<List<MSXFuturesOrderModel>> takerOverListHistory({
    required String direction,
    bool welfareAccount = false,
    String? id,
    String? symbol,
  }) async {
    var params = {
      "direction": direction,
      "limit": kRequestSize,
      "welfareAccount": welfareAccount,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    if (id != null) {
      params["id"] = id;
    }
    final result = await MSXRequest().get(
        path: _takerOverListHistory,
        topDomain: _topDomain,
        queryParameters: params,
        isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  Future<List<MSXFuturesOrderModel>> entrustListHistory({
    required String state,
    String? type,
    required int startTime,
    required int endTime,
    bool welfareAccount = false,
    int page = 1,
    String? symbol,
    bool? forceClose,
    int? lastId, //强平委托是web接口，这个接口在分页的时候要传上一页最后一个id
  }) async {
    bool isForceClose = forceClose ?? false;

    var params = {
      "state": state,
      "type": type,
      "startTime": startTime,
      "endTime": endTime,
      "welfareAccount": welfareAccount,
      "page": page,
      // "size": state == "UNFINISHED" ? 100 : isForceClose == true ? 50 : kRequestSize,
      "size": state == "UNFINISHED" ? 100 : kRequestSize,
    };
    if (type != null) {
      params["type"] = type;
    }
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    if (forceClose != null) {
      params["forceClose"] = forceClose;
    }

    //如果是强平委托，用web的接口，并且传参方式发生改变
    if (isForceClose) {
      //web的3个参数
      params['limit'] = kRequestSize;
      params['direction'] = "NEXT";
      if (lastId != null) {
        params['id'] = lastId;
      }

      final result = await MSXRequest().get(
          path: _liqEntrust,
          topDomain: _topDomain,
          queryParameters: params,
          apiErrorHandler: (error) => true);

      liqEntrustHasNext = result["hasNext"] ?? false;

      final items = result["items"];
      final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
      return list;
    } else {
      //如果不是，就是原来的逻辑
      final result = await MSXRequest().get(
          path: _entrustList,
          topDomain: _topDomain,
          queryParameters: params,
          apiErrorHandler: (error) => true);
      final items = result["items"];
      final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
      return list;
    }
  }

  // 计划委托
  // http://app.jc-qa.com/future-u/trade/entrust/plan-list-history
  // ["direction": "NEXT", "limit": 10]
  Future<List<MSXFuturesOrderModel>> planListHistory({
    required String direction,
    String? id,
    String? symbol,
  }) async {
    var params = {
      "direction": direction,
      "limit": kRequestSize,
    };
    if (id != null) {
      params["id"] = id;
    }
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _planListHistory,
        topDomain: _topDomain,
        queryParameters: params,
        isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXFuturesOrderModel.fromMap(e)).toList();
    return list;
  }

  //  止盈止损
  Future<List<MSXFuturesOrderModel>> stopProfitLossListHistory({
    required String state,
    required bool isPredict,
    required bool isDelivery,
    required int startTime,
    required int endTime,
    int page = 1,
    String? symbol,
  }) async {
    var params = {
      "state": state,
      "isPredict": isPredict,
      "isDelivery": isDelivery,
      "startTime": startTime,
      "endTime": endTime,
      "page": page,
      "size": state == "UNFINISHED" ? 100 : kRequestSize,
    };
    if (symbol != null) {
      params["symbol"] = symbol;
    }
    final result = await MSXRequest().get(
        path: _stopProfitLossList,
        topDomain: _topDomain,
        queryParameters: params,
        apiErrorHandler: (error) => true,
        isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) {
      final m = MSXFuturesOrderModel.fromMap(e);
      return m;
    }).toList();
    return list;
  }

  // 查询成交明细
  Future<List<MSXJCFuturesTradeInfo>> tradeListHistory({
    required int? orderId,
    required int? page,
    bool welfareAccount = false,
  }) async {
    var params = {
      "orderId": orderId,
      "page": page,
      "size": kRequestSize,
      "welfareAccount": welfareAccount,
    };

    final result = await MSXRequest()
        .get(path: _orderTradeList, queryParameters: params, isBehaviorTracker: true);
    final items = result["items"];
    final list = (items as List).map((e) => MSXJCFuturesTradeInfo.fromJson(e)).toList();
    return list;
  }

  // 资金流水
  Future<List<MSXJCBalanceBillsModel>> balanceBillsHistory({
    required int startTime,
    required int endTime,
    String? type,
    String? coin,
    required String? id,
  }) async {
    Map<String, dynamic> params = {
      "startTime": startTime,
      "endTime": endTime,
      "limit": kRequestSize
    };
    type?.let((self) => params['type'] = self);
    coin?.let((self) => params["coin"] = self);
    id?.let((self) => params["id"] = self);

    final result = await MSXRequest()
        .get(path: _balanceBillsHistory, topDomain: _topDomain, queryParameters: params);
    final items = result["items"];
    final list = (items as List).map((e) => MSXJCBalanceBillsModel.fromMap(e)).toList();
    return list;
  }

  // 仓位历史
  Future<List<MSXJCPositionHistoryModel>> positionHistory({
    required String? id,
    String? direction,
    int? positionType, // 仓位模式：1全仓、2逐仓 不传查询全部
    int? startTime, // 起始时间
    int? endTime, // 结束时间
  }) async {
    Map<String, dynamic> params = {
      "limit": kRequestSize,
    };
    if (id != null) {
      params["id"] = id;
    }
    if (direction != null) {
      params["direction"] = direction;
    }
    if (positionType != null) {
      params["positionType"] = positionType;
    }
    if (startTime != null) {
      params["startTime"] = startTime;
    }
    if (endTime != null) {
      params["endTime"] = endTime;
    }
    final result =
        await MSXRequest().get(path: _positionHistory, topDomain: _topDomain, queryParameters: params);
    final items = result["items"];
    try {
      final list = (items as List).map((e) => MSXJCPositionHistoryModel.fromJson(e)).toList();
      return list;
    } catch (error) {
      return [];
    }
  }

  // 获取收益率
  Future<Decimal> orderReleaseMargin({
    required int orderId,
  }) async {
    var params = {
      "orderId": orderId,
    };
    final result = await MSXRequest()
        .get(path: _orderReleaseMarginPath, topDomain: _topDomain, queryParameters: params);
    return "$result".decimal;
  }

  // 查询止盈止损价差保护开关是否开启
  Future<bool> getPriceProtection() async {
    final result = await MSXRequest()
        .get(path: _priceProtectionPath, topDomain: _topDomain, queryParameters: null);
    if (result is bool) {
      return result;
    }
    return false;
  }

  // 设置止盈止损价差保护开关
  Future<bool> postPriceProtection({
    required bool enable,
  }) async {
    var params = {
      "enable": enable,
    };
    final result = await MSXRequest()
        .post(path: _priceProtectionPath, topDomain: _topDomain, queryParameters: params);
    if (result is bool) {
      return result;
    }
    return false;
  }

  // 查询止盈止损提醒开关是否开启
  Future<bool> getNotifyProfitTrigger() async {
    final result = await MSXRequest()
        .get(path: _notifyProfitTriggerPath, topDomain: _topDomain, queryParameters: null);
    if (result is bool) {
      return result;
    }
    return false;
  }

  Future<bool> postNotifyProfitTrigger({
    required bool enable,
  }) async {
    var params = {
      "enable": enable,
    };
    final result = await MSXRequest()
        .post(path: _notifyProfitTriggerUpdatePath, topDomain: _topDomain, queryParameters: params);
    if (result is bool) {
      return result;
    }
    return false;
  }

  // 查询资金费率提醒开关是否开启
  Future<bool> getNotifyFundingRateClearing() async {
    final result = await MSXRequest()
        .get(path: _notifyFundingRateClearingPath, topDomain: _topDomain, queryParameters: null);
    if (result is bool) {
      return result;
    }
    return false;
  }

  Future<bool> postNotifyFundingRateClearing({
    required bool enable,
  }) async {
    var params = {
      "enable": enable,
    };
    final result = await MSXRequest()
        .post(path: _notifyFundingRateClearingPath, topDomain: _topDomain, queryParameters: params);
    if (result is bool) {
      return result;
    }
    return false;
  }

  // 查询合约订单成交提醒开关是否开启
  Future<bool> getNotifyOrderExecution() async {
    final result = await MSXRequest()
        .get(path: _notifyOrderExecutionPath, topDomain: _topDomain, queryParameters: null);
    if (result is bool) {
      return result;
    }
    return false;
  }

  Future<bool> postNotifyOrderExecution({
    required bool enable,
  }) async {
    var params = {
      "enable": enable,
    };
    final result = await MSXRequest()
        .post(path: _notifyOrderExecutionPath, topDomain: _topDomain, queryParameters: params);
    if (result is bool) {
      return result;
    }
    return false;
  }

  /// 获取资金费率列表
  Future<MSXFundingRatesPaging?> getFundingRateRecordList({
    String? interval = "1m",
    required String symbol,
    String? pageId,
  }) async {
    var params = {
      "endTime": 0,
      "limit": kRequestSize,
      "interval": interval,
      "symbol": symbol,
      "direction": "NEXT",
    };
    if (pageId != null) {
      params["id"] = pageId;
    }
    final result = await MSXRequest()
        .get(path: _fundingRateRecordPath, topDomain: _topDomain, queryParameters: params);
    return result == null ? null : MSXFundingRatesPaging.fromJson(result);
  }

  /// 获取风险保障基金列表
  Future<MSXRiskFundPaging?> getContractRiskBalanceList({
    String? interval = "1m",
    required String symbol,
    String? pageId,
  }) async {
    var params = {
      "endTime": 0,
      'symbol': symbol,
      "limit": kRequestSize,
      "interval": interval,
      "direction": "NEXT",
    };
    if (pageId != null) {
      params["id"] = pageId;
    }
    final result = await MSXRequest().get(path: _contractRiskBalancePath, queryParameters: params);
    return result == null ? null : MSXRiskFundPaging.fromJson(result);
  }

  /// 合约指数
  Future<List<MSXIndexRoot?>?> getQKlineList({
    String? interval = "1m",
    required String symbol,
    String? pageId,
  }) async {
    int endTime = DateTime.now().millisecondsSinceEpoch;
    var params = {
      "endTime": endTime,
      "limit": kRequestSizeMax,
      "interval": interval,
      'symbol': symbol,
      'timezone': timeZoneSettingController.timezone,
    };
    if (pageId != null) {
      params["id"] = pageId;
    }
    final result = await MSXRequest().get(path: _qKlinePath, queryParameters: params);
    if (result != null && result is List) {
      return result.map((e) {
        return MSXIndexRoot.fromJson(e);
      }).toList();
    }
    return null;
  }

  /// 获取合约信息风险限额列表
  Future<MSXLeverageBracketResult?> getSymbolRiskLimitsList({required String symbol}) async {
    var params = {
      'symbol': symbol,
    };
    final result = await MSXRequest().get(path: _marketSymbolLeverBracket, queryParameters: params);
    return result == null ? null : MSXLeverageBracketResult.fromJson(result);
  }

  /// 查询杠杆模式
  Future<MSXJCLeverageMode?> getLeverageMode() async {
    final result = await MSXRequest().get(
      path: _leverageModePath,
      queryParameters: null,
      apiErrorHandler: (error) => true,
    );
    return result == null ? null : MSXJCLeverageMode.fromJson(result);
  }

  /// 设置杠杆模式
  Future<bool?> setLeverageMode({required int leverageMode}) async {
    var params = {
      "leverageMode": leverageMode,
    };
    final result =
        await MSXRequest().post(path: _leverageModePath, topDomain: _topDomain, data: params);
    if (result is bool) {
      return result;
    }
    return false;
  }
}
