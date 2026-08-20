import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_json_extension.dart';

/// 24h统计
class MSXStocksTicker24h {
  /// 交易对
  String? symbol;

  /// 价格变动
  // String? changeValue;

  /// 价格变动百分比
  String? changeRate;

  /// 最早一笔
  String? open;

  /// 最低
  String? low;

  /// 最高
  String? high;

  /// 最新价
  String? close;

  ///昨日收盘价
  String? lastClose;

  /// 成交量
  String? quantity;

  /// 成交额
  String? volume;

  MSXStocksTicker24h(
      {this.symbol,
      this.changeRate,
      this.open,
      this.low,
      this.high,
      this.close,
      this.lastClose,
      this.quantity,
      this.volume});

  MSXStocksTicker24h.fromJson(Map<String, dynamic> json) {
    symbol = json['s'];
    low = json['l'];
    high = json['h'];
    close = json['lp'];
    lastClose = json['pc'];
    quantity = json['q'];
    volume = json['v'];
    open = json['o'];
    changeRate = json['cr'];
  }
}

/// 数据库的表字段
String kPlateConfigId = "id";
String kPlateConfigPlate = "plate";
String kPlateConfigTableName = "MCMPlateConfig";

class MSXPlateConfig {
  /// ID
  String? id;

  /// 板块
  String? plate;

  // /// 板块标识，用于判断当前一级板块是否为NewListing
  // /// 如果为NewListing则取按照时间倒序，显示近30天的新交易对
  // String plateCode;
  //
  // /// 二级板块
  // List<MSXPlateConfig> subPlates;

  MSXPlateConfig({this.id, this.plate});

  MSXPlateConfig.fromJson(Map<String, dynamic> json) {
    id = (json['id'] is int) ? json['id'].toString() : json['id'];
    plate = json['plate'];
  }

  MSXPlateConfig.fromMap(Map<String, String> json) {
    id = (json['id'] is int) ? json['id'].toString() : json['id'];
    plate = json['plate'];
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'plate': plate,
    };
  }
}

class MSXStockStateModel {
  String? market;
  String? symbol;
  int? lotSize;

  //STOPPED(1, "停牌"),
  // DELISTED(5, "退市"),
  // TRADING(6, "交易中"),
  // BROKEN(7, "熔断"),
  // CLOSED(8, "休市");
  int? equityStatus;
  int? securityStatus;

  /// 交易平台，下单传参用
  String? platform;

  String? tickSize;

/// 步进选择类型 '01' '04'
 String? spreadTableCode;

  MSXStockStateModel.fromJson(Map<String, dynamic> json) {
    market = json['market'];
    symbol = json['symbol'];
    lotSize = json['lotSize'];
    platform = json['platform'];
    tickSize = json['tickSize'];
    equityStatus = json['equityStatus'];
    securityStatus = json['securityStatus'];
    spreadTableCode = json['spreadTableCode'];
  }
}

class MSXStockAuthModel {
  /// 证件类型（1，身份证，2护照 3驾驶执照 4其他）
  int? cardType;
  String? cardId;
  String? realName;
  String? countryId;
  String? countryName;
  String? countryCode;

  /// 是否已认证邮箱
  bool? isAuthEmail;
  /// 是否实名认证(0为未提交，1，审核中，2审核通过，3审核不通过)
  int? advancedStatus;
  /// 实名认证失败原因
  String? advancedFailReason;
  /// 是否地址认证（0:未认证 1:审核中 2:审核通过 3:审核不通过）
  int? addressAuth;
  /// 地址认证失败原因
  String? addressFailReason;
  /// 是否已开户
  bool? isOpenAccount;

  MSXStockAuthModel.fromJson(Map<String, dynamic> json) {
    cardType = json['cardType'];
    cardId = json['cardId'];
    realName = json['realName'];
    countryId = json['countryId'];
    countryName = json['countryName'];
    advancedStatus = json['advancedStatus'];
    addressAuth = json['addressAuth'];
    isOpenAccount = json['isOpenAccount'];
    isAuthEmail = json['isAuthEmail'];
    advancedFailReason = json['advancedFailReason'];
    addressFailReason = json['addressFailReason'];
    countryCode = json['countryCode'];
  }
}

class MSXStockConvertModel {
  List<String>? currencies;
  Map<String, dynamic>? convert;
  int? maxPrecision;
  String? slippage;

  MSXStockConvertModel.fromJson(Map<dynamic, dynamic> json) {
    currencies = json.getList('currencies').map((e) => e.toString()).toList();
    convert = json['convert'];
    maxPrecision = json['maxPrecision'];
    slippage = json['slippage'];
  }
}

class MSXStockTransferLimit {
  List<String>? currencies;
  bool? whiteEnabled;
  bool? transferEnabled;
  bool? transferOutEnabled;//转出限制
  int? isWhite;
  int? maxPrecision;
  double? minAmount;

  /// 是否开启了白名单，并且非白名单用户
  bool get isNonWhiteListUsers {
    return whiteEnabled == true && isWhite == 0;
  }

  MSXStockTransferLimit.fromJson(Map<dynamic, dynamic> json) {

    currencies = json.getList('currencies').map((e) => e.toString()).toList();
    transferEnabled = json.getBool('transferEnabled');
    transferOutEnabled = json.getBool('transferOutEnabled');
    whiteEnabled = json.getBool('whiteEnabled');
    isWhite = json.getInt('isWhite');
    maxPrecision = json.getInt('maxPrecision');
    minAmount = json.getDouble('minAmount');
  }
}


class MSXStockAllProperty {

  MSXStockProperty? securitiesDownload;
  MSXStockProperty? copywritingTransfer;
  MSXStockProperty? copywritingAsset;

  MSXStockAllProperty.fromJson(Map<dynamic, dynamic> json) {

    if (json['securitiesDownload'] != null) {
      securitiesDownload = MSXStockProperty.fromJson(json['securitiesDownload']);
    }
    if (json['copywritingTransfer'] != null) {
      copywritingTransfer = MSXStockProperty.fromJson(json['copywritingTransfer']);
    }
    if (json['copywritingAsset'] != null) {
      copywritingAsset = MSXStockProperty.fromJson(json['copywritingAsset']);
    }
  }

}

class MSXStockProperty {

  String? zhCN;
  String? zhHK;
  String? en;

  MSXStockProperty.fromJson(Map<dynamic, dynamic> json) {

    zhCN = json.getString('zh-CN');
    zhHK = json.getString('zh-HK');
    en = json.getString('en');
  }
}
