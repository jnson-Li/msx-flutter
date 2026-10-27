import 'package:msx/msx_futures/msx_models/msx_futures_contract_type.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
class MSXFuturesQuotaListBean {
  MSXFuturesQuotaListBean({this.symbol,
    this.quoteCurrency,
    this.baseCurrency,
    this.close,
    this.convert,
    this.cr,
    this.vol,
    this.realClose,
    this.realCr,
    this.isOptional,
    this.isDisplay,
    this.cnName,
    this.enName,
    this.contractType,
    this.pair,
    this.index,
    this.plates,
    this.isUcontract,
    this.logo,
    this.onboardDate,
    this.pricePrecision,
    required this.deliveryDate,
    required this.labels,
    this.companyNameZh,
    this.companyNameEn,
    this.companyName,
  });

  ///市场名
  String? symbol;

  ///报价币种
  String? quoteCurrency;

  ///标的币种
  String? baseCurrency;

  /// RWA 公司中文名。中文、繁体行情副标题使用。
  String? companyNameZh;

  /// RWA 公司英文名。其他语言行情副标题使用。
  String? companyNameEn;

  /// RWA 公司全称 `company_name`。抽屉搜索匹配，不用于副标题。
  String? companyName;

  ///最新价
  String? close;

  int? pricePrecision;

  ///没有格式化的最新价
  String? realClose;

  ///成交额
  String? vol;

  ///折合价
  String? convert;

  ///涨跌幅
  String? cr;

  ///没有处理过的涨跌幅
  String? realCr;

  String? cnName;

  String? enName;

  ///是否展示
  bool? isDisplay;

  ///是否在收藏列表中
  bool? isOptional;

  String? contractType;

  List<String?>? plates;

  //交割合约主交易对
  String? pair;

  //默认的排序
  int? index;

  //是否是u本位
  bool? isUcontract;

  String? logo;

  /// 上线时间
  int? onboardDate;

  /// 预测合约的交割时间
  int deliveryDate;

  /// 是否是永续
  bool get isPerpetual => contractType == "PERPETUAL";

  /// 是否是预测
  bool get isPredict => contractType == "PREDICT";

  /// 与交易对、持仓共用类型规则，RWA 不进入行情的交割分支。
  bool get isDelivery => isFuturesDeliveryContractType(contractType);

  List<String> labels;
}

class MSXFuturesTickerModel {
  String? a; //24小时成交量
  String? close; //最新价
  String? high; //24小时最高价
  String? low; //24小时最低价
  String? o; //24小时前第一笔成交价
  String? rateChange; //24小时涨跌幅
  String? symbol; //交易对
  int? time; //时间
  String? vol; //24小时成交额

  MSXFuturesTickerModel(
      {this.a,
      this.close,
      this.high,
      this.low,
      this.o,
      this.rateChange,
      this.symbol,
      this.time,
      this.vol}) {
    /// 开盘价和涨跌幅需要根据时区改变
    o = MSXOpenPriceManager().getFutureOpenPrice(symbol ?? '', o);
    rateChange = MSXOpenPriceManager().getFuturePriceChangeOrigin(symbol ?? '', close, rateChange);
  }

  MSXFuturesTickerModel.fromJson(Map<String, dynamic> json) {
    a = json['a'];
    close = json['c'];
    high = json['h'];
    low = json['l'];
    symbol = json['s'];
    time = json['t'];
    vol = json['v'];

    /// 开盘价和涨跌幅需要根据时区改变
    o = MSXOpenPriceManager().getFutureOpenPrice(symbol ?? '', json['o']);
    rateChange = MSXOpenPriceManager().getFuturePriceChangeOrigin(symbol ?? '', close, json['r']);
  }
}

class MSXOptionalFuturesSymbol {
  String? symbol;
  String? contractType;

  String? cnName;
  String? enName;
  MSXOptionalFuturesSymbol({this.symbol, this.contractType,this.cnName,this.enName});

  Map<String, String?> toJson() {
    return {
      'symbol': symbol,
      'contractType': contractType,
      'cnName': cnName,
      'enName': enName,
    };
  }
}
