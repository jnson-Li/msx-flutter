import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_contract_type.dart';
import 'package:msx/msx_futures/msx_models/msx_rwa_contract_types.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';

extension MSXFuturesSymbolModelEx on MSXFuturesSymbolModel {
  bool get isUBased {
    return underlyingType == "U_BASED";
  }

  /// 是否是永续
  bool get isPerpetual => contractType == "PERPETUAL";

  /// 是否是预测
  bool get isPredict => contractType == "PREDICT";

  /// 只有明确的到期类型才是交割，RWA 不参与交割结算和临近交割禁开仓判断。
  bool get isDelivery => isFuturesDeliveryContractType(contractType);

  // 是否在创新区
  bool get isInnovation {
    // final innovationId = ["dev", "test"].contains(MSXRequest().apiEvn) ? 53 : 2;
    const innovationId = kDebugMode ? 53 : 2;
    return plates.contains(innovationId);
  }

  // 数量精度 (使用FuturesDataCenter.getCountPrecision())
  // int get amountsMaxF

  // 币种精度
  int get coinPrecision {
    return isUBased ? quoteCoinDisplayPrecision : baseCoinDisplayPrecision;
  }

  // 面值精度
  int get parPrecision {
    if (contractSize >= 1) {
      return 0;
    }
    final par = "$contractSize";
    int dotIndex = par.indexOf('.');
    if (dotIndex == -1) {
      return 0; // 没有小数部分
    } else {
      return par.length - dotIndex - 1;
    }
  }

  // 价格单位
  String get priceUnit {
    return isUBased ? quoteCoin.toUpperCase() : quoteCoin.toUpperCase();
  }

  // 币种单位
  String get coinUnit {
    return isUBased ? quoteCoin.toUpperCase() : baseCoin.toUpperCase();
  }

  /// 买方向的币种
  String get buySymble {
    if (underlyingType == "U_BASED") {
      return quoteCoin.toUpperCase();
    } else {
      return baseCoin.toUpperCase();
    }
  }

  /// 卖方向的币种
  String get sellSymble {
    if (underlyingType == "U_BASED") {
      return baseCoin.toUpperCase();
    } else {
      return quoteCoin.toUpperCase();
    }
  }

  String singleShowName(BuildContext context) {
    String contractTypeDec = contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    String symbolName = symbol.replaceAll('_', '');
    return "${symbolName.toUpperCase()} $contractTypeDec";
  }

    String singleOnlyName(BuildContext context) {  
      String symbolName = symbol.replaceAll('_', '');
      return symbolName.toUpperCase();
  }

  String futureType(BuildContext context) {
    String contractTypeDec = contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    return contractTypeDec;
  }

  String showName(BuildContext context) {
    String symbolName = symbol.replaceAll('_', '');
    return symbolName.toUpperCase();
  }

  String deliveryNotPostionShowName(BuildContext context) {
    final symbolName = pair.toUpperCase().replaceAll("_", "");
    String suffix = symbol.toUpperCase();
    if (symbol.length > 4) {
      suffix = symbol.substring(0, 4).toUpperCase();
    }
    return "$symbolName $suffix";
  }

  String showType(BuildContext context) {
    if (contractType.isNullOrEmpty) {
      return context.l10n().futures_perpetual;
    }
    if (isPredict) {
      return context.l10n().flutter_futures_forecast;
    }
    if (isDelivery) {
      // 交割特殊处理
      var res = context.l10n().futures_delivery;
      res = MSXAppInfoManager().languageIsChinese() ? cnName : enName;
      if (res.length > 8) {
        res = res.replaceRange(res.length - 6, res.length - 4, "");
      }
      res = res.replaceAll("$pair ", "");
      return res;
    }
    return context.l10n().futures_perpetual;
  }

  // 历史记录里面的选择项
  String historyShowName(BuildContext context) {
    String name = "";
    if (isDelivery) {
      // 交割合约
      String symbolName = pair.toUpperCase().replaceAll("_", "");
      String suffix = "";
      if (symbol.isNotNullOrEmpty) {
        suffix = symbol.substring(symbol.length - 4);
      }
      name = symbolName + suffix;
    } else {
      if (contractType.toUpperCase() == "PREDICT") {
        if (MSXAppInfoManager().languageIsChinese()) {
          name = cnName;
        } else {
          name = enName;
        }
      } else {
        String contractTypeDec = "";
        if (contractType.toUpperCase() == "PERPETUAL") {
          contractTypeDec = context.l10n().futures_perpetual;
        } else {
          contractTypeDec = context.l10n().futures_delivery;
        }
        String symbolName = symbol.toUpperCase().replaceAll("_", "");
        name = "$symbolName $contractTypeDec";
      }
    }
    return name;
  }

  ///交易对展示名称
  /// 永续 BTCUSDT
  /// 交割 BTCUSDT
  /// 预测 cnName  enName
  String? marketNameShow() {
    if (isPerpetual) {
      return symbol.toUpperCase().replaceAll("_", "");
    } else if (isPredict) {
      return MSXAppInfoManager().languageIsChinese() ? cnName : enName;
    } else if (isDelivery) {
      return pair.toUpperCase().replaceAll("_", "");
    }
    return symbol;
  }

  ///交割名称
  String? get deliveryName => MSXAppInfoManager().languageIsChinese()
      ? cnName.replaceAll(pair, "")
      : enName.replaceAll(pair, "");

  Object encode() {
    return <Object?>[
      id,
      baseCoin,
      baseCoinDisplayPrecision,
      baseCoinPrecision,
      contractSize,
      contractType,
      depthPrecisionMerge,
      initLeverage,
      labels,
      liquidationFee,
      makerFee,
      maxEntrusts,
      maxOpenOrders,
      minNotional,
      minPrice,
      maxPrice,
      minQty,
      multiplierDown,
      multiplierUp,
      onboardDate,
      maxNotional,
      pricePrecision,
      quantityPrecision,
      quoteCoin,
      quoteCoinDisplayPrecision,
      quoteCoinPrecision,
      state,
      supportEntrustType,
      supportOrderType,
      supportTimeInForce,
      symbol,
      takerFee,
      tradeSwitch,
      underlyingType,
      marketTakeBound,
      initPositionType,
      supportPositionType,
      isDisplay,
      enDesc,
      cnDesc,
      cnName,
      enName,
      minStepPrice,
      deliveryDate,
      pair,
      plates,
      fastTrackCallbackRate1,
      fastTrackCallbackRate2,
      minTrackCallbackRate,
      maxTrackCallbackRate,
      spotCoin,
      basicMaintMarginRate,
      basicStartMarginRate,
      contractSizeString,
      productType,
      maxQty,
      openSwitch,
      symbolGroupId,
      latestPriceDeviation,
      isCollection,
      isOpenApi,
    ];
  }
}

class MSXFuturesMarketConfigVersion {
  /// 合约市场配置
  List<MSXFuturesSymbolModel>? symbols;

  /// 版本
  String? version;

  /// 时间
  int? time;

  MSXFuturesMarketConfigVersion({this.symbols, this.version, this.time});

  MSXFuturesMarketConfigVersion.fromJson(dynamic json) {
    // final ss = json['symbols'];
    if (json is List) {
      symbols = json.map((e) => MSXFuturesSymbolModel.fromMap(e)).toList();
    }
    // version = json['version'];
    // time = json['time'];
  }
}

class MSXFuturesSymbolModel {
  int id = 0;

  ///最小价格变动单位
  double minStepPrice = 0.0;

  /// 标的资产
  String baseCoin = "";

  /// 标的资产实际币种
  String spotCoin = '';

  /// RWA 公司中文名。行情副标题在中文、繁体下使用。
  String? companyNameZh;

  /// RWA 公司英文名。行情副标题在其他语言下使用。
  String? companyNameEn;

  /// RWA 公司全称 `company_name`。抽屉搜索匹配，不用于副标题。
  String? companyName;

  /// 报价资产
  String quoteCoin = "";

  /// 标的币种精度
  int baseCoinPrecision = 0;

  /// 标的币种显示精度(预期)币本位
  int baseCoinDisplayPrecision = 0;

  /// 基础维持保证金率
  double basicMaintMarginRate = 0.0;

  /// 基础起始保证金率
  double basicStartMarginRate = 0.0;

  /// 合约乘数
  double contractSize = 0.0;

  /// 用于展示 1张 = ？？？btc
  String contractSizeString = "";

  /// 预测合约的交割时间
  int deliveryDate = 0;

  /// 合约类型，永续，交割, 预测(PREDICT)
  String contractType = "";
  String productType = '';

  /// 初始杠杆倍数
  int initLeverage = 0;

  /// 初始化仓位类型
  String initPositionType = "";

  /// maker手续费
  double makerFee = 0.0;

  /// 最多open条件单
  int maxEntrusts = 0;

  /// 最大名义价值
  double maxNotional = 0.0;

  /// 最多open订单
  int maxOpenOrders = 0;

  /// 最大价格
  double maxPrice = 0.0;

  /// 最大数量
  double maxQty = 0.0;

  /// 最小名义价值
  double minNotional = 0.0;

  /// 最小价格
  double minPrice = 0.0;

  /// 最小数量
  double minQty = 0.0;

  /// 限价卖单下限百分比
  double multiplierDown = 0.0;

  /// 限价买单价格上限百分比
  double multiplierUp = 0.0;

  /// 标的交易对
  String pair = "";

  /// 价格精度
  int pricePrecision = 0;

  /// 数量精度
  int quantityPrecision = 0;

  /// 报价币种精度
  int quoteCoinPrecision = 0;

  /// 报价币种显示精度（实际） u本位
  int quoteCoinDisplayPrecision = 0;

  /// 状态
  int state = 0;

  /// 支持计划委托类型
  String supportEntrustType = "";

  /// 支持订单类型
  String supportOrderType = "";

  /// 支持有效方式
  String supportTimeInForce = "";

  /// 支持仓位类型
  String supportPositionType = "";

  /// 至少识别一种有效类型才视为配置可用，避免把缺失配置误报为币对不支持。
  bool get hasSupportedPositionTypes =>
      supportsPositionType('CROSSED') || supportsPositionType('ISOLATED');

  /// 接口使用逗号分隔的完整类型名；缺失或未知配置不授予切换能力。
  bool supportsPositionType(String type) =>
      (type == 'CROSSED' || type == 'ISOLATED') &&
      supportPositionType.split(',').map((value) => value.trim()).contains(type);

  /// 币种中文
  String cnName = "";

  /// 币种英文
  String enName = "";

  /// 开启状态
  bool tradeSwitch = false;
  bool openSwitch = false;

  /// 开启时间
  int onboardDate = 0;

  String cnDesc = "";
  String enDesc = "";

  /// 交易对
  String symbol = "";
  /// RWA 股票合约标识；普通合约为空。
  String instrumentId = "";
  MSXStockType? stockType;
  int symbolGroupId = 0;

  /// taker手续费
  double takerFee = 0.0;

  ///  标的类型，币本位，u本位 U_BASED / COIN_BASED
  String underlyingType = "";

  //强平手续费率
  String liquidationFee = "";

  double marketTakeBound = 0.0;

  // HTTP 和缓存保留原始十进制文本；旧原生协议仅提供 double，在模型边界兼容。
  final String? takerFeeText;
  final String? marketTakeBoundText;
  final String? minQtyText;
  final String? minNotionalText;
  final String? maxNotionalText;

  String get tradeTakerFee => takerFeeText ?? takerFee.toString();
  String get tradeContractSize => contractSizeString.trim().isNotEmpty
      ? contractSizeString
      : contractSize.toString();
  String get tradeMarketTakeBound =>
      marketTakeBoundText ?? marketTakeBound.toString();
  String get tradeMinQty => minQtyText ?? minQty.toString();
  String get tradeMinNotional => minNotionalText ?? minNotional.toString();
  String get tradeMaxNotional => maxNotionalText ?? maxNotional.toString();
  double latestPriceDeviation = 0.0;

  /// 是否收藏了改币种
  bool isCollection = false;

  /// 深度合并档位
  int depthPrecisionMerge = 0;

  /// 是否展示
  bool isDisplay = false;
  bool isOpenApi = false;

  List<String> labels = [];

  // 板块
  List<int> plates = [];

  /// 跟踪委托-快捷回调率1
  String fastTrackCallbackRate1 = "";

  /// 跟踪委托-快捷回调率2
  String fastTrackCallbackRate2 = "";

  /// 跟踪委托
  String minTrackCallbackRate = "";

  /// 跟踪委托
  String maxTrackCallbackRate = "";

  MSXFuturesSymbolModel({
    required this.id,
    required this.minStepPrice,
    required this.baseCoin,
    required this.spotCoin,
    required this.quoteCoin,
    required this.baseCoinPrecision,
    required this.baseCoinDisplayPrecision,
    required this.basicMaintMarginRate,
    required this.basicStartMarginRate,
    required this.contractSize,
    required this.contractSizeString,
    required this.deliveryDate,
    required this.contractType,
    required this.productType,
    required this.initLeverage,
    required this.initPositionType,
    required this.makerFee,
    required this.maxEntrusts,
    required this.maxNotional,
    required this.maxOpenOrders,
    required this.maxPrice,
    required this.maxQty,
    required this.minNotional,
    required this.minPrice,
    required this.minQty,
    required this.multiplierDown,
    required this.multiplierUp,
    required this.pair,
    required this.pricePrecision,
    required this.quantityPrecision,
    required this.quoteCoinPrecision,
    required this.quoteCoinDisplayPrecision,
    required this.state,
    required this.supportEntrustType,
    required this.supportOrderType,
    required this.supportTimeInForce,
    required this.supportPositionType,
    required this.cnName,
    required this.enName,
    required this.tradeSwitch,
    required this.openSwitch,
    required this.onboardDate,
    required this.cnDesc,
    required this.enDesc,
    required this.symbol,
    required this.symbolGroupId,
    required this.takerFee,
    required this.underlyingType,
    required this.liquidationFee,
    required this.marketTakeBound,
    this.takerFeeText,
    this.marketTakeBoundText,
    this.minQtyText,
    this.minNotionalText,
    this.maxNotionalText,
    required this.latestPriceDeviation,
    required this.isCollection,
    required this.depthPrecisionMerge,
    required this.isDisplay,
    required this.isOpenApi,
    required this.labels,
    required this.plates,
    required this.fastTrackCallbackRate1,
    required this.fastTrackCallbackRate2,
    required this.minTrackCallbackRate,
    required this.maxTrackCallbackRate,
    this.instrumentId = "",
    this.stockType,
    this.companyNameZh,
    this.companyNameEn,
    this.companyName,
  });

  factory MSXFuturesSymbolModel.fromNativeModel(MSXFuturesSymbolModel item) {
    return MSXFuturesSymbolModel.fromMap(item.toMap());
  }

  factory MSXFuturesSymbolModel.fromMap(Map<String, dynamic> map) {
    final companyNames = MSXRwaCompanyNames.fromSymbolJson(map);
    return MSXFuturesSymbolModel(
      id: int.tryParse('${map['id']}') ?? 0,
      minStepPrice: double.tryParse('${map['minStepPrice']}') ?? 0.0,
      baseCoin: map['baseCoin'] ?? '',
      spotCoin: map['spotCoin'] ?? '',
      quoteCoin: map['quoteCoin'] ?? '',
      baseCoinPrecision: int.tryParse('${map['baseCoinPrecision']}') ?? 0,
      baseCoinDisplayPrecision: int.tryParse('${map['baseCoinDisplayPrecision']}') ?? 0,
      basicMaintMarginRate: double.tryParse('${map['basicMaintMarginRate']}') ?? 0.0,
      basicStartMarginRate: double.tryParse('${map['basicStartMarginRate']}') ?? 0.0,
      contractSize: double.tryParse('${map['contractSize']}') ?? 0.0,
      contractSizeString:
          map['contractSizeString']?.toString().trim().isNotEmpty == true
          ? map['contractSizeString'].toString()
          : map['contractSize']?.toString() ?? '',
      deliveryDate: int.tryParse('${map['deliveryDate']}') ?? 0,
      contractType: map['contractType'] ?? '',
      productType: map['productType'] ?? '',
      initLeverage: int.tryParse('${map['initLeverage']}') ?? 0,
      initPositionType: map['initPositionType'] ?? '',
      makerFee: double.tryParse('${map['makerFee']}') ?? 0.0,
      maxEntrusts: int.tryParse('${map['maxEntrusts']}') ?? 0,
      maxNotional: double.tryParse('${map['maxNotional']}') ?? 0.0,
      maxOpenOrders: int.tryParse('${map['maxOpenOrders']}') ?? 0,
      maxPrice: double.tryParse('${map['maxPrice']}') ?? 0.0,
      maxQty: double.tryParse('${map['maxQty']}') ?? 0.0,
      minNotional: double.tryParse('${map['minNotional']}') ?? 0.0,
      minPrice: double.tryParse('${map['minPrice']}') ?? 0.0,
      minQty: double.tryParse('${map['minQty']}') ?? 0.0,
      multiplierDown: double.tryParse('${map['multiplierDown']}') ?? 0.0,
      multiplierUp: double.tryParse('${map['multiplierUp']}') ?? 0.0,
      pair: map['pair'] ?? '',
      pricePrecision: int.tryParse('${map['pricePrecision']}') ?? 0,
      quantityPrecision: int.tryParse('${map['quantityPrecision']}') ?? 0,
      quoteCoinPrecision: int.tryParse('${map['quoteCoinPrecision']}') ?? 0,
      quoteCoinDisplayPrecision: int.tryParse('${map['quoteCoinDisplayPrecision']}') ?? 0,
      state: int.tryParse('${map['state']}') ?? 0,
      supportEntrustType: map['supportEntrustType'] ?? '',
      supportOrderType: map['supportOrderType'] ?? '',
      supportTimeInForce: map['supportTimeInForce'] ?? '',
      supportPositionType: map['supportPositionType'] ?? '',
      cnName: map['cnName'] ?? '',
      enName: map['enName'] ?? '',
      tradeSwitch: map['tradeSwitch'] ?? false,
      openSwitch: map['openSwitch'] ?? false,
      onboardDate: int.tryParse('${map['onboardDate']}') ?? 0,
      cnDesc: map['cnDesc'] ?? '',
      enDesc: map['enDesc'] ?? '',
      symbol: map['symbol'] ?? '',
      instrumentId: map['instrumentId']?.toString() ?? '',
      stockType: MSXStockType.fromApiValue(map['stockType']),
      symbolGroupId: int.tryParse('${map['symbolGroupId']}') ?? 0,
      takerFee: double.tryParse('${map['takerFee']}') ?? 0.0,
      underlyingType: map['underlyingType'] ?? '',
      liquidationFee: map['liquidationFee'] ?? '',
      marketTakeBound: double.tryParse('${map['marketTakeBound']}') ?? 0.0,
      takerFeeText: (map['takerFeeText'] ?? map['takerFee'])?.toString(),
      marketTakeBoundText:
          (map['marketTakeBoundText'] ?? map['marketTakeBound'])?.toString(),
      minQtyText: (map['minQtyText'] ?? map['minQty'])?.toString(),
      minNotionalText: (map['minNotionalText'] ?? map['minNotional'])?.toString(),
      maxNotionalText: (map['maxNotionalText'] ?? map['maxNotional'])?.toString(),
      latestPriceDeviation: double.tryParse('${map['latestPriceDeviation']}') ?? 0.0,
      isCollection: map['isCollection'] ?? false,
      depthPrecisionMerge: int.tryParse('${map['depthPrecisionMerge']}') ?? 0,
      isDisplay: map['isDisplay'] ?? false,
      isOpenApi: map['isOpenApi'] ?? false,
      labels: map['labels'] != null ? (map['labels'] as List).map((str) => '$str').toList() : [],
      plates: map['plates'] != null
          ? (map['plates'] as List).map((str) => int.tryParse('$str') ?? 0).toList()
          : [],
      fastTrackCallbackRate1: map['fastTrackCallbackRate1'] ?? '',
      fastTrackCallbackRate2: map['fastTrackCallbackRate2'] ?? '',
      minTrackCallbackRate: map['minTrackCallbackRate'] ?? '',
      maxTrackCallbackRate: map['maxTrackCallbackRate'] ?? '',
      companyNameZh: companyNames.zh,
      companyNameEn: companyNames.en,
      companyName: companyNames.name,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'minStepPrice': minStepPrice,
      'baseCoin': baseCoin,
      'spotCoin': spotCoin,
      'quoteCoin': quoteCoin,
      'baseCoinPrecision': baseCoinPrecision,
      'baseCoinDisplayPrecision': baseCoinDisplayPrecision,
      'basicMaintMarginRate': basicMaintMarginRate,
      'basicStartMarginRate': basicStartMarginRate,
      'contractSize': contractSize,
      'contractSizeString': contractSizeString,
      'deliveryDate': deliveryDate,
      'contractType': contractType,
      'productType': productType,
      'initLeverage': initLeverage,
      'initPositionType': initPositionType,
      'makerFee': makerFee,
      'maxEntrusts': maxEntrusts,
      'maxNotional': maxNotional,
      'maxOpenOrders': maxOpenOrders,
      'maxPrice': maxPrice,
      'maxQty': maxQty,
      'minNotional': minNotional,
      'minPrice': minPrice,
      'minQty': minQty,
      'multiplierDown': multiplierDown,
      'multiplierUp': multiplierUp,
      'pair': pair,
      'pricePrecision': pricePrecision,
      'quantityPrecision': quantityPrecision,
      'quoteCoinPrecision': quoteCoinPrecision,
      'quoteCoinDisplayPrecision': quoteCoinDisplayPrecision,
      'state': state,
      'supportEntrustType': supportEntrustType,
      'supportOrderType': supportOrderType,
      'supportTimeInForce': supportTimeInForce,
      'supportPositionType': supportPositionType,
      'cnName': cnName,
      'enName': enName,
      'tradeSwitch': tradeSwitch,
      'openSwitch': openSwitch,
      'onboardDate': onboardDate,
      'cnDesc': cnDesc,
      'enDesc': enDesc,
      'symbol': symbol,
      'instrumentId': instrumentId,
      'stockType': stockType?.apiValue,
      'symbolGroupId': symbolGroupId,
      'takerFee': takerFee,
      'underlyingType': underlyingType,
      'liquidationFee': liquidationFee,
      'marketTakeBound': marketTakeBound,
      if (takerFeeText != null) 'takerFeeText': takerFeeText,
      if (marketTakeBoundText != null) 'marketTakeBoundText': marketTakeBoundText,
      if (minQtyText != null) 'minQtyText': minQtyText,
      if (minNotionalText != null) 'minNotionalText': minNotionalText,
      if (maxNotionalText != null) 'maxNotionalText': maxNotionalText,
      'latestPriceDeviation': latestPriceDeviation,
      'isCollection': isCollection,
      'depthPrecisionMerge': depthPrecisionMerge,
      'isDisplay': isDisplay,
      'isOpenApi': isOpenApi,
      'labels': labels,
      'plates': plates,
      'fastTrackCallbackRate1': fastTrackCallbackRate1,
      'fastTrackCallbackRate2': fastTrackCallbackRate2,
      'minTrackCallbackRate': minTrackCallbackRate,
      'maxTrackCallbackRate': maxTrackCallbackRate,
      'company_name_zh': companyNameZh,
      'company_name_en': companyNameEn,
      'company_name': companyName,
    };
  }

  static MSXFuturesSymbolModel decode(Object result) {
    result as List<Object?>;
    return MSXFuturesSymbolModel(
      id: result[0] as int,
      baseCoin: result[1] as String,
      baseCoinDisplayPrecision: result[2] as int,
      baseCoinPrecision: result[3] as int,
      contractSize: result[4] as double,
      contractType: result[5] as String,
      depthPrecisionMerge: result[6] as int,
      initLeverage: result[7] as int,
      labels: (result[8] as List<Object?>).cast<String>(),
      liquidationFee: result[9] as String,
      makerFee: result[10] as double,
      maxEntrusts: result[11] as int,
      maxOpenOrders: result[12] as int,
      minNotional: result[13] as double,
      minPrice: result[14] as double,
      maxPrice: result[15] as double,
      minQty: result[16] as double,
      multiplierDown: result[17] as double,
      multiplierUp: result[18] as double,
      onboardDate: result[19] as int,
      maxNotional: result[20] as double,
      pricePrecision: result[21] as int,
      quantityPrecision: result[22] as int,
      quoteCoin: result[23] as String,
      quoteCoinDisplayPrecision: result[24] as int,
      quoteCoinPrecision: result[25] as int,
      state: result[26] as int,
      supportEntrustType: result[27] as String,
      supportOrderType: result[28] as String,
      supportTimeInForce: result[29] as String,
      symbol: result[30] as String,
      takerFee: result[31] as double,
      tradeSwitch: result[32] as bool,
      underlyingType: result[33] as String,
      marketTakeBound: result[34] as double,
      initPositionType: result[35] as String,
      supportPositionType: result[36] as String,
      isDisplay: result[37] as bool,
      enDesc: result[38] as String,
      cnDesc: result[39] as String,
      cnName: result[40] as String,
      enName: result[41] as String,
      minStepPrice: result[42] as double,
      deliveryDate: result[43] as int,
      pair: result[44] as String,
      plates: (result[45] as List<Object?>).cast<int>(),
      fastTrackCallbackRate1: result[46] as String,
      fastTrackCallbackRate2: result[47] as String,
      minTrackCallbackRate: result[48] as String,
      maxTrackCallbackRate: result[49] as String,
      spotCoin: result[50] as String,
      basicMaintMarginRate: result[51] as double,
      basicStartMarginRate: result[52] as double,
      contractSizeString: result[53] as String,
      productType: result[54] as String,
      maxQty: result[55] as double,
      openSwitch: result[56] as bool,
      symbolGroupId: result[57] as int,
      latestPriceDeviation: result[58] as double,
      isCollection: result[59] as bool,
      isOpenApi: result[60] as bool,
    );
  }
}
