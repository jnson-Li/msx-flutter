/// 资金账户、RWA 现货和 RWA 合约的划转约束。
/// 资金账户、RWA 现货、RWA 合约、币币现货、U 本位合约五个账户之间可两两互转，币种仅限 USDT。
/// 币币现货与 U 本位合约之间保持原有规则，不强制锁定币种。
/// 链上、股票仍只和币币现货对向。
class MSXFundingTransferRule {
  static const fundAccount = 'FUND';
  static const spotAccount = 'SPOT';
  static const usdtFuturesAccount = 'FUTURES_U';
  static const rwaSpotAccount = 'RWA_SPOT';
  static const rwaContractAccount = 'FUTURES_RWA_U';
  static const currency = 'usdt';

  /// 可两两互转的五个账户：资金账户、币币现货、U 本位合约、RWA 现货、RWA 合约。
  static const _transferGroup = {
    fundAccount,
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
    // 涉及资金账户或 RWA 账户时，两端都必须在五账户互转范围内。
    return _transferGroup.contains(from) && _transferGroup.contains(to);
  }

  /// 账户弹层是否展示 RWA 现货。对侧是资金账户、币币现货、U 本位合约或 RWA 合约时展示。
  static bool showsRwaSpotChoice({
    required bool pickingFrom,
    String? from,
    String? to,
  }) {
    final other = pickingFrom ? to : from;
    return other != rwaSpotAccount && _transferGroup.contains(other);
  }

  /// 账户弹层是否展示 RWA 合约。对侧是资金账户、币币现货、U 本位合约或 RWA 现货时展示。
  static bool showsRwaContractChoice({
    required bool pickingFrom,
    String? from,
    String? to,
  }) {
    final other = pickingFrom ? to : from;
    return other != rwaContractAccount && _transferGroup.contains(other);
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
