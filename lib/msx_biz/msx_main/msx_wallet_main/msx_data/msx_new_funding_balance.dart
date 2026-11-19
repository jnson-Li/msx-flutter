import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_exact_money.dart';

/// 资金账户单币种。数量是 [totalAmount]，可用是 [walletBalance]，冻结单独存放。
class MSXFundAccountAsset {
  const MSXFundAccountAsset({
    required this.currency,
    required this.currencyId,
    required this.totalAmount,
    required this.walletBalance,
    required this.frozen,
  });

  final String currency;
  final int? currencyId;
  final String? totalAmount;
  final String? walletBalance;
  final String? frozen;
}

/// `/ex/spot/balance/fundAccount/balances` 的 data。
/// 折 U 估值无法解析时 [tryParse] 返回 null，避免查询失败被当成 0。
class MSXFundAccountBalances {
  const MSXFundAccountBalances({
    required this.totalUsdtAmount,
    required this.totalBtcAmount,
    required this.assets,
  });

  /// 资产估值，折 USDT。
  final String totalUsdtAmount;

  /// 资产估值，折 BTC。服务端没给或无法解析时为 null。
  final String? totalBtcAmount;

  final List<MSXFundAccountAsset> assets;

  MSXFundAccountAsset? assetOf(String currency) {
    final key = currency.trim().toLowerCase();
    for (final asset in assets) {
      if (asset.currency.trim().toLowerCase() == key) {
        return asset;
      }
    }
    return null;
  }

  /// USDT 数量。没有该币或数量无法解析时按 0，供列表和隐藏 0 余额使用。
  String get usdtQuantity => _decimalOrZero(assetOf('usdt')?.totalAmount);

  /// USDT 可用。没有该币或可用无法解析时按 0，供划转可转额度使用。
  String get usdtWalletBalance =>
      _decimalOrZero(assetOf('usdt')?.walletBalance);

  /// 指定币种可用。没有该币或可用无法解析时按 0，供提现可用额使用。
  String walletBalanceOf(String currency) =>
      _decimalOrZero(assetOf(currency)?.walletBalance);

  static String _decimalOrZero(String? amount) {
    if (Decimal.tryParse(amount ?? '') == null) {
      return '0';
    }
    return amount!;
  }

  /// [json] 是接口 data。`totalUsdtAmount` 缺失或不是数字时返回 null。
  static MSXFundAccountBalances? tryParse(Object? json) {
    if (json is! Map) {
      return null;
    }
    final totalUsdt = _decimalText(json['totalUsdtAmount']);
    if (totalUsdt == null) {
      return null;
    }
    final rawAssets = json['assets'];
    final assets = <MSXFundAccountAsset>[];
    if (rawAssets is List) {
      for (final item in rawAssets) {
        final asset = _parseAsset(item);
        if (asset != null) {
          assets.add(asset);
        }
      }
    }
    return MSXFundAccountBalances(
      totalUsdtAmount: totalUsdt,
      totalBtcAmount: _decimalText(json['totalBtcAmount']),
      assets: assets,
    );
  }

  static MSXFundAccountAsset? _parseAsset(Object? json) {
    if (json is! Map) {
      return null;
    }
    final currency = json['currency']?.toString().trim() ?? '';
    if (currency.isEmpty) {
      return null;
    }
    return MSXFundAccountAsset(
      currency: currency,
      currencyId: _readInt(json['currencyId']),
      totalAmount: _decimalText(json['totalAmount']),
      walletBalance: _decimalText(json['walletBalance']),
      frozen: _decimalText(json['frozen']),
    );
  }

  static String? _decimalText(Object? value) {
    if (value == null) {
      return null;
    }
    final text = value.toString();
    if (Decimal.tryParse(text) == null) {
      return null;
    }
    return text;
  }

  static int? _readInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '');
  }
}

/// 提现可用额规则。提现扣资金账户，[available] 为 null 表示未加载或查询失败。
class MSXNewFundingWithdraw {
  /// 未加载、失败或金额无法解析一律算不足，避免按 0 或浮点误差放行提交。
  static bool isInsufficient({
    required String? available,
    required String? amount,
  }) {
    final balance = msxMoneyDecimal(available);
    final requested = msxMoneyDecimal(amount);
    if (balance == null || requested == null) {
      return true;
    }
    return requested > balance;
  }
}

/// 资金账户余额展示状态。失败和 0 分开，避免查询失败被当成空账户。
enum MSXNewFundingBalanceKind {
  /// 未登录或已清空，按 0 展示。
  cleared,

  /// 查询失败，展示 --。
  failed,

  /// 已拿到折 U 估值。
  success,
}

/// 资金账户金额展示规则。传入的可以是估值或数量，这里只决定失败时是否改写。
class MSXNewFundingBalanceDisplay {
  static const failedText = '--';

  static bool isZero(String? amount) {
    final parsed = Decimal.tryParse(amount ?? '');
    return parsed != null && parsed == Decimal.zero;
  }

  /// 失败仍展示 USDT 行。只有清空，或成功且数量为 0 时，才随「隐藏 0 余额」隐藏。
  static bool showUsdtRow({
    required MSXNewFundingBalanceKind kind,
    required String? availableAmount,
    required bool hideZeroBalance,
    required String searchKeyword,
  }) {
    final keyword = searchKeyword.trim().toLowerCase();
    if (keyword.isNotEmpty && !'usdt'.contains(keyword)) {
      return false;
    }
    if (kind == MSXNewFundingBalanceKind.failed) {
      return true;
    }
    if (!hideZeroBalance) {
      return true;
    }
    if (kind == MSXNewFundingBalanceKind.cleared) {
      return false;
    }
    return !isZero(availableAmount);
  }

  /// 成功金额走 [format]；无法解析时按失败展示，不用 0 代替。
  static String usdtText({
    required MSXNewFundingBalanceKind kind,
    required String? availableAmount,
    required String zeroText,
    required String Function(String amount) format,
  }) {
    if (kind == MSXNewFundingBalanceKind.failed) {
      return failedText;
    }
    if (kind != MSXNewFundingBalanceKind.success) {
      return zeroText;
    }
    if (Decimal.tryParse(availableAmount ?? '') == null) {
      return failedText;
    }
    return format(availableAmount!);
  }

  /// 计价为 BTC 时用服务端折 BTC 估值。缺失只让头部显示 --，不改变 USDT 数量。
  static String headerAmount({
    required MSXNewFundingBalanceKind kind,
    required String usdtText,
    required bool pricingInBtc,
    required String? btcConverted,
    required String btcZeroText,
  }) {
    if (kind == MSXNewFundingBalanceKind.failed) {
      return failedText;
    }
    if (!pricingInBtc) {
      return usdtText;
    }
    if (kind == MSXNewFundingBalanceKind.cleared) {
      return btcZeroText;
    }
    if (btcConverted == null || btcConverted.isEmpty) {
      return failedText;
    }
    return btcConverted;
  }

  /// 法币或估值折合。成功但折合失败显示 --，清空时显示 0。
  static String convertedAmount({
    required MSXNewFundingBalanceKind kind,
    required String? converted,
    required String zeroText,
  }) {
    if (kind == MSXNewFundingBalanceKind.failed) {
      return failedText;
    }
    if (kind != MSXNewFundingBalanceKind.success) {
      return zeroText;
    }
    if (converted == null || converted.isEmpty) {
      return failedText;
    }
    return converted;
  }
}
