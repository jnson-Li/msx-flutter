import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_biz/msx_small_exchange_jc/msx_model/msx_small_exchange_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_lever_model.dart' as levermodel;
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_coin_amount_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_api_paths.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';

class MSXSpotTradeRepository {
  MSXSpotTradeRepository({
    this.product = MSXSpotProduct.spot,
    MSXWalletRepository? walletRepository,
    MSXSpotUserBalanceRepositor? balanceRepository,
    MSXRequest? balanceRequest,
    MSXRequest? orderRequest,
  }) : _walletRepository = walletRepository ?? MSXWalletRepository(),
       _balanceRepository = balanceRepository ?? MSXSpotUserBalanceRepositor(),
       _balanceRequest = balanceRequest,
       _orderRequest = orderRequest;

  final MSXWalletRepository _walletRepository;
  final MSXSpotUserBalanceRepositor _balanceRepository;
  // 与资产列表一样，交易可用余额请求使用可注入客户端验证接口契约。
  final MSXRequest? _balanceRequest;
  final MSXRequest? _orderRequest;
  List<MSXCurrencyConfig> _rwaAssetCurrencies = const [];

  final MSXSpotProduct product;
  MSXSpotApiPaths get _paths => MSXSpotApiPaths(product);
  // 整条订单链路复用同一个客户端，便于隔离验证各类请求的路径和参数。
  MSXRequest get _orderClient => _orderRequest ?? MSXRequest();

  String get _entrustOrder => _paths.order('entrust-order');

  String get _entrustOrderList => _paths.order('entrust-order/open');

  String get _entrustOrderCancel => '${_paths.order('entrust-order')}/';

  String get _entrustHistoryProfitTrack => _paths.order('entrust-order/history');

  final String _exMarket = '/ex/market';

  final String _sapiAccount = '/ex/spot/account';

  final String _jcUserPrivate = '/ex/user/private';

  /// 获取用户配置
  String get _referenceNoticeGet => '$_exMarket/private/reference-notice/get';

  //新增
  String get _referenceNoticeAdd => '$_exMarket/private/reference-notice/add';

  //
  String get _order => _paths.order('order');

  //获取是否开启$1JC$2
  String get _getTradeDeductionFee => '$_sapiAccount/trade-deduction/fee';

  //获取用户vip等级feeRate
  String get _getUserVipInfo => '$_jcUserPrivate/userVip/info';

  //获取vip列表
  String get _getFeeRate => '/ex/spot/market/public/symbol/fee-rate';

  /// 盘前交易下单接口
  String get _preOrder => _paths.order('pre-order');

  /// 盘前交易当前委托接口
  String get _preOrderList => _paths.order('pre-order/open');

  ///获取是否开启$1JC$2
  Future<MSXTradeDeductionFeeModel?> getTradeDeductionFee() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    final resultJson = await MSXRequest().get(path: _getTradeDeductionFee);
    return resultJson == null ? null : MSXTradeDeductionFeeModel.fromJson(resultJson);
  }

  ///获取用户vip等级feeRate
  Future<MSXUserVipInfoModel?> getUserVipInfo() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    final resultJson = await MSXRequest().get(path: _getUserVipInfo);
    return resultJson == null ? null : MSXUserVipInfoModel.fromJson(resultJson);
  }

  ///获取vip列表
  Future<MSXVipModel?> getVipList({String? symbol}) async {
    final resultJson = await MSXRequest().get(path: _getFeeRate, queryParameters: {'symbol': symbol});
    return resultJson == null ? null : MSXVipModel.fromJson(resultJson);
  }

  ///获取用户配置
  Future<MSXReferenceNoticeModel?> getReferenceNotice() async {
    final resultJson =
        await MSXRequest().get(path: _referenceNoticeGet, queryParameters: {'noticeType': 1});
    return resultJson == null ? null : MSXReferenceNoticeModel.fromJson(resultJson);
  }

  ///新增
  Future<dynamic> addReferenceNotice({required bool isOpen}) async {
    final resultJson = await MSXRequest()
        .post(path: _referenceNoticeAdd, data: {'noticeType': 1, 'noticeStatus': isOpen ? 1 : 0});
    return resultJson;
  }

  MSXSpotTradeScreenType getScreenType({int? tabIndex}) {
    if (tabIndex == 1) {
      return MSXSpotTradeScreenType.all;
    }
    if (tabIndex == 2) {
      return MSXSpotTradeScreenType.deal;
    }
    return MSXSpotTradeScreenType.other;
  }

  //获取现货/杠杆历史委托列表 -- 限价，市价单,止盈止损，跟踪委托
  Future<MSXSpotHistoryOrderModel?> getSpotHistoryList({
    required MSXBizType bizType,
    String? fromId,
    MSXScreenData? screenData,
    required bool hiddenCanceled,
    required MSXSpotDoOrderModel type,
  }) async {
    String path = '';
    String typeStr = '';
    final dynamic resultJson;
    Map<String, dynamic>? queryParameters = {
      'startTime': screenData?.startTime?.millisecondsSinceEpoch,
      'endTime': screenData?.endTime?.millisecondsSinceEpoch,
      'hiddenCanceled': hiddenCanceled
    };
    final symbol = screenData?.hasSelectSymbol?.symbol;
    if (symbol != null) {
      queryParameters['symbol'] = symbol;
    }
    final side = screenData?.side?.value;
    if (side != null) {
      queryParameters['side'] = side;
    }
    if (fromId != null) {
      queryParameters['fromId'] = fromId;
    }

    if (bizType == MSXBizType.stock) {
      path = '/ex/equity/order/history-order';

      resultJson = await _orderClient.get(path: path, queryParameters: queryParameters);
    } else {
      path = type == MSXSpotDoOrderModel.market
          ? _paths.order('history-order')
          : _entrustHistoryProfitTrack;
      typeStr = type == MSXSpotDoOrderModel.market
          ? 'MARKET'
          : (type == MSXSpotDoOrderModel.profitLoss ? 'ENTRUST_PROFIT' : 'ENTRUST_TRACK');

      if (typeStr.isNotEmpty &&
          !(product == MSXSpotProduct.rwa && type == MSXSpotDoOrderModel.market)) {
        // RWA 的普通历史 Tab 同时展示限价与市价；不传 type 才能取两类。
        queryParameters[product == MSXSpotProduct.rwa ? 'type' : 'typeStr'] = typeStr;
      }
      queryParameters['bizType'] = bizType.value;

      resultJson = await _orderClient.get(path: path, queryParameters: queryParameters);
    }

    return resultJson == null ? null : MSXSpotHistoryOrderModel.fromJson(resultJson);
  }

  //获取现货/杠杆历史成交
  Future<MSXSpotDealHistoryModel?> getHistoryDeal(
      {required MSXBizType bizType,
      String? fromId,
      String? orderId,
      MSXScreenData? screenData}) async {
    // todo: zoe
    String path = '';
    if (bizType == MSXBizType.stock) {
      path = '/ex/equity/order/trade';
    } else {
      path = _paths.order('trade');
    }
    final resultJson = await _orderClient.get(path: path, queryParameters: {
      'symbol': screenData?.hasSelectSymbol?.symbol,
      'bizType': bizType.value,
      'fromId': fromId,
      'orderSide': screenData?.side?.value,
      'orderId': orderId,
      'startTime': screenData?.startTime?.millisecondsSinceEpoch,
      'endTime': screenData?.endTime?.millisecondsSinceEpoch,
      'limit': 20
    });
    return resultJson == null ? null : MSXSpotDealHistoryModel.fromJson(resultJson);
  }

  //获取杠杆的借款历史
  Future<MSXBorrowModel?> getBorrowHistoryList(
      {String? fromId, MSXScreenData? screenData}) async {
    final resultJson = await MSXRequest().get(path: '/ex/spot/balance/lever/loan', queryParameters: {
      'fromId': fromId,
      'limit': 20,
      'symbol': screenData?.hasSelectSymbol?.symbol,
      'startTime': screenData?.startTime?.millisecondsSinceEpoch,
      'endTime': screenData?.endTime?.millisecondsSinceEpoch,
      'direction': 'NEXT',
    });
    return resultJson == null ? null : MSXBorrowModel.fromJson(resultJson);
  }

  //获取杠杆的还款历史
  Future<MSXBorrowModel?> getRepayLoanList({String? fromId, MSXScreenData? screenData}) async {
    final resultJson = await MSXRequest().get(path: '/ex/spot/balance/lever/repay', queryParameters: {
      'fromId': fromId,
      'limit': 20,
      'symbol': screenData?.hasSelectSymbol?.symbol,
      'startTime': screenData?.startTime?.millisecondsSinceEpoch,
      'endTime': screenData?.endTime?.millisecondsSinceEpoch,
      'direction': 'NEXT',
    });
    return resultJson == null ? null : MSXBorrowModel.fromJson(resultJson);
  }

  //获取利息历史
  Future<MSXBorrowModel?> getInterestList({String? fromId, MSXScreenData? screenData}) async {
    final resultJson =
        await MSXRequest().get(path: '/ex/spot/balance/lever/interest', queryParameters: {
      'fromId': fromId,
      'limit': 20,
      'symbol': screenData?.hasSelectSymbol?.symbol,
      'startTime': screenData?.startTime?.millisecondsSinceEpoch,
      'endTime': screenData?.endTime?.millisecondsSinceEpoch,
      'direction': 'NEXT',
    });
    return resultJson == null ? null : MSXBorrowModel.fromJson(resultJson);
  }

  //获取所有市场
  Future<List<MSXSpotMarketConfig?>> getSymbolList({required MSXBizType bizType}) async {
    var list = <MSXSpotMarketConfig>[MSXSpotMarketConfig()];
    final marketConfig = MSXSpotMarketConfigRepository.forProduct(product);
    if (product == MSXSpotProduct.rwa) await marketConfig.ensureMarketConfigReady();
    var spotList = marketConfig.getAllMarketConfig();
    if (bizType == MSXBizType.lever) {
      var marginMarketConfig = await MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi();
      var leverList = spotList.filter((element) =>
          marginMarketConfig.firstWhereOrNull((e) => e.symbol == element.symbol) != null);
      var listSort = leverList.sortedByDescending((element) => element.displayWeight ?? 0);
      list.addAll(listSort);
      return list;
    } else {
      var listSort = spotList.sortedByDescending((element) => element.displayWeight ?? 0);
      list.addAll(listSort);
      return list;
    }
  }

  ///获取小额资产的列表
  Future<MSXSmallExchange?> doEvaluate({required List<MSXSmallExchangeItem> reqList}) async {
    var str = reqList.map((e) => e.toJson()).toList();
    final resultJson = await MSXRequest()
        .post(path: '/ex/fund-trans/fund/convert/doEvaluate', data: {'coinParams': str});
    return resultJson == null ? null : MSXSmallExchange.fromJson(resultJson);
  }

  ///小额资产兑换
  Future doConvert({required List<MSXSmallExchangeItem> reqList}) async {
    var str = reqList.map((e) => e.toJson()).toList();
    final resultJson = await MSXRequest()
        .post(path: '/ex/fund-trans/fund/convert/doConvert', data: {'coinParams': str});
    return resultJson;
  }

  ///维护提示 module: 业务模块：1.现货、2.杠杆、3.ETF、4.ETF指数、5.U本位合约、6.币本位合约、7.全币种合约
  Future<MSXMaintenanceTips?> getMaintainTips(int module) async {
    final resultJson = await MSXRequest().get(
        path: "/ex/app/public/maintain-tips-config",
        queryParameters: {'module': module},
        apiErrorHandler: (error) => true);
    return resultJson == null ? null : MSXMaintenanceTips.fromJson(resultJson);
  }

  ///交易市场 风险提示
  Future<List<MSXTradeRiskWaringItem>?> getTradeRiskWaringMsg() async {
    final resultJson = await MSXRequest()
        .get(path: "/ex/app/public/market-tips-config", queryParameters: {'module': 1});
    if (resultJson is List) {
      return resultJson.map((e) => MSXTradeRiskWaringItem.fromJson(e)).toList();
    }
    return null;
  }

  // RWA 可用余额请求全部资产，普通现货继续按币种筛选和当前法币折算。
  Future<MSXSpotCoinAmountModel?> getCoinAmount({List<String?>? coinName}) async {
    final convert = MSXConvertRepository().currency;
    final resultJson = await (_balanceRequest ?? MSXRequest()).get(
        path: _paths.balances,
        queryParameters: _paths.balancesQuery(
            currencies: coinName?.join(','), convert: convert.toLowerCase()));
    return resultJson == null ? null : MSXSpotCoinAmountModel.fromJson(resultJson);
  }

  //杠杆有资产数据列表
  Future<levermodel.MSXWalletLeverViewModel?> getMarginCoinAmountList() async {
    final convert = MSXConvertRepository().currency;
    final leverAsset =
        await MSXWalletRepository().getMarginAssetData(convert: convert.toLowerCase());
    if (leverAsset == null) {
      return null;
    }
    return leverAsset;
  }

  //杠杆有资产数据列表
  Future<MSXMarginCoinAmountBean?> getMarginCoinAmount(String? symbol) async {
    final convert = MSXConvertRepository().currency;

    final resultJson = await MSXRequest().get(
        path: "/ex/spot/balance/lever/balance",
        queryParameters: {"symbol": symbol, "convert": convert.toLowerCase()});
    if (resultJson == null) {
      return null;
    }
    var bean = MSXMarginCoinAmountBean.fromJson(resultJson);

    final symbolConfig =
        MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: bean.symbol ?? '');

    var quoteCoinConfig =
        MSXCurrencyConfigRepository().getCurrencyConfigById(currencyId: bean.quote?.currencyId ?? 0);
    var baseCoinConfig =
        MSXCurrencyConfigRepository().getCurrencyConfigById(currencyId: bean.base?.currencyId ?? 0);

    bean.quote?.accuracy = quoteCoinConfig?.maxPrecision;
    bean.quote?.coinLogo = quoteCoinConfig?.logo;
    bean.quote?.coinFullName = quoteCoinConfig?.fullName;
    bean.quote?.coinPrecision = symbolConfig?.quoteCurrencyPrecision;
    bean.quote?.convertAmount = coinConvertAmount(bean.quote?.currency, bean.quote?.totalAmount);

    bean.base?.accuracy = baseCoinConfig?.maxPrecision;
    bean.base?.coinLogo = baseCoinConfig?.logo;
    bean.base?.coinFullName = baseCoinConfig?.fullName;
    bean.base?.coinPrecision = symbolConfig?.baseCurrencyPrecision;
    bean.base?.convertAmount = coinConvertAmount(bean.base?.currency, bean.base?.totalAmount);

    return bean;
  }

  //计算折合价
  String? coinConvertAmount(String? quoteCurrency, String? price) {
    final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: quoteCurrency ?? 'usdt', amount: price ?? '0', fiat: MSXConvertRepository().currency);
    return eqPrice;
  }

  //获取折合币种符号
  Future<Pair<String?, String?>> getConvertCoinUnit() async {
    var convert = MSXConvertRepository().currency;
    var unit = MSXConvertRepository().getLegalTenderUnit();
    return Pair(convert, unit);
  }

  //限价委托单修改
  Future modifyOrder({required Map<String, String?> mapValue}) async {
    // RWA 的 path 版本只接收改单字段，订单 ID 留在路径中。
    final requestData = product == MSXSpotProduct.rwa
        ? (Map<String, String?>.from(mapValue)..remove('orderId'))
        : mapValue;
    final resultJson = await _orderClient.put(
        path: '$_order/${mapValue['orderId']}',
        routeTemplate: '$_order/:orderId',
        data: requestData);
    return resultJson;
  }

  //单笔下单：限价单，市价单
  Future doOrder(
    MSXSpotMarketConfig? spotMarketBean, {
    required int state,
    required MSXSpotDoOrderModel orderType,
    required MSXBizType bizType,
    String? triggerPrice,
    String? price,
    String? quantity,
    String? quoteQty,
    String? activePrice,
    String? turnRate,
    String? priceDiff,
  }) async {
    String urlPath = orderType == MSXSpotDoOrderModel.limit || orderType == MSXSpotDoOrderModel.market
        ? _order
        : _entrustOrder;
    if ((spotMarketBean != null && spotMarketBean.isCallAuction == true)) {
      urlPath = _preOrder;
    }

    String mType;
    switch (orderType) {
      case MSXSpotDoOrderModel.limit:
        mType = 'LIMIT';
        break;
      case MSXSpotDoOrderModel.market:
        mType = 'MARKET';
        break;
      case MSXSpotDoOrderModel.profitLoss:
        mType = 'ENTRUST_PROFIT';
        break;
      case MSXSpotDoOrderModel.tracking:
        mType = 'ENTRUST_TRACK';
        break;
    }
    // FirebaseAnalyticsUtil.logBeginCheckout(
    //   currency: symbol ?? '',
    //   num: quantity ?? '',
    //   quoteQty: quoteQty?? '',
    //   price: price ?? '',
    //   side: state == 0 ? 'BUY' : 'SELL',
    //   type: mType,
    // );

    FirebaseAnalyticsUtil.logBeginCheckout(
      currency: spotMarketBean?.quoteCurrency ?? "",
      amount: quantity ?? '',
      price: price ?? '',
      items: spotMarketBean?.symbol ?? "",
    );
    final requestData = {
      //交易对
      'symbol': spotMarketBean?.symbol ?? "",
      //买卖方向 ex:BUY,SELL
      'side': state == 0 ? 'BUY' : 'SELL',
      ////订单类型 ex:LIMIT,MARKET,ENTRUST_PROFIT,ENTRUST_TRACK
      'type': mType,
      'timeInForce': orderType == MSXSpotDoOrderModel.limit || orderType == MSXSpotDoOrderModel.profitLoss
          ? 'GTC'
          : 'IOC',
      //业务类型 ex:SPOT,LEVER
      'bizType': bizType.value,
      //价格,限价必填，市价不填
      'price': price,
      //数量，卖出填，买入不填
      'quantity': quantity,
      //金额
      'quoteQty': quoteQty,
      //触发价格
      'triggerPrice': triggerPrice,
      //激活价格
      'activePrice': activePrice,
      //回调幅度
      'turnRate': turnRate,
      //价距
      'priceDiff': priceDiff
    };
    return _orderClient.post(
        path: urlPath, data: requestData, isBehaviorTracker: true);
  }

  //当前挂单查询-限价，市价
  Future<List<MSXSpotOrderInfo>?> getTradeEntrust({required MSXBizType bizType}) async {
    String path = "";
    Map<String, dynamic>? queryParameters;
    if (bizType == MSXBizType.stock) {
      path = "/ex/equity/order/open-order";
    } else {
      path = _paths.order('open-order');
      queryParameters = {'bizType': bizType.value};
    }
    try {
      final resultJson = await _orderClient.get(path: path, queryParameters: queryParameters);
      if (resultJson is List) {
        return resultJson.map((e) => MSXSpotOrderInfo.fromJson(e)).toList();
      }
      return null;
    } on MSXJCBizError catch (error, stackTrace) {
      logger.e(
        '[spot-order-list] code=${error.code}, message=${error.message}',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } on DioException catch (error, stackTrace) {
      logger.e(
        '[spot-order-list] http status=${error.response?.statusCode}, message=${error.message}',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  //盘前交易当前挂单查询-限价
  Future<List<MSXSpotOrderInfo>?> getPreOrderTradeEntrust() async {
    final resultJson = await _orderClient.get(path: _preOrderList);
    if (resultJson is List) {
      return resultJson.map((e) => MSXSpotOrderInfo.fromJson(e)).toList();
    }
    return null;
  }

  //当前挂单-止盈止损，跟踪委托
  Future<List<MSXSpotOrderInfo>?> getEntrustOrderProfitTrack({required MSXBizType bizType}) async {
    final resultJson = await _orderClient.get(
        path: _entrustOrderList,
        queryParameters: {'bizType': bizType.value}).onError((error, stackTrace) {
      logger.e('$error');
    });
    if (resultJson is List) {
      return resultJson.map((e) => MSXSpotOrderInfo.fromJson(e)).toList();
    }
    return null;
  }

  //单笔撤单
  Future cancelOrder(Pair<MSXSpotDoOrderModel, String?> value, {required MSXBizType bizType}) async {
    if (bizType == MSXBizType.stock) {
      MSXbitStockTradeRepository.cancelOrderStatic(value);
      final resultJson = await _orderClient.delete(
          path: '/ex/equity/order/order',
          queryParameters: {"orderId": "${value.second}", "platform": "2"},
          isBehaviorTracker: true);
      return resultJson;
    } else {
      final resultJson = await _orderClient.delete(
          path: value.first == MSXSpotDoOrderModel.market
              ? '$_order?orderId=${value.second}'
              : '$_entrustOrderCancel${value.second}',
          routeTemplate: value.first == MSXSpotDoOrderModel.market
              ? null
              : '$_entrustOrderCancel:orderId',
          isBehaviorTracker: true);
      return resultJson;
    }
  }

  //单笔撤单
  Future cancelCallAuctionOrder(Pair<MSXSpotDoOrderModel, String?> value) async {
    final resultJson =
        await _orderClient.delete(
            path: product == MSXSpotProduct.rwa
                ? '$_preOrder/${value.second}'
                : '$_preOrder?orderId=${value.second}',
            routeTemplate:
                product == MSXSpotProduct.rwa ? '$_preOrder/:orderId' : null,
            isBehaviorTracker: true);
    return resultJson;
  }

  //撤销所有委托
  Future cancelAllOrder(String? symbol, MSXBizType bizType) async {
    final resultJson = await _orderClient.delete(
        path: _paths.order('open-order'),
        data: {'symbol': symbol, 'bizType': bizType.value},
        isBehaviorTracker: true);
    return resultJson;
  }

  //现货币种资产列表
  Future<List<MSXWalletUserBalanceModel?>?> spotAssetList(
      MSXSpotMarketConfig? currentSymbolConfig) async {
    if (product == MSXSpotProduct.rwa) {
      // 交易资产合并 assetType=1 配置，普通缓存只为 USDT 等币种提供兜底。
      // 配置异常立即处理，临时失败保留上次成功配置，不阻断余额刷新。
      final configsTask = _loadRwaAssetCurrencies();
      final balances = await _balanceRepository.getSpotBalance(product: product);
      final configs = await configsTask;
      final byCurrency = <String, MSXCurrencyConfig>{
        for (final config in configs)
          if (config.currency?.trim().isNotEmpty == true)
            config.currency!.trim().toLowerCase(): config,
      };
      return balances.map((balance) {
        final config = byCurrency[balance.coinName?.trim().toLowerCase()];
        return config == null ? balance : balance.withCurrencyConfig(config);
      }).toList();
    }
    //所有币种配置
    final quoteCoinConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currentSymbolConfig?.quoteCurrency ?? '');
    final baseCoinConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currentSymbolConfig?.baseCurrency ?? '');
    //现货有资产列表
    final amountList = await _balanceRepository.getSpotBalance(product: product);

    //
    List<MSXWalletUserBalanceModel?> returnList = [];
    amountList.let((self) => returnList.addAll(self));
    if (amountList.any((element) => element.coinName == quoteCoinConfig?.currency) != true) {
      returnList.add(MSXWalletUserBalanceModel(
        coinName: quoteCoinConfig?.currency,
        coinLogo: quoteCoinConfig?.logo,
        coinFullName: quoteCoinConfig?.fullName,
        coinId: quoteCoinConfig?.id?.toString(),
        coinPrecision: quoteCoinConfig?.maxPrecision,
        coinAvailableAmount: '0',
        coinConvert: '0',
        coinConvertAmount: '0',
        coinTotal: '0',
        freeze: '0',
        frozenAmount: '0',
      ));
    }
    if (amountList.any((element) => element.coinName == baseCoinConfig?.currency) != true) {
      returnList.add(MSXWalletUserBalanceModel(
        coinName: baseCoinConfig?.currency,
        coinLogo: baseCoinConfig?.logo,
        coinFullName: baseCoinConfig?.fullName,
        coinId: baseCoinConfig?.id?.toString(),
        coinPrecision: baseCoinConfig?.maxPrecision,
        coinAvailableAmount: '0',
        coinConvert: '0',
        coinConvertAmount: '0',
        coinTotal: '0',
        freeze: '0',
        frozenAmount: '0',
      ));
    }

    List<MSXWalletUserBalanceModel?> assets = returnList
        .filter((element) =>
            element?.coinName == baseCoinConfig?.currency ||
            element?.coinName == quoteCoinConfig?.currency)
        .toList();

    List<MSXWalletUserBalanceModel?> nonAssets = returnList.filter((element) {
      return (element?.isOffLine == false &&
          element?.coinName != baseCoinConfig?.currency &&
          element?.coinName != quoteCoinConfig?.currency);
    }).toList();

    assets.addAll(nonAssets);

    return assets;
  }

  /// 同一个 Repository 保留 RWA 版本和配置，不与普通现货币种缓存混用。
  Future<List<MSXCurrencyConfig>> _loadRwaAssetCurrencies() async {
    try {
      _rwaAssetCurrencies = await _walletRepository.getRwaCurrencies();
    } catch (error) {
      logger.e('RWA trade asset currencies failed type=${error.runtimeType}');
    }
    return _rwaAssetCurrencies;
  }

  //获取杠杆账户数据
  Future<MSXOverviewLeverAccountModel?> getLeverAccount(
      MSXLeverMarketConfig? configBean, String? symbol) async {
    //获取单个杠杆资产
    final resultJson = await MSXRequest()
        .get(path: "/ex/spot/balance/lever/balance", queryParameters: {"symbol": symbol});
    if (resultJson == null) {
      return null;
    }
    var bean = MSXMarginCoinAmountBean.fromJson(resultJson);
    var maxLeverage =
        configBean?.maxLeverage == null ? 0.decimal : configBean?.maxLeverage?.decimal;
    var leverage = maxLeverage! - 1.decimal;
    var baseTradeAmount = bean.base?.availableAmount;
    //可借款数量=  min[capitalAmount * (市场杠杆最大倍数 - 1 ) , 市场配置最大可借数量] -  loanAmount
    var baseCapital =
        bean.base?.capitalAmount == null ? 0.decimal : bean.base?.capitalAmount?.decimal;
    var baseCapitalAmount = baseCapital! * leverage;
    var baseMinAmount =
        MSXDecimalEx.min(baseCapitalAmount, configBean?.maxLoanAmountSell?.decimal ?? 0.decimal);
    var baseLoan = bean.base?.loanAmount == null ? 0.decimal : bean.base?.loanAmount?.decimal;
    var baseCanLoanAmount = baseMinAmount - baseLoan!;
    var quoteTradeAmount = bean.quote?.availableAmount;
    //可借款数量=  min[capitalAmount * (市场杠杆最大倍数 - 1 ) , 市场配置最大可借数量] -  loanAmount
    var quoteCapital =
        bean.quote?.capitalAmount == null ? 0.decimal : bean.quote?.capitalAmount?.decimal;
    var quoteCapitalAmount = quoteCapital! * leverage;
    var quoteMinAmount =
        MSXDecimalEx.min(quoteCapitalAmount, configBean?.maxLoanAmountBuy?.decimal ?? 0.decimal);
    var quoteLoan = bean.quote?.loanAmount == null ? 0.decimal : bean.quote?.loanAmount?.decimal;
    var quoteCanLoanAmount = quoteMinAmount - quoteLoan!;

    var leverBean = MSXOverviewLeverAccountModel(
      marketName: bean.symbol,
      liquidationPrice: "",
      sellCoin: MSXCoinVO(
          coinName: bean.base?.currency,
          tradeAmount: baseTradeAmount.toString(),
          tradeFreezeAmount: bean.base?.frozenAmount,
          hasLoanAmount: bean.base?.loanAmount,
          canLoanAmount: baseCanLoanAmount.toString()),
      buyCoin: MSXCoinVO(
          coinName: bean.quote?.currency,
          tradeAmount: quoteTradeAmount.toString(),
          tradeFreezeAmount: bean.quote?.frozenAmount,
          hasLoanAmount: bean.quote?.loanAmount,
          canLoanAmount: quoteCanLoanAmount.toString()),
    );
    return leverBean;
  }

  //对比输入的步进是否满足条件
  bool tickerSizeConform({required String input, required double? tickerSize}) {
    if (tickerSize == null || input.isEmpty) {
      return true;
    }
    final parsed = Decimal.tryParse(input);
    if (parsed == null) {
      return true;
    }
    if (parsed < Decimal.parse('$tickerSize')) {
      return false;
    }
    return parsed % Decimal.parse('$tickerSize') == Decimal.zero;
  }

  //自动填充的数值
  String? autoAdjustAmount({required String input, required double? tickerSize}) {
    if (tickerSize == null) {
      return null;
    }
    final parsed = Decimal.tryParse(input);
    if (parsed == null) {
      return null;
    }
    if (parsed < Decimal.parse('$tickerSize')) {
      return tickerSize.toDecimalString(isNeedGroupSeparator: false)?.doubleSubmit() ?? '';
    }
    var s1 = parsed;
    var s2 = Decimal.parse('$tickerSize');
    if (s2 == Decimal.zero) {
      s2 = Decimal.one;
    }
    var s3 = s1 / s2;
    var s4 = s3.toDecimal().floor(scale: 0) * s2;
    return s4.toString();
  }
}

abstract class MSXTradeChangedListener {
  ///资产变动相关,所有市场
  void didReceiveTradeAssetChanged(MSXAvailableAsset data);

  ///资产变动ws推送
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance);

  ///订单变动:list:市价，限价单。profitTrackList：止盈止损，跟踪委托单
  void didReceiveTradeOrderChanged(List<MSXSpotOrderInfo>? list, List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data, MSXBizType? bizType);
}

abstract class MSXTradeRepository {
  MSXTradeRepository({required this.bizType, this.delegate});

  MSXTradeChangedListener? delegate;
  MSXBizType bizType;

  /// 开始订阅
  void startAssetFollow() {
    _removeAssetFollow();
    _getAssetData(bizType: bizType);
  }

  /// 停止订阅
  void stopAssetFollow() {
    _removeAssetFollow();
  }

  /// 请求资产
  void _getAssetData({required MSXBizType bizType}) {
    _getAsset(bizType: bizType).then((value) {
      _addAssetFollow();
    }).onError((error, stackTrace) => null);
  }

  ///请求资产数据，现货传coinName币种列表,杠杆传symbol市场
  Future<dynamic> _getAsset({required MSXBizType bizType});

  /// 开始订阅
  void _addAssetFollow() {
    _addTradeAssetFollow();
  }

  void _addTradeAssetFollow();

  /// 取消订阅
  void _removeAssetFollow() {
    _removeTradeAssetFollow();
  }

  void _removeTradeAssetFollow();

  /// 开始订阅
  void startOrderFollow({bool isFollow = true}) {
    if (isFollow) {
      _removeTradeOrderFollow();
    }
    _getOrderData(bizType: bizType, isFollow: isFollow);
  }

  /// 停止订阅
  void stopOrderFollow() {
    _removeTradeOrderFollow();
  }

  /// 请求当前委托
  void _getOrderData({required MSXBizType bizType, bool isFollow = true}) {
    _getOrdering(bizType: bizType).then((value) {
      if (isFollow) {
        _addOrderFollow();
      }
    }).onError((error, stackTrace) => null);
  }

  ///请求当前委托列表
  Future<dynamic> _getOrdering({required MSXBizType bizType});

  /// 开始订阅
  void _addOrderFollow() {
    _addTradeOrderFollow();
  }

  void _addTradeOrderFollow();

  void _removeTradeOrderFollow();
}

class MSXSpotTradeWsRepository extends MSXTradeRepository with SpotPrivateListener {
  MSXSpotTradeWsRepository({
    required super.bizType,
    super.delegate,
    this.product = MSXSpotProduct.spot,
  });

  final MSXSpotProduct product;

  @override
  void _addTradeAssetFollow() {
    SpotPrivateWsManager().addChannel(SpotPrivateTopic(SpotPrivateEvent.balance),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    SpotPrivateWsManager().addListener(this);
  }

  @override
  Future _getAsset({required MSXBizType bizType}) async {
    if (bizType == MSXBizType.stock) {
      final result = await MSXbitStockTradeRepository.getCoinAmount();
      if (result != null) {
        var map = <String, MSXAvailable>{};
        result.assets?.forEach((element) {
          if (element.currency != null) {
            map[element.currency!] = MSXAvailable(
                quoteAvailable: element.availableAmount,
                quotaCurrency: element.currency,
                baseAvailable: element.availableAmount,
                baseCurrency: element.currency);
          }
        });
        //资产
        delegate?.didReceiveTradeAssetChanged(MSXAvailableAsset(asset: map, bizType: MSXBizType.spot));
      }
    }
    if (bizType == MSXBizType.spot) {
      final result = await MSXSpotTradeRepository(product: product).getCoinAmount();
      if (result != null) {
        var map = <String, MSXAvailable>{};
        result.assets?.forEach((element) {
          if (element.currency != null) {
            map[element.currency!] = MSXAvailable(
                quoteAvailable: element.availableAmount,
                quotaCurrency: element.currency,
                baseAvailable: element.availableAmount,
                baseCurrency: element.currency);
          }
        });
        //现货全部币种资产
        delegate?.didReceiveTradeAssetChanged(MSXAvailableAsset(asset: map, bizType: MSXBizType.spot));
      }
    }
    if (bizType == MSXBizType.lever) {
      final result = await MSXSpotTradeRepository().getMarginCoinAmountList();
      if (result != null) {
        var map = <String, MSXAvailable>{};
        result.assets?.forEach((element) {
          if (element?.symbol != null) {
            map[element?.symbol ?? ''] = MSXAvailable(
                quoteAvailable: element?.quote?.availableAmount,
                quotaCurrency: element?.quote?.currency,
                baseAvailable: element?.base?.availableAmount,
                baseCurrency: element?.base?.currency);
          }
        });
        //杠杆全部资产
        delegate?.didReceiveTradeAssetChanged(MSXAvailableAsset(asset: map, bizType: MSXBizType.lever));
      }
    }
  }

  @override
  void _removeTradeAssetFollow() {
    SpotPrivateWsManager().removeChannel(
        SpotPrivateTopic(
          SpotPrivateEvent.balance,
        ),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    SpotPrivateWsManager().removeListener(this);
  }

  @override
  void didReceiveBalanceChange(SpotPrivateWsManager manager, MSXSpotBalance balance) {
    if (bizType == MSXBizType.spot &&
        !product.acceptsBalanceCategory(balance.balanceCategory)) {
      return;
    }
    delegate?.didReceiveTradeAssetChangeNotices(balance);
  }

  @override
  void didReceiveOrderChange(SpotPrivateWsManager manager, MSXSpotOrderInfo order) {
    // 两类现货共用 SPOT 订单类别；杠杆仍由原业务类型分发。
    if (bizType == MSXBizType.spot &&
        !product.acceptsOrderCategory(order.orderCategory)) {
      return;
    }
    delegate?.didReceiveTradeOrderChanged(null, null, order, order.bizType);
  }

  @override
  void _addTradeOrderFollow() {
    SpotPrivateWsManager().addChannel(SpotPrivateTopic(SpotPrivateEvent.order),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    SpotPrivateWsManager().addListener(this);
  }

  @override
  Future _getOrdering({required MSXBizType bizType}) async {
    if (bizType == MSXBizType.stock) {
      var result = await MSXSpotTradeRepository(product: product)
          .getTradeEntrust(bizType: bizType);
      delegate?.didReceiveTradeOrderChanged(result, null, null, bizType);
    } else {
      var result = await MSXSpotTradeRepository(product: product)
          .getTradeEntrust(bizType: bizType);
      var resultProfitTrack =
          await MSXSpotTradeRepository(product: product)
              .getEntrustOrderProfitTrack(bizType: bizType);
      delegate?.didReceiveTradeOrderChanged(result, resultProfitTrack, null, bizType);
    }
  }

  @override
  void _removeTradeOrderFollow() {
    SpotPrivateWsManager().removeChannel(
        SpotPrivateTopic(
          SpotPrivateEvent.order,
        ),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    SpotPrivateWsManager().removeListener(this);
  }
}

typedef SpotOrderBookHistoryFun = List<MSXSpotOrderInfo> Function();
