import 'package:msx/msx_futures/msx_enums.dart';

class MSXHomeListWidgetModel {
  /// 市场
  String? symbol;

  /// 币种图标
  String? logo;

  /// 卖方币
  String? baseCurrency;

  /// 买方币
  String? quoteCurrency;

  /// 价格
  String? price;

  /// 涨跌幅
  String? rate;

  /// 24 小时成交额，对应 ticker.volume
  String? volume;

  /// 杠杆倍数
  int? leverage;

  /// 上线日期
  int? openDate;

  /// 是否即将上线
  bool? isUpcoming;

  /// 即将上线时间
  int? upcomingDate;

  /// 是否集合竞价
  bool? isListing;

  /// 集合竞价开始时间
  int? listingStartTime;

  /// 集合竞价结束时间
  int? listingEndTime;

  /// etf 倍数
  int? etfLeverage;

  /// 价格精度
  int? pricePrecision;

  /// LONG 看多 SHORT 看空
  MSXLongShortDirection? etfDirection;

  /// 标的展示名。RWA 币种不在币币配置里时用它，币币榜单留空并回退币种配置。
  String? baseDisplayName;

  /// 计价币展示名。
  String? quoteDisplayName;

  MSXHomeListWidgetModel({
    this.symbol,
    this.logo,
    this.baseCurrency,
    this.quoteCurrency,
    this.price,
    this.rate,
    this.volume,
    this.leverage,
    this.openDate,
    this.isUpcoming,
    this.upcomingDate,
    this.isListing,
    this.listingStartTime,
    this.listingEndTime,
    this.etfLeverage,
    this.etfDirection,
    this.pricePrecision,
    this.baseDisplayName,
    this.quoteDisplayName,
  });
}
