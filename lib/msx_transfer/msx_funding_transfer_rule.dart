/// 资金账户、RWA 现货和 RWA 合约的划转约束。
/// 资金账户可与币币现货、U 本位合约、RWA 现货、RWA 合约互转。
/// RWA 现货和 RWA 合约可以互转，也可以和资金账户互转，不和币币现货、U 本位合约互转。
/// 链上、JuPay、股票仍只和币币现货对向。
class MSXFundingTransferRule {
  static const fundAccount = 'FUND';
  static const spotAccount = 'SPOT';
  static const usdtFuturesAccount = 'FUTURES_U';
  static const rwaSpotAccount = 'RWA_SPOT';
  static const rwaContractAccount = 'FUTURES_RWA_U';
  static const currency = 'usdt';

  static const _fundCounterparts = {
    spotAccount,
    usdtFuturesAccount,
    rwaSpotAccount,
    rwaContractAccount,
  };

  static bool involvesFunding(String? from, String? to) {
    return from == fundAccount || to == fundAccount;
  }

  static bool involvesRwaSpot(String? from, String? to) {
    return from == rwaSpotAccount || to == rwaSpotAccount;
  }

  static bool involvesRwaContract(String? from, String? to) {
    return from == rwaContractAccount || to == rwaContractAccount;
  }

  /// 资金账户、RWA 现货或 RWA 合约参与时锁定 USDT，币种选择不可点。
  static bool locksCurrency(String? from, String? to) {
    return involvesFunding(from, to) ||
        involvesRwaSpot(from, to) ||
        involvesRwaContract(from, to);
  }

  /// 不涉及资金账户、RWA 现货和 RWA 合约的方向保持原有组合。
  static bool isDirectionAllowed(String? from, String? to) {
    if (!involvesFunding(from, to) &&
        !involvesRwaSpot(from, to) &&
        !involvesRwaContract(from, to)) {
      return true;
    }
    if (from == null || to == null || from == to) {
      return false;
    }
    // RWA 现货和 RWA 合约可以双向直接划转，必须先于下面的资金账户对向判断。
    if ((from == rwaSpotAccount && to == rwaContractAccount) ||
        (from == rwaContractAccount && to == rwaSpotAccount)) {
      return true;
    }
    // RWA 合约除了 RWA 现货，只和资金账户对向，不能落到后面的资金账户通用规则。
    if (involvesRwaContract(from, to)) {
      return (from == rwaContractAccount && to == fundAccount) ||
          (from == fundAccount && to == rwaContractAccount);
    }
    if (involvesRwaSpot(from, to)) {
      return (from == rwaSpotAccount && to == fundAccount) ||
          (from == fundAccount && to == rwaSpotAccount);
    }
    return (from == fundAccount && _fundCounterparts.contains(to)) ||
        (to == fundAccount && _fundCounterparts.contains(from));
  }

  /// 账户弹层是否展示 RWA 现货。对侧是资金账户，或正在和 RWA 合约对向时展示。
  static bool showsRwaSpotChoice({
    required bool pickingFrom,
    String? from,
    String? to,
  }) {
    final other = pickingFrom ? to : from;
    return other == fundAccount || other == rwaContractAccount;
  }

  /// 账户弹层是否展示 RWA 合约。对侧是资金账户，或正在和 RWA 现货对向时展示。
  static bool showsRwaContractChoice({
    required bool pickingFrom,
    String? from,
    String? to,
  }) {
    final other = pickingFrom ? to : from;
    return other == fundAccount || other == rwaSpotAccount;
  }

  /// 划转涉及 RWA 合约且确认未开通时展示开通提示。开通状态为 null（查询中或查询失败）时不提示。
  static bool showsRwaContractNotOpened({
    String? from,
    String? to,
    required bool? rwaContractOpened,
  }) {
    return involvesRwaContract(from, to) && rwaContractOpened == false;
  }

  /// 涉及资金账户、RWA 现货或 RWA 合约时币种固定为 usdt。不涉及则返回 null。
  static String? fixedCurrency(String? from, String? to) {
    if (!locksCurrency(from, to)) {
      return null;
    }
    return currency;
  }
}
