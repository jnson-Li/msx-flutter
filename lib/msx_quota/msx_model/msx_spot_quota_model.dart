class MSXSpotQuotaListModel {
  MSXSpotQuotaListModel({
    this.symbol,
    this.quoteCurrency,
    this.baseCurrency,
    this.close,
    this.closeIntentString,
    this.ratio,
    this.convert,
    this.cr,
    this.vol,
    this.realClose,
    this.realCr,
    this.weight,
    this.isOnLine,
    this.isOptional,
    this.state,
    this.displayLevel,
    this.type,
    this.baseCurrencyDisplayName,
    this.quoteCurrencyDisplayName,
    this.nextState,
    this.stateTime,
    this.nextStateTime,
    this.logo,
    this.pricePrecision,
    this.isListing,
    this.listingStartTime,
    this.listingEndTime,
    this.companyNameZh,
    this.companyNameEn,
  });

  ///报价币种
  String? quoteCurrency;

  ///市场名
  String? symbol;

  ///标的币种
  String? baseCurrency;

  ///最新价
  String? close;

  ///价格精度
  int? pricePrecision;

  ///杠杆倍数
  String? ratio;

  ///最新价缩进格式
  String? closeIntentString;

  ///没有格式化的最新价
  String? realClose;

  ///成交额
  String? vol;

  ///折合价
  String? convert;

  ///没有处理过的涨跌幅
  String? realCr;

  ///涨跌幅
  String? cr;

  ///权重，用于后面点击默认排序
  int? weight;

  ///是否是上线状态
  bool? isOnLine;

  String? state;
  String? displayLevel;

  ///是否在收藏列表中
  bool? isOptional;

  String? type;

  String? baseCurrencyDisplayName;
  String? quoteCurrencyDisplayName;

  int? stateTime;
  String? nextState;
  int? nextStateTime;

  String? logo;

  /// 是否配置Listing
  bool? isListing;

  /// listing开始时间
  int? listingStartTime;

  /// listing结束时间
  int? listingEndTime;

  /// RWA 公司中文名。中文、繁体行情副标题使用。
  String? companyNameZh;

  /// RWA 公司英文名。其他语言行情副标题使用。
  String? companyNameEn;
}

class MSXTickerConvert {
  ///涨跌幅
  String? cr;

  String? vol;

  String? symbol;
  String? price;
  String? convert;

  MSXTickerConvert({this.convert, this.symbol, this.price, this.cr, this.vol});
}

class MSXPlatesModel {
  String? plate;
  String? id;

  MSXPlatesModel({this.plate, this.id});

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['plate'] = plate;
    data['id'] = id;
    return data;
  }

  MSXPlatesModel.fromJson(Map<String, dynamic> json) {
    plate = json['plate'];
    id = json['id'];
  }
}

class MSXOpenPriceBean {
  String? symbol;
  int? symbolId;
  String? price;

  MSXOpenPriceBean.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    symbolId = json['symbolId'];
    price = json['openToday'];
  }
}
