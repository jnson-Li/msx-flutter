import 'package:decimal/decimal.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';

/// 持仓状态。文档以外的值显示为 --。
enum MSXPreIpoAssetStatus {
  pendingOpen,
  open,
  locked,
  redeemable,
  ended,
  unknown,
}

/// 持仓。金额是纯数字，页面再加货币符号。
class MSXPreIpoHolding {
  const MSXPreIpoHolding({
    required this.symbol,
    required this.status,
    required this.latestPrice,
    required this.quantity,
    required this.valuation,
    required this.floatingPnl,
    required this.floatingPnlRate,
    required this.balance,
    required this.costPrice,
    this.iconUrl,
  });

  final String symbol;
  final MSXPreIpoAssetStatus status;
  final String latestPrice;
  final String quantity;
  final String valuation;
  final String floatingPnl;
  final String floatingPnlRate;
  final String balance;
  final String costPrice;
  final String? iconUrl;
}

/// 申购订单。认购金额用于「隐藏 0」。iconUrl 为空时页面用 S。
class MSXPreIpoSubscribeOrder {
  const MSXPreIpoSubscribeOrder({
    required this.symbol,
    required this.amount,
    required this.price,
    required this.confirmedShares,
    required this.unallocatedAmount,
    required this.orderId,
    required this.time,
    this.iconUrl,
  });

  final String symbol;
  final String amount;
  final String price;
  final String confirmedShares;
  final String unallocatedAmount;
  final String orderId;
  final String time;
  final String? iconUrl;
}

/// 赎回订单。赎回金额用于「隐藏 0」。iconUrl 为空时页面用 S。不展示实际到账。
class MSXPreIpoRedeemOrder {
  const MSXPreIpoRedeemOrder({
    required this.symbol,
    required this.amount,
    required this.price,
    required this.fee,
    required this.orderId,
    required this.time,
    this.iconUrl,
  });

  final String symbol;
  final String amount;
  final String price;
  final String fee;
  final String orderId;
  final String time;
  final String? iconUrl;
}

/// 浮动盈亏颜色。无法解析或为 0 时用普通文字色。
enum MSXPreIpoPnlTone { positive, negative, flat }

/// 页内三个列表。和资产顶栏分开，避免再套一层 PageView。
enum MSXPreIpoListTab { holding, subscribe, redeem }

/// Pre-IPO 展示规则。列表缺字段和估值失败都用 --，不用 0 代替。
class MSXPreIpoDisplay {
  static const headerAmount = MSXNewFundingBalanceDisplay.failedText;
  static const fiatAmount = MSXNewFundingBalanceDisplay.failedText;

  /// 标的图：先用 logo 或持仓 icon，其次浅色，再深色。都空则返回 null，页面再画 S。
  static String? iconUrl({Object? logo, Object? icons}) {
    final direct = logo?.toString().trim() ?? '';
    if (direct.isNotEmpty) {
      return direct;
    }
    if (icons is! Map) {
      return null;
    }
    final light = icons['light']?.toString().trim() ?? '';
    if (light.isNotEmpty) {
      return light;
    }
    final dark = icons['dark']?.toString().trim() ?? '';
    return dark.isEmpty ? null : dark;
  }

  /// 未中签金额 = 认购金额 - 确认份额。任一无法解析时不用 0 代替。
  static String unallocatedAmount(String amount, String confirmedShares) {
    return _difference(amount, confirmedShares);
  }

  static String _difference(String left, String right) {
    final base = Decimal.tryParse(left.trim());
    final deduction = Decimal.tryParse(right.trim());
    if (base == null || deduction == null) {
      return headerAmount;
    }
    return (base - deduction).toString();
  }

  /// 已加载条数还没到 count，且这一页确实有数据时才继续翻页。
  static bool hasNextPage({
    required int count,
    required int pageIndex,
    required int pageSize,
    required int itemCount,
  }) {
    if (itemCount <= 0 || pageSize <= 0 || count <= 0) {
      return false;
    }
    return pageIndex * pageSize < count;
  }

  /// 1 待开放、2 开放中、3 锁仓中、4 可赎回、5 已结束。其他不当成其中一种。
  static MSXPreIpoAssetStatus assetStatus(Object? value) {
    final code = value is int ? value : int.tryParse(value?.toString() ?? '');
    switch (code) {
      case 1:
        return MSXPreIpoAssetStatus.pendingOpen;
      case 2:
        return MSXPreIpoAssetStatus.open;
      case 3:
        return MSXPreIpoAssetStatus.locked;
      case 4:
        return MSXPreIpoAssetStatus.redeemable;
      case 5:
        return MSXPreIpoAssetStatus.ended;
      default:
        return MSXPreIpoAssetStatus.unknown;
    }
  }

  static MSXPreIpoPnlTone pnlTone(String? amount) {
    final parsed = Decimal.tryParse((amount ?? '').trim());
    if (parsed == null || parsed == Decimal.zero) {
      return MSXPreIpoPnlTone.flat;
    }
    return parsed > Decimal.zero
        ? MSXPreIpoPnlTone.positive
        : MSXPreIpoPnlTone.negative;
  }

  static List<MSXPreIpoHolding> visibleHoldings({
    required List<MSXPreIpoHolding> items,
    required bool hideZeroBalance,
    required String searchKeyword,
  }) {
    return items.where((item) {
      if (hideZeroBalance && _isZero(item.balance)) {
        return false;
      }
      return _matches(searchKeyword, [item.symbol]);
    }).toList();
  }

  static List<MSXPreIpoSubscribeOrder> visibleSubscribes({
    required List<MSXPreIpoSubscribeOrder> items,
    required bool hideZeroBalance,
    required String searchKeyword,
  }) {
    return items.where((item) {
      if (hideZeroBalance && _isZero(item.amount)) {
        return false;
      }
      return _matches(searchKeyword, [item.symbol, item.orderId]);
    }).toList();
  }

  static List<MSXPreIpoRedeemOrder> visibleRedeems({
    required List<MSXPreIpoRedeemOrder> items,
    required bool hideZeroBalance,
    required String searchKeyword,
  }) {
    return items.where((item) {
      if (hideZeroBalance && _isZero(item.amount)) {
        return false;
      }
      return _matches(searchKeyword, [item.symbol, item.orderId]);
    }).toList();
  }

  /// 解析失败不当成 0，避免把缺字段的记录藏掉。
  static bool _isZero(String? amount) {
    final parsed = Decimal.tryParse((amount ?? '').trim());
    return parsed != null && parsed == Decimal.zero;
  }

  static bool _matches(String keyword, List<String> fields) {
    final key = keyword.trim().toLowerCase();
    if (key.isEmpty) {
      return true;
    }
    return fields.any((field) => field.toLowerCase().contains(key));
  }
}
