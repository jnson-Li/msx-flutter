import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_display.dart';

/// 三个列表共用的分页查询。status=0 按文档示例表示全部。
class MSXPreIpoQuery {
  static const status = 0;
  static const pageSize = 10;

  static Map<String, dynamic> parameters({int pageIndex = 1}) {
    return {
      'status': status,
      'pageIndex': pageIndex,
      'pageSize': pageSize,
    };
  }
}

/// 我的资产分页。解析失败为 null，空 list 是成功的空持仓。
class MSXPreIpoAssetPage {
  const MSXPreIpoAssetPage(this.items, {this.count = 0});

  final List<MSXPreIpoHolding> items;
  final int count;

  static MSXPreIpoAssetPage? tryParse(dynamic data) {
    final list = _readList(data);
    if (list == null) {
      return null;
    }
    final items = <MSXPreIpoHolding>[];
    for (final raw in list) {
      final item = _holding(raw);
      if (item == null) {
        return null;
      }
      items.add(item);
    }
    return MSXPreIpoAssetPage(items, count: _count(data));
  }
}

/// 认购订单分页。未中签金额由认购金额减确认份额。
class MSXPreIpoSubscriptionPage {
  const MSXPreIpoSubscriptionPage(this.items, {this.count = 0});

  final List<MSXPreIpoSubscribeOrder> items;
  final int count;

  static MSXPreIpoSubscriptionPage? tryParse(dynamic data) {
    final list = _readList(data);
    if (list == null) {
      return null;
    }
    final items = <MSXPreIpoSubscribeOrder>[];
    for (final raw in list) {
      final item = _subscription(raw);
      if (item == null) {
        return null;
      }
      items.add(item);
    }
    return MSXPreIpoSubscriptionPage(items, count: _count(data));
  }
}

/// 赎回订单分页。页面不展示实际到账。
class MSXPreIpoRedemptionPage {
  const MSXPreIpoRedemptionPage(this.items, {this.count = 0});

  final List<MSXPreIpoRedeemOrder> items;
  final int count;

  static MSXPreIpoRedemptionPage? tryParse(dynamic data) {
    final list = _readList(data);
    if (list == null) {
      return null;
    }
    final items = <MSXPreIpoRedeemOrder>[];
    for (final raw in list) {
      final item = _redemption(raw);
      if (item == null) {
        return null;
      }
      items.add(item);
    }
    return MSXPreIpoRedemptionPage(items, count: _count(data));
  }
}

/// 当前用户全部剩余持仓估值。解析失败为 null，页面显示 --，不用 0 或持仓列表加总代替。
class MSXPreIpoValuation {
  const MSXPreIpoValuation({
    required this.totalValuation,
    required this.totalUsdtAmount,
    required this.totalBtcAmount,
    required this.unpricedAssetCount,
  });

  /// 估值合计，币种由 currency 固定为 USDT。
  final String totalValuation;

  /// 头部 USDT 计价金额。和 totalValuation 分开保存，展示以这个字段为准。
  final String totalUsdtAmount;

  /// 头部 BTC 计价金额。由接口给出，不再用本地行情折算。
  final String totalBtcAmount;

  /// 无估值记录或最新估值价为 0 的剩余持仓条数。
  final int unpricedAssetCount;

  /// 只接受 USDT。任一金额缺失、非法，或缺价条数为负，都整次失败。
  static MSXPreIpoValuation? tryParse(dynamic data) {
    final json = _map(data);
    if (json == null) {
      return null;
    }
    final currency = json['currency']?.toString().trim().toUpperCase() ?? '';
    if (currency != 'USDT') {
      return null;
    }
    final totalValuation = _decimal(json['totalValuation']);
    final totalUsdtAmount = _decimal(json['totalUsdtAmount']);
    final totalBtcAmount = _decimal(json['totalBtcAmount']);
    final unpricedAssetCount = _nonNegativeInt(json['unpricedAssetCount']);
    if (totalValuation == null ||
        totalUsdtAmount == null ||
        totalBtcAmount == null ||
        unpricedAssetCount == null) {
      return null;
    }
    return MSXPreIpoValuation(
      totalValuation: totalValuation,
      totalUsdtAmount: totalUsdtAmount,
      totalBtcAmount: totalBtcAmount,
      unpricedAssetCount: unpricedAssetCount,
    );
  }
}

/// 缺价条数只接受非负整数。小数和负数让整次估值失败。
int? _nonNegativeInt(Object? value) {
  final parsed = value is int ? value : int.tryParse(value?.toString() ?? '');
  if (parsed == null || parsed < 0) {
    return null;
  }
  return parsed;
}

int _count(dynamic data) {
  if (data is! Map) {
    return 0;
  }
  final value = data['count'];
  if (value is int) {
    return value;
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

List<dynamic>? _readList(dynamic data) {
  if (data is! Map) {
    return null;
  }
  final list = data['list'];
  if (list is! List) {
    return null;
  }
  return list;
}

Map<String, dynamic>? _map(dynamic raw) {
  if (raw is! Map) {
    return null;
  }
  return Map<String, dynamic>.from(raw);
}

/// 金额必须是十进制字符串或数字。缺字段和非法值都让整页失败，不用 0 代替。
String? _decimal(Object? value) {
  if (value == null) {
    return null;
  }
  final text = value.toString().trim();
  if (Decimal.tryParse(text) == null) {
    return null;
  }
  return text;
}

String _text(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? MSXPreIpoDisplay.headerAmount : text;
}

/// 只接受 13 位毫秒。0 和秒级时间戳显示 --。
/// 申购和赎回都固定为 `yyyy/MM/dd HH:mm:ss`，不跟着系统地区变化。
String _time(Object? value) {
  final millis = value is int ? value : int.tryParse(value?.toString() ?? '');
  if (millis == null || '$millis'.length != 13) {
    return MSXPreIpoDisplay.headerAmount;
  }
  return DateFormat('yyyy/MM/dd HH:mm:ss')
      .format(DateTime.fromMillisecondsSinceEpoch(millis));
}

MSXPreIpoHolding? _holding(dynamic raw) {
  final json = _map(raw);
  if (json == null) {
    return null;
  }
  final latestPrice = _decimal(json['nowPrice']);
  final quantity = _decimal(json['buyVolTotal']);
  final valuation = _decimal(json['nowValuation']);
  final floatingPnl = _decimal(json['pnl']);
  final balance = _decimal(json['buyAmtTotal']);
  final costPrice = _decimal(json['price']);
  if (latestPrice == null ||
      quantity == null ||
      valuation == null ||
      floatingPnl == null ||
      balance == null ||
      costPrice == null) {
    return null;
  }
  final symbol = json['symbol']?.toString().trim() ?? '';
  final name = json['name']?.toString().trim() ?? '';
  final rate = json['pnlRate']?.toString().trim() ?? '';
  return MSXPreIpoHolding(
    symbol: symbol.isNotEmpty ? symbol : name,
    status: MSXPreIpoDisplay.assetStatus(json['status']),
    latestPrice: latestPrice,
    quantity: quantity,
    valuation: valuation,
    floatingPnl: floatingPnl,
    floatingPnlRate: rate.isEmpty ? MSXPreIpoDisplay.headerAmount : rate,
    balance: balance,
    costPrice: costPrice,
    iconUrl: MSXPreIpoDisplay.iconUrl(logo: json['icon'], icons: json['icons']),
  );
}

MSXPreIpoSubscribeOrder? _subscription(dynamic raw) {
  final json = _map(raw);
  if (json == null) {
    return null;
  }
  final amount = _decimal(json['amount']);
  final price = _decimal(json['price']);
  final confirmedShares = _decimal(json['ballot_vol']);
  if (amount == null || price == null || confirmedShares == null) {
    return null;
  }
  return MSXPreIpoSubscribeOrder(
    symbol: _text(json['name']),
    amount: amount,
    price: price,
    confirmedShares: confirmedShares,
    unallocatedAmount:
        MSXPreIpoDisplay.unallocatedAmount(amount, confirmedShares),
    orderId: _text(json['orderNo']),
    time: _time(json['ctime']),
    iconUrl: MSXPreIpoDisplay.iconUrl(logo: json['logo'], icons: json['icons']),
  );
}

MSXPreIpoRedeemOrder? _redemption(dynamic raw) {
  final json = _map(raw);
  if (json == null) {
    return null;
  }
  final amount = _decimal(json['amount']);
  final price = _decimal(json['price']);
  final fee = _decimal(json['relatedFees']);
  if (amount == null || price == null || fee == null) {
    return null;
  }
  return MSXPreIpoRedeemOrder(
    symbol: _text(json['name']),
    amount: amount,
    price: price,
    fee: fee,
    orderId: _text(json['orderNo']),
    time: _time(json['redemptionTime']),
    iconUrl: MSXPreIpoDisplay.iconUrl(logo: json['logo'], icons: json['icons']),
  );
}
