import 'package:intl/intl.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';

/// RWA 现货交易对快照。行情字段来自 `/public/symbol` 的 `ext_info`，精度仍走交易对配置。
class MSXRwaSpotSymbolSnapshot {
  const MSXRwaSpotSymbolSnapshot({
    required this.config,
    this.ext,
  });

  final MSXSpotMarketConfig config;
  final MSXRwaSpotExtInfo? ext;

  /// 解析 `data` 对象。只接受请求的交易对，避免把列表里的其他币对显示到当前详情。
  static MSXRwaSpotSymbolSnapshot? parse(dynamic result, String symbol) {
    if (result is! Map) {
      return null;
    }
    final symbols = result['symbols'];
    if (symbols is! List) {
      return null;
    }
    final target = symbol.toLowerCase();
    for (final item in symbols) {
      if (item is! Map) {
        continue;
      }
      final json = Map<String, dynamic>.from(item);
      if (json['symbol']?.toString().toLowerCase() != target) {
        continue;
      }
      final extJson = json['ext_info'];
      return MSXRwaSpotSymbolSnapshot(
        config: MSXSpotMarketConfig.fromJson(json),
        ext: extJson is Map
            ? MSXRwaSpotExtInfo.fromJson(Map<String, dynamic>.from(extJson))
            : null,
      );
    }
    return null;
  }
}

/// 美股扩展快照。数值为 0 时视为供应商未给出，页面回退到 ticker 或占位符。
class MSXRwaSpotExtInfo {
  const MSXRwaSpotExtInfo({
    required this.isValid,
    this.symbol,
    this.companyName,
    this.companyNameZh,
    this.companyNameEn,
    this.introductionZh,
    this.introductionEn,
    this.listingDate,
    this.highPrice,
    this.lowPrice,
    this.openPrice,
    this.prevClosePrice,
    this.turnover,
    this.volume,
    this.turnoverRate,
    this.peTtm,
    this.peRatio,
    this.pbRatio,
    this.totalMarketVal,
    this.issuedShares,
    this.circularMarketVal,
    this.outstandingShares,
    this.highest52WeeksPrice,
    this.lowest52WeeksPrice,
    this.highestHistoryPrice,
    this.lowestHistoryPrice,
    this.bidAskRatio,
    this.volumeRatio,
    this.amplitude,
    this.avgPrice,
    this.dividendTtm,
    this.dividendRatioTtm,
    this.beta,
    this.timestamp,
  });

  final bool isValid;
  final String? symbol;
  final String? companyName;

  /// 中文、繁体详情标题使用。
  final String? companyNameZh;

  /// 其他语言详情标题使用。
  final String? companyNameEn;

  /// 中文、繁体概况简介。
  final String? introductionZh;

  /// 其他语言概况简介。
  final String? introductionEn;

  /// 上市日期。已经整理成页面展示文案。
  final String? listingDate;
  final double? highPrice;
  final double? lowPrice;
  final double? openPrice;
  final double? prevClosePrice;
  final double? turnover;
  final double? volume;
  final double? turnoverRate;
  final double? peTtm;
  final double? peRatio;
  final double? pbRatio;
  final double? totalMarketVal;
  final double? issuedShares;
  final double? circularMarketVal;
  final double? outstandingShares;
  final double? highest52WeeksPrice;
  final double? lowest52WeeksPrice;
  final double? highestHistoryPrice;
  final double? lowestHistoryPrice;
  final double? bidAskRatio;
  final double? volumeRatio;
  final double? amplitude;
  final double? avgPrice;
  final double? dividendTtm;
  final double? dividendRatioTtm;
  final double? beta;
  final int? timestamp;

  factory MSXRwaSpotExtInfo.fromJson(Map<String, dynamic> json) {
    final names = MSXRwaCompanyNames.fromSymbolJson(json);
    return MSXRwaSpotExtInfo(
      isValid: json['is_valid'] == true,
      symbol: json['symbol']?.toString(),
      companyName: json['company_name']?.toString(),
      companyNameZh: names.zh,
      companyNameEn: names.en,
      introductionZh: _copy(json['introduction_zh']),
      introductionEn: _copy(json['introduction_en']),
      listingDate: msxRwaListingDateText(json['listing_date']),
      highPrice: _number(json['high_price']),
      lowPrice: _number(json['low_price']),
      openPrice: _number(json['open_price']),
      prevClosePrice: _number(json['prev_close_price']),
      turnover: _number(json['turnover']),
      volume: _number(json['volume']),
      turnoverRate: _number(json['turnover_rate']),
      peTtm: _number(json['pe_ttm_ratio']),
      peRatio: _number(json['pe_ratio']),
      pbRatio: _number(json['pb_ratio']),
      totalMarketVal: _number(json['total_market_val']),
      issuedShares: _number(json['issued_shares']),
      circularMarketVal: _number(json['circular_market_val']),
      outstandingShares: _number(json['outstanding_shares']),
      highest52WeeksPrice: _number(json['highest52weeks_price']),
      lowest52WeeksPrice: _number(json['lowest52weeks_price']),
      highestHistoryPrice: _number(json['highest_history_price']),
      lowestHistoryPrice: _number(json['lowest_history_price']),
      bidAskRatio: _number(json['bid_ask_ratio']),
      volumeRatio: _number(json['volume_ratio']),
      amplitude: _number(json['amplitude']),
      avgPrice: _number(json['avg_price']),
      dividendTtm: _number(json['dividend_ttm']),
      dividendRatioTtm: _number(json['dividend_ratio_ttm']),
      beta: _number(json['beta']),
      timestamp: _millis(json['timestamp']),
    );
  }
}

/// 上市日期。日期字符串原样展示；秒或毫秒时间戳整理成 yyyy-MM-dd；空值不展示。
String? msxRwaListingDateText(dynamic value) {
  final raw = value?.toString().trim() ?? '';
  if (raw.isEmpty || raw == 'null') {
    return null;
  }
  if (raw.contains('-') || raw.contains('/')) {
    return raw;
  }
  final number = num.tryParse(raw);
  if (number == null) {
    return raw;
  }
  final digits = number.toInt();
  // 1973 之后的毫秒时间戳不小于 1e11，秒级时间戳落在 1e8 到 1e11 之间。
  if (digits >= 100000000000) {
    return _listingDay(digits);
  }
  if (digits >= 100000000) {
    return _listingDay(digits * 1000);
  }
  final compact = digits.toString();
  if (compact.length == 8 && digits >= 19000101 && digits <= 21001231) {
    return '${compact.substring(0, 4)}-${compact.substring(4, 6)}-${compact.substring(6, 8)}';
  }
  return raw;
}

String _listingDay(int millis) {
  return DateFormat('yyyy-MM-dd')
      .format(DateTime.fromMillisecondsSinceEpoch(millis));
}

String? _copy(dynamic value) {
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty || text == 'null') {
    return null;
  }
  return text;
}

double? _number(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '');
}

int? _millis(dynamic value) {
  if (value is num) {
    return value.toInt();
  }
  final text = value?.toString() ?? '';
  if (text.isEmpty) {
    return null;
  }
  return int.tryParse(text);
}
