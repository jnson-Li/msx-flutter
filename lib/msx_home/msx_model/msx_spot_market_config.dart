import 'package:dartx/dartx.dart';

import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';

/// 交易对状态
enum MSXSpotMarketState {
  /// 上线的
  online('ONLINE'),

  /// 下线的
  offline('OFFLINE'),

  /// 退市
  delisted('DELISTED');

  final String value;

  const MSXSpotMarketState(this.value);

  static MSXSpotMarketState? fromString(dynamic value) =>
      MSXSpotMarketState.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 订单类型
enum MSXSpotMarketOrderType {
  /// 限价单
  limit('LIMIT'),

  /// 市价单
  market('MARKET');

  final String value;

  const MSXSpotMarketOrderType(this.value);

  static MSXSpotMarketOrderType? fromStrng(dynamic value) =>
      MSXSpotMarketOrderType.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 有效方式
enum MSXSpotMarketTimeInForce {
  /// 成交为止,一直有效
  gtc('GTC'),

  /// 无法立即成交(吃单)的部分就撤销
  ioc('IOC'),

  /// 无法全部立即成交就撤销
  fok('FOK'),

  /// 无法成为挂单方就撤销
  gtx('GTX');

  final String value;

  const MSXSpotMarketTimeInForce(this.value);

  static MSXSpotMarketTimeInForce? fromStrng(dynamic value) =>
      MSXSpotMarketTimeInForce.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 展示级别
enum MSXSpotMarketDisplayLevel {
  /// 完全展示
  full('FULL'),

  /// 搜索展示
  search('SEARCH'),

  /// 直达展示
  direct('DIRECT'),

  /// 不展示
  none('NONE');

  final String value;

  const MSXSpotMarketDisplayLevel(this.value);

  static MSXSpotMarketDisplayLevel? fromStrng(dynamic value) =>
      MSXSpotMarketDisplayLevel.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 股票类型， us:美股, hk:港股
enum MSXStockMarketType {
  /// 美股
  us('US'),

  /// 港股
  hk('HK');

  final String value;

  const MSXStockMarketType(this.value);

  static MSXStockMarketType? fromStrng(dynamic value) =>
      MSXStockMarketType.values
          .firstOrNullWhere((element) => element.value == value);
}

class MSXSpotMarketConfigVersion {
  /// 现货市场配置
  List<MSXSpotMarketConfig>? symbols;

  /// 版本
  String? version;

  /// 时间
  int? time;

  MSXSpotMarketConfigVersion({this.symbols, this.version, this.time});

  MSXSpotMarketConfigVersion.fromJson(Map<String, dynamic> json) {
    final ss = json['symbols'];
    if (ss is List) {
      symbols = ss.map((e) => MSXSpotMarketConfig.fromJson(e)).toList();
    }
    version = json['version'];
    time = json['time'];
  }

  Map<String, dynamic> toJson() {
    return {
      'symbols': symbols?.map((e) => e.toJson()).toList(),
      'version': version,
      'time': time,
    };
  }
}

class MSXSpotMarketConfig {
  int? id;

  /// 交易对
  String? symbol;

  /// 交易对状态[ONLINE=上线的;OFFLINE=下线的,DELISTED=退市]
  MSXSpotMarketState? state;

  /// 状态时间
  int? stateTime;

  /// 启用交易
  bool? tradingEnabled;
  bool? openapiEnabled;

  /// 下一个状态时间
  int? nextStateTime;

  /// 下一个状态
  MSXSpotMarketState? nextState;

  /// 深度合并精度
  int? depthMergePrecision;

  /// 标的资产（卖方币）
  String? baseCurrency;

  /// 标的资产精度
  int? baseCurrencyPrecision;

  /// 标的币id
  int? baseCurrencyId;

  /// 报价资产（买方币）
  String? quoteCurrency;

  /// 报价资产精度
  int? quoteCurrencyPrecision;

  /// 报价币id
  int? quoteCurrencyId;

  /// 交易价格精度
  int? pricePrecision;

  /// 交易数量精度
  int? quantityPrecision;

  /// 订单类型[LIMIT=限价单;MARKET=市价单]
  List<MSXSpotMarketOrderType>? orderTypes;

  /// 有效方式[GTC=成交为止,一直有效; IOC=无法立即成交(吃单)的部分就撤销; FOK=无法全部立即成交就撤销; GTX=无法成为挂单方就撤销]
  List<MSXSpotMarketTimeInForce>? timeInForces;

  /// 展示权重，越大越靠前
  int? displayWeight;

  /// 展示级别,[FULL=完全展示,SEARCH=搜索展示,DIRECT=直达展示,NONE=不展示]
  MSXSpotMarketDisplayLevel? displayLevel;

  /// 所属板块
  List<int>? plates;

  /// 过滤器
  List<MSXFilter>? filters;

  String? type;

  String? displayName;

  /// RWA 公司中文名。行情副标题在中文、繁体下使用。
  String? companyNameZh;

  /// RWA 公司英文名。行情副标题在其他语言下使用。
  String? companyNameEn;

  /// RWA 公司全称 `company_name`。抽屉搜索匹配，不用于副标题。
  String? companyName;

  /// RWA 当前语言公司名 `lang_company_name`。抽屉搜索匹配，不用于副标题。
  String? langCompanyName;

  String? get displayNameFirst {
    final name = displayName?.split('/').first;
    return name;
  }

  ///市场  US HK
  String? market;

  /// 股票类型，港股，美股
  MSXStockMarketType? get stockMarketType {
    return MSXStockMarketType.fromStrng(market);
  }

  /// 是否配置Listing
  int? isListing;

  /// 订单是否可取消
  int? listingAllowCancel;

  /// listing开始时间
  int? listingStartTime;

  /// listing结束时间
  int? listingEndTime;

  /// 是否是集合竞价
  bool get isCallAuction {
    return isListing == 1;
  }

  /// 订单是否可取消
  bool get isListingAllowCancel {
    return listingAllowCancel == 1;
  }

  MSXSpotMarketConfig(
      {this.id,
      this.symbol,
      this.state,
      this.stateTime,
      this.tradingEnabled,
      this.openapiEnabled,
      this.nextStateTime,
      this.nextState,
      this.depthMergePrecision,
      this.baseCurrency,
      this.baseCurrencyPrecision,
      this.baseCurrencyId,
      this.quoteCurrency,
      this.quoteCurrencyPrecision,
      this.quoteCurrencyId,
      this.pricePrecision,
      this.quantityPrecision,
      this.orderTypes,
      this.timeInForces,
      this.displayWeight,
      this.displayLevel,
      this.plates,
      this.filters,
      this.type,
      this.market,
      this.displayName,
      this.isListing,
      this.listingAllowCancel,
      this.listingStartTime,
      this.listingEndTime});

  // Map<String,dynamic> toJson(){
  //   return {
  //     'id':id,
  //     'symbol':symbol,
  //     'state':state?.value,
  //     'stateTime':stateTime,
  //     'tradingEnabled':tradingEnabled,
  //     'openapiEnabled':openapiEnabled,
  //     'nextStateTime':nextStateTime,
  //     'nextState':nextState?.value,
  //     'depthMergePrecision':depthMergePrecision,
  //     'baseCurrency':baseCurrency,
  //     'baseCurrencyPrecision':baseCurrencyPrecision,
  //     'baseCurrencyId':baseCurrencyId,
  //     'quoteCurrency':quoteCurrency,
  //     'quoteCurrencyPrecision':quoteCurrencyPrecision,
  //     'quoteCurrencyId':quoteCurrencyId,
  //     'pricePrecision':pricePrecision,
  //     'quantityPrecision':quantityPrecision,
  //   };
  // }

  MSXSpotMarketConfig.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    symbol = json['symbol'];
    state = MSXSpotMarketState.fromString(json['state']);
    stateTime = json['stateTime'];
    tradingEnabled = json['tradingEnabled'];
    openapiEnabled = json['openapiEnabled'];
    nextStateTime = json['nextStateTime'];
    nextState = MSXSpotMarketState.fromString(json['nextState']);
    depthMergePrecision = json['depthMergePrecision'];
    baseCurrency = json['baseCurrency'];
    baseCurrencyPrecision = json['baseCurrencyPrecision'];
    baseCurrencyId = json['baseCurrencyId'];
    quoteCurrency = json['quoteCurrency'];
    quoteCurrencyPrecision = json['quoteCurrencyPrecision'];
    quoteCurrencyId = json['quoteCurrencyId'];
    pricePrecision = json['pricePrecision'];
    quantityPrecision = json['quantityPrecision'];
    market = json['market'];
    final ods = json['orderTypes'];
    if (ods is List) {
      orderTypes = ods
          .mapNotNull((element) => MSXSpotMarketOrderType.fromStrng(element))
          .toList();
    }
    final tifs = json['timeInForces'];
    if (tifs is List) {
      timeInForces = tifs
          .mapNotNull((element) => MSXSpotMarketTimeInForce.fromStrng(element))
          .toList();
    }
    displayWeight = json['displayWeight'];
    displayLevel = MSXSpotMarketDisplayLevel.fromStrng(json['displayLevel']);
    final plateList = json['plates'];
    if (plateList is List) {
      plates = plateList.mapNotNull((element) => element as int).toList();
    }
    final jsonFilters = json['filters'];
    if (jsonFilters is List && jsonFilters.isNotEmpty) {
      List<dynamic> jsonList = json['filters'];
      filters = jsonList.map((json) => MSXFilter.fromJson(json)).toList();
    }
    type = json['type'];
    displayName = json['displayName'];
    final companyNames = MSXRwaCompanyNames.fromSymbolJson(json);
    companyNameZh = companyNames.zh;
    companyNameEn = companyNames.en;
    companyName = companyNames.name;
    langCompanyName = companyNames.langName;
    isListing = json['isListing'];
    listingAllowCancel = json['listingAllowCancel'];
    listingStartTime = json['listingStartTime'];
    listingEndTime = json['listingEndTime'];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'symbol': symbol,
      'state': state?.value,
      'stateTime': stateTime,
      'tradingEnabled': tradingEnabled,
      'openapiEnabled': openapiEnabled,
      'nextStateTime': nextStateTime,
      'nextState': nextState?.value,
      'depthMergePrecision': depthMergePrecision,
      'baseCurrency': baseCurrency,
      'baseCurrencyPrecision': baseCurrencyPrecision,
      'baseCurrencyId': baseCurrencyId,
      'quoteCurrency': quoteCurrency,
      'quoteCurrencyPrecision': quoteCurrencyPrecision,
      'quoteCurrencyId': quoteCurrencyId,
      'pricePrecision': pricePrecision,
      'quantityPrecision': quantityPrecision,
      'orderTypes': orderTypes?.map((e) => e.value).toList(),
      'timeInForces': timeInForces?.map((e) => e.value).toList(),
      'displayWeight': displayWeight,
      'displayLevel': displayLevel?.value,
      'plates': plates,
      'filters': filters?.map((e) => e.toJson()).toList(),
      'type': type,
      'market': market,
      'displayName': displayName,
      'company_name_zh': companyNameZh,
      'company_name_en': companyNameEn,
      'company_name': companyName,
      'lang_company_name': langCompanyName,
    };
  }
}

class MSXFilter {
  String? filter;
  String? min;
  String? tickSize;

  MSXFilter({this.filter, this.min, this.tickSize});

  MSXFilter.fromJson(Map<String, dynamic> json) {
    filter = json['filter'];
    min = json['min'];
    tickSize = json['tickSize'];
  }

  Map<String, dynamic> toJson() {
    return {
      'filter': filter,
      'min': min,
      'tickSize': tickSize,
    };
  }
}

/// 从数量步进推算可输入的小数位数。quantityPrecision 为 0 时作为兜底。
int msxDecimalDigitsFromTickSize(num? tickSize) {
  if (tickSize == null || tickSize <= 0) {
    return 0;
  }
  var text = tickSize.toString().toLowerCase();
  if (text.contains('e')) {
    final parts = text.split('e');
    final exponent = int.tryParse(parts[1]) ?? 0;
    if (exponent < 0) {
      return _fractionLength(parts[0]) - exponent;
    }
    return _fractionLength(parts[0]);
  }
  return _fractionLength(text);
}

int _fractionLength(String text) {
  final dot = text.indexOf('.');
  if (dot < 0) {
    return 0;
  }
  return text.substring(dot + 1).replaceFirst(RegExp(r'0+$'), '').length;
}

extension MSXSpotMarketConfigExc on MSXSpotMarketConfig {
  /// 成交额小数位：交易价格精度 + 交易数量精度。
  /// 只缺一边时缺的那边按 0 计入；两边都未下发时用 [fallback]，避免把输入收成整数。
  int turnoverDecimalDigits({int fallback = 16}) {
    final price = pricePrecision;
    final quantity = quantityPrecision;
    if (price == null && quantity == null) {
      return fallback;
    }
    return (price ?? 0) + (quantity ?? 0);
  }

  /// 限价/数量输入框使用的小数位。
  /// quantityPrecision 为 null 或 0 时常表示未配置，不能按“只允许整数”限制输入。
  int quantityInputDecimalDigits({double? tickerSize, int fallback = 16}) {
    final configured = quantityPrecision;
    if (configured != null && configured > 0) {
      return configured;
    }
    final tickDigits = msxDecimalDigitsFromTickSize(tickerSize);
    if (tickDigits > 0) {
      return tickDigits;
    }
    final base = baseCurrencyPrecision;
    if (base != null && base > 0) {
      return base;
    }
    return fallback;
  }

  /// 是否展示 (只要类型不是none和DIRECT，就ok)
  bool isDisplay() {
    return displayLevel != MSXSpotMarketDisplayLevel.none &&
        displayLevel != MSXSpotMarketDisplayLevel.direct;
  }

  /// 是否展示 (只要类型不是none和DIRECT，就ok)
  bool isFullDisplay() {
    return displayLevel == MSXSpotMarketDisplayLevel.full;
  }

  /// symbol是否退市
  bool isDelisted() {
    return state == MSXSpotMarketState.delisted;
  }
}

class MSXLeverMarketConfig {
  int? symbolId;
  String? symbol;
  int? buyCurrencyId;
  String? buyCurrency;
  int? sellCurrencyId;
  String? sellCurrency;
  String? maxLoanAmountBuy;
  String? maxLoanAmountSell;
  int? maxLeverage;
  String? dailyInterestRate;
  String? liquidationRate;
  String? tipsRate;

  MSXLeverMarketConfig(
      {this.symbolId,
      this.symbol,
      this.buyCurrencyId,
      this.buyCurrency,
      this.sellCurrencyId,
      this.sellCurrency,
      this.maxLoanAmountBuy,
      this.maxLoanAmountSell,
      this.maxLeverage,
      this.dailyInterestRate,
      this.liquidationRate,
      this.tipsRate});

  MSXLeverMarketConfig.fromJson(Map<String, dynamic> json) {
    symbolId = json['symbolId'];
    symbol = json['symbol'];
    buyCurrencyId = json['buyCurrencyId'];
    buyCurrency = json['buyCurrency'];
    sellCurrencyId = json['sellCurrencyId'];
    sellCurrency = json['sellCurrency'];
    maxLoanAmountBuy = json['maxLoanAmountBuy'];
    maxLoanAmountSell = json['maxLoanAmountSell'];
    maxLeverage = json['maxLeverage'];
    dailyInterestRate = json['dailyInterestRate'];
    liquidationRate = json['liquidationRate'];
    tipsRate = json['tipsRate'];
  }
}

/// ETF市场配置
class MSXETFMarketConfig {
  /// 现货市场名称
  String? symbol;

  /// 现货市场ID
  int? symbolId;

  /// 跟踪标的名称
  String? baseCurrency;

  /// 最大杠杆倍数
  int? maxLeverage;

  /// 初始的净值
  String? initialNetWorth;

  /// 最新的净值
  String? latestNetWorth;

  /// 管率费率
  String? managementRate;

  /// 描述
  String? instruction;

  /// LONG 看多 SHORT 看空
  MSXLongShortDirection? direction;

  MSXETFMarketConfig({
    this.symbol,
    this.symbolId,
    this.baseCurrency,
    this.maxLeverage,
    this.initialNetWorth,
    this.latestNetWorth,
    this.managementRate,
    this.instruction,
    this.direction,
  });

  MSXETFMarketConfig.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    symbolId = json['symbolId'];
    baseCurrency = json['baseCurrency'];
    maxLeverage = json['maxLeverage'];
    initialNetWorth = json['initialNetWorth'];
    latestNetWorth = json['latestNetWorth'];
    managementRate = json['managementRate'];
    instruction = json['instruction'];
    direction = MSXLongShortDirection.fromSting(json['direction']);
  }

  MSXETFMarketConfig copyWith({
    String? symbol,
    int? symbolId,
    String? baseCurrency,
    int? maxLeverage,
    String? initialNetWorth,
    String? latestNetWorth,
    String? managementRate,
    String? instruction,
    MSXLongShortDirection? direction,
  }) {
    return MSXETFMarketConfig(
      symbol: symbol ?? this.symbol,
      symbolId: symbolId ?? this.symbolId,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      maxLeverage: maxLeverage ?? this.maxLeverage,
      initialNetWorth: initialNetWorth ?? this.initialNetWorth,
      latestNetWorth: latestNetWorth ?? this.latestNetWorth,
      managementRate: managementRate ?? this.managementRate,
      instruction: instruction ?? this.instruction,
      direction: direction ?? this.direction,
    );
  }
}
