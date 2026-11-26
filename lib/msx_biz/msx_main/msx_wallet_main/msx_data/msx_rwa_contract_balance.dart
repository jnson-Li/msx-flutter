import 'package:decimal/decimal.dart';

/// RWA 合约页加载结果。未开通和查询失败分开，避免把未开通显示成 --。
enum MSXRwaContractViewKind {
  /// 未登录或已清空，金额按 0。
  cleared,

  /// 账户接口 data 为 null，尚未开通。
  notOpened,

  /// 查询失败，金额显示 --。
  failed,

  /// 已开通且余额列表可用。列表可以为空。
  success,
}

/// `/ex/future-u/user/rwa/account/info` 拆包后的 data。
class MSXRwaContractAccountInfo {
  const MSXRwaContractAccountInfo({required this.open});

  /// 服务端 `open`。未开通时接口 data 为 null，不会进到这个对象。
  final bool open;
}

/// `/ex/future-u/user/rwa/balance/list` 的单币种余额。
class MSXRwaContractBalance {
  const MSXRwaContractBalance({
    required this.coin,
    required this.walletBalance,
    required this.availableBalance,
    required this.bonus,
    required this.coupon,
    this.notProfit,
    this.amount,
    this.transferBalance,
  });

  final String coin;
  final String? walletBalance;
  final String? availableBalance;
  final String? bonus;
  final String? coupon;

  /// 划转可转数量。后端尚未返回时为 null，划转取值退回 availableBalance。
  final String? transferBalance;

  /// 未实现盈亏。后端尚未返回时为 null，页面显示 --，不用 0 代替。
  final String? notProfit;

  /// 净资产余额，对应合约资产接口的 amount。后端尚未返回时为 null，页面显示 --。
  final String? amount;

  bool get isZeroWallet {
    final parsed = Decimal.tryParse(walletBalance ?? '');
    return parsed == null || parsed == Decimal.zero;
  }
}

/// 划转页需要的 RWA 合约 USDT 数据：可转数量与体验金，均保留接口原始十进制文本。
class MSXRwaContractTransferAmounts {
  const MSXRwaContractTransferAmounts(
      {required this.available, required this.bonus});

  final String available;
  final String bonus;
}

/// RWA 合约账户和余额解析。请求层已经拆掉外层 code，这里只处理 data。
class MSXRwaContractBalanceDisplay {
  static const failedText = '--';

  /// data 为 null 表示未开通，返回 null。结构不对向外抛出，不能当成未开通。
  static MSXRwaContractAccountInfo? tryParseAccount(Object? json) {
    if (json == null) {
      return null;
    }
    if (json is! Map) {
      throw const FormatException('RWA contract account info is not a map');
    }
    final open = json['open'];
    if (open is! bool) {
      throw const FormatException('RWA contract account open flag is missing');
    }
    return MSXRwaContractAccountInfo(open: open);
  }

  /// 账户接口 data 为 null 或 open 为 false 都算未开通。查询失败由调用方单独处理，不能传 null 冒充未开通。
  static bool isAccountOpened(MSXRwaContractAccountInfo? account) =>
      account?.open == true;

  /// 开通接口拆包后的 data。只有 true 算开通成功。
  static bool isOpened(Object? data) => data == true;

  /// 余额 data 必须是数组。null 或非数组返回 null，页面按失败显示，不用空列表冒充。
  static List<MSXRwaContractBalance>? tryParseList(Object? json) {
    if (json is! List) {
      return null;
    }
    final balances = <MSXRwaContractBalance>[];
    for (final item in json) {
      final balance = _parseBalance(item);
      if (balance != null) {
        balances.add(balance);
      }
    }
    return balances;
  }

  /// 划转可转数量。优先取 transferBalance；字段缺失或不是数字时退回 availableBalance，
  /// 都没有可解析的 USDT 时返回 0。字段存在（包括 "0"）时以它为准。
  static String usdtAvailableAmount(List<MSXRwaContractBalance> balances) {
    for (final balance in balances) {
      if (balance.coin.trim().toLowerCase() != 'usdt') {
        continue;
      }
      final transferable = balance.transferBalance;
      if (Decimal.tryParse(transferable ?? '') != null) {
        return transferable!;
      }
      final amount = balance.availableBalance;
      if (Decimal.tryParse(amount ?? '') == null) {
        return '0';
      }
      return amount!;
    }
    return '0';
  }

  /// USDT 体验金。没有 USDT 记录、字段缺失或不是数字时按 0，保持十进制原文不做浮点转换。
  static String usdtBonus(List<MSXRwaContractBalance> balances) {
    for (final balance in balances) {
      if (balance.coin.trim().toLowerCase() != 'usdt') {
        continue;
      }
      final bonus = balance.bonus;
      return Decimal.tryParse(bonus ?? '') == null ? '0' : bonus!;
    }
    return '0';
  }

  /// 头部用 USDT 钱包余额。成功但没有可解析的 USDT 时按 0。
  static String? usdtWalletBalance(List<MSXRwaContractBalance> balances) {
    for (final balance in balances) {
      if (balance.coin.trim().toLowerCase() != 'usdt') {
        continue;
      }
      final amount = balance.walletBalance;
      if (Decimal.tryParse(amount ?? '') == null) {
        return '0';
      }
      return amount;
    }
    return '0';
  }

  /// 头部未实现盈亏。成功但没有 USDT 记录时按 0（账户没有仓位，与钱包余额一致）；
  /// 有 USDT 记录但 notProfit 缺失或不是数字时返回 null，页面显示 --，不用 0 代替。
  static String? usdtNotProfit(List<MSXRwaContractBalance> balances) {
    for (final balance in balances) {
      if (balance.coin.trim().toLowerCase() != 'usdt') {
        continue;
      }
      final amount = balance.notProfit;
      if (Decimal.tryParse(amount ?? '') == null) {
        return null;
      }
      return amount;
    }
    return '0';
  }

  /// 隐藏 0 余额和搜索只作用于已开通的列表。
  static List<MSXRwaContractBalance> visibleBalances({
    required MSXRwaContractViewKind kind,
    required List<MSXRwaContractBalance> balances,
    required bool hideZeroBalance,
    required String searchKeyword,
  }) {
    if (kind != MSXRwaContractViewKind.success) {
      return const <MSXRwaContractBalance>[];
    }
    final keyword = searchKeyword.trim().toLowerCase();
    return [
      for (final balance in balances)
        if ((!hideZeroBalance || !balance.isZeroWallet) &&
            (keyword.isEmpty || balance.coin.toLowerCase().contains(keyword)))
          balance,
    ];
  }

  static MSXRwaContractBalance? _parseBalance(Object? json) {
    if (json is! Map) {
      return null;
    }
    final coin = json['coin']?.toString().trim() ?? '';
    if (coin.isEmpty) {
      return null;
    }
    return MSXRwaContractBalance(
      coin: coin,
      walletBalance: _decimalText(json['walletBalance']),
      availableBalance: _decimalText(json['availableBalance']),
      bonus: _decimalText(json['bonus']),
      coupon: _decimalText(json['coupon']),
      notProfit: _decimalText(json['notProfit']),
      amount: _decimalText(json['amount']),
      transferBalance: _decimalText(json['transferBalance']),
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
}
