import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_aviable_asset_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

class MSXbitStockTradeRepository {
  final String _exMarket = '/ex/market';

  /// 获取用户配置
  // String get _referenceNoticeGet => '$_exMarket/private/reference-notice/get';

  // 下单接口
  String get _order => '/ex/equity/order/order';

  ///获取用户配置
  // Future<JuBitReferenceNoticeModel?> getReferenceNotice() async {
  //   final resultJson = await MSXRequest()
  //       .get(path: _referenceNoticeGet, queryParameters: {'noticeType': 1});
  //   return resultJson == null
  //       ? null
  //       : JuBitReferenceNoticeModel.fromJson(resultJson);
  // }

  MSXSpotTradeScreenType getScreenType({int? tabIndex}) {
    if (tabIndex == 1) {
      return MSXSpotTradeScreenType.all;
    }
    if (tabIndex == 2) {
      return MSXSpotTradeScreenType.deal;
    }
    return MSXSpotTradeScreenType.other;
  }

  /// 获取股票资产
  static Future<MSXSpotCoinAmountModel?> getCoinAmount({List<String?>? coinName}) async {
    final resultJson = await MSXRequest().get(path: "/ex/equity/balance/balances", queryParameters: {
      "currencies": coinName?.join(','),
    });
    return resultJson == null ? null : MSXSpotCoinAmountModel.fromJson(resultJson);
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

  //单笔下单：限价单，市价单
  Future doOrder(MSXSpotMarketConfig? spotMarketBean,
      {required int state,
      required MSXSpotDoOrderModel orderType,
      required MSXBizType bizType,
      String? price,
      String? quantity,
      String? quoteQty,

      /// 单位 1手=多少股
      int? lotSize,

      /// 平台
      String? platform}) async {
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
    final requestData = <String, dynamic>{
      //交易对
      'symbol': spotMarketBean?.symbol ?? "",
      //买卖方向 ex:BUY,SELL
      'side': state == 0 ? 'BUY' : 'SELL',
      ////订单类型 ex:LIMIT,MARKET,ENTRUST_PROFIT,ENTRUST_TRACK
      'type': mType,
      'timeInForce': orderType == MSXSpotDoOrderModel.limit || orderType == MSXSpotDoOrderModel.profitLoss
          ? 'GTC'
          : 'IOC',
      //业务类型 股票
      'bizType': 'EQUITY',
      'lotSize': lotSize ?? 1,
    };

    // 只在不为null时添加
    if (price != null) {
      requestData['price'] = price;
    }
    if (quantity != null) {
      requestData['quantity'] = quantity;
    }
    if (quoteQty != null) {
      requestData['quoteQty'] = quoteQty;
    }
    if (platform != null) {
      requestData['platform'] = platform.toUpperCase();
    }

    final resultJson = await MSXRequest().post(path: _order, data: requestData);
    return resultJson;
  }

  //当前挂单查询-限价，市价
  Future<List<MSXSpotOrderInfo>?> getTradeEntrust({required MSXBizType bizType}) async {
    final resultJson = await MSXRequest()
        .get(path: "/ex/equity/order/open-order", queryParameters: {'bizType': bizType.value});
    if (resultJson is List) {
      return resultJson.map((e) => MSXSpotOrderInfo.fromJson(e)).toList();
    }
    return null;
  }

  //单笔撤单
  Future cancelOrder(Pair<MSXSpotDoOrderModel, String?> value) async {
    final resultJson = await MSXRequest().delete(
        path: _order,
        queryParameters: {
          "orderId": "${value.second}",
          "platform": "2",
        },
        isBehaviorTracker: true);

    return resultJson;
  }

  static Future cancelOrderStatic(Pair<MSXSpotDoOrderModel, String?> value) async {
    final resultJson = await MSXRequest().delete(
        path: '/ex/equity/order/order',
        queryParameters: {"orderId": "${value.second}", "platform": "2"},
        isBehaviorTracker: true);
    return resultJson;
  }

  //撤销所有委托
  Future cancelAllOrder(String? symbol, MSXBizType bizType) async {
    final resultJson = await MSXRequest().delete(
        path: '/ex/equity/order/open-order',
        data: {'symbol': symbol, 'bizType': bizType.value},
        isBehaviorTracker: true);
    return resultJson;
  }

  //对比输入的步进是否满足条件
  bool tickerSizeConform({required String input, required double? tickerSize}) {
    if (tickerSize == null || input.isEmpty) {
      return true;
    }
    if (Decimal.parse(input) < Decimal.parse('$tickerSize')) {
      return false;
    }
    return Decimal.parse(input) % Decimal.parse('$tickerSize') == Decimal.zero;
  }

  /// 步进映射表，已改为Map结构
  final Map<String, List<Map<String, double>>> stepMap = {
    "01": [
      {"min": 0.01, "max": 0.25, "value": 0.001},
      {"min": 0.25, "max": 0.5, "value": 0.005},
      {"min": 0.5, "max": 10, "value": 0.01},
      {"min": 10, "max": 20, "value": 0.01},
      {"min": 20, "max": 50, "value": 0.02},
      {"min": 50, "max": 100, "value": 0.05},
      {"min": 100, "max": 200, "value": 0.1},
      {"min": 200, "max": 500, "value": 0.2},
      {"min": 500, "max": 1000, "value": 0.5},
      {"min": 1000, "max": 2000, "value": 1.0},
      {"min": 2000, "max": 5000, "value": 2.0},
      {"min": 5000, "max": 9995, "value": 5.0},
    ],
    "04": [
      {"min": 0.01, "max": 1, "value": 0.001},
      {"min": 1, "max": 5, "value": 0.002},
      {"min": 5, "max": 10, "value": 0.005},
      {"min": 10, "max": 20, "value": 0.01},
      {"min": 20, "max": 100, "value": 0.02},
      {"min": 100, "max": 200, "value": 0.05},
      {"min": 200, "max": 500, "value": 0.1},
      {"min": 500, "max": 1000, "value": 0.2},
      {"min": 1000, "max": 2000, "value": 0.5},
      {"min": 2000, "max": 9999, "value": 1.0},
    ],
  };

  /// 获取TickerSize
  double? getTickerSize({required String input, MSXStockStateModel? symbolState}) {
    if (symbolState?.spreadTableCode.isNotNullOrEmpty ?? false) {
      var stepList = stepMap[symbolState?.spreadTableCode ?? ''];
      double inputValue = double.tryParse(input) ?? 0.0;
      var map = stepList?.firstOrNullWhere((step) {
        return inputValue >= (step['min'] ?? 0.0) && inputValue < (step['max'] ?? 0.0);
      });
      if (map != null) {
        return map['value'];
      }
    }
    return null;
  }

  //自动填充的价格
  String? autoAdjustPrice({required String input, MSXStockStateModel? symbolState}) {
    double? tickerSize = getTickerSize(input: input, symbolState: symbolState);
    if (tickerSize == null) {
      return input;
    }
    if (Decimal.parse(input) < Decimal.parse('$tickerSize')) {
      return tickerSize.toDecimalString(isNeedGroupSeparator: false)?.doubleSubmit() ?? '';
    }
    var s1 = Decimal.parse(input);
    var s2 = Decimal.parse('$tickerSize');
    if (s2 == Decimal.zero) {
      s2 = Decimal.one;
    }
    var s3 = s1 / s2;
    var s4 = s3.toDecimal().floor(scale: 0) * s2;
    return s4.toString();
  }
}

abstract class MSXStockTradeChangedListener {
  ///资产变动相关,所有市场
  void didReceiveTradeAssetChanged(MSXAvailableAsset data);

  ///资产变动ws推送
  void didReceiveTradeAssetChangeNotices(MSXSpotBalance spotBalance);

  ///订单变动:list:市价，限价单。profitTrackList：止盈止损，跟踪委托单
  void didReceiveTradeOrderChanged(List<MSXSpotOrderInfo>? list, List<MSXSpotOrderInfo>? profitTrackList,
      MSXSpotOrderInfo? data, MSXBizType? bizType);
}

abstract class MSXBitStockTradeRepository {
  MSXBitStockTradeRepository({required this.bizType, this.delegate});

  MSXStockTradeChangedListener? delegate;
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

class MSXBitStockTradeWsRepository extends MSXBitStockTradeRepository with StockPrivateListener {
  MSXBitStockTradeWsRepository({
    required super.bizType,
    super.delegate,
  });

  @override
  void _addTradeAssetFollow() {
    StockPrivateWsManager().addChannel(StockPrivateTopic(StockPrivateEvent.balance),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    StockPrivateWsManager().addListener(this);
  }

  @override
  Future _getAsset({required MSXBizType bizType}) async {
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
      //现货全部币种资产
      delegate?.didReceiveTradeAssetChanged(MSXAvailableAsset(asset: map, bizType: MSXBizType.stock));
    }
  }

  @override
  void _removeTradeAssetFollow() {
    StockPrivateWsManager().removeChannel(
        StockPrivateTopic(
          StockPrivateEvent.balance,
        ),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    StockPrivateWsManager().removeListener(this);
  }

  @override
  void didReceiveBalanceChange(StockPrivateWsManager manager, MSXSpotBalance balance) {
    delegate?.didReceiveTradeAssetChangeNotices(balance);
  }

  @override
  void didReceiveOrderChange(StockPrivateWsManager manager, MSXSpotOrderInfo order) {
    delegate?.didReceiveTradeOrderChanged(null, null, order, order.bizType);
  }

  @override
  void _addTradeOrderFollow() {
    StockPrivateWsManager().addChannel(StockPrivateTopic(StockPrivateEvent.order),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    StockPrivateWsManager().addListener(this);
  }

  @override
  Future _getOrdering({required MSXBizType bizType}) async {
    var result = await MSXbitStockTradeRepository().getTradeEntrust(bizType: bizType);
    delegate?.didReceiveTradeOrderChanged(result, null, null, bizType);
  }

  @override
  void _removeTradeOrderFollow() {
    StockPrivateWsManager().removeChannel(
        StockPrivateTopic(
          StockPrivateEvent.order,
        ),
        listenKey: MSXUserInfoManager().getUserInfo()?.token);
    StockPrivateWsManager().removeListener(this);
  }
}
