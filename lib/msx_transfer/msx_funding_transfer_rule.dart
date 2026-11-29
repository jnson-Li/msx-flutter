/// 资金账户与现货、U 本位合约之间的划转规则。
class MSXFundingTransferRule {
  static const fundAccount = 'FUND';
  static const spotAccount = 'SPOT';
  static const usdtFuturesAccount = 'FUTURES_U';

  // 仅用于兼容历史入口和拒绝旧协议参数，不再作为可选账户。
  static const rwaSpotAccount = 'RWA_SPOT';
  static const rwaContractAccount = 'FUTURES_RWA_U';
  static const currency = 'usdt';

  static String? unifiedAccount(String? account) {
    if (account == rwaSpotAccount) return spotAccount;
    if (account == rwaContractAccount) return usdtFuturesAccount;
    return account;
  }

  static const _transferGroup = {fundAccount, spotAccount, usdtFuturesAccount};

  static bool involvesFunding(String? from, String? to) =>
      from == fundAccount || to == fundAccount;

  static bool locksCurrency(String? from, String? to) =>
      involvesFunding(from, to);

  static bool isDirectionAllowed(String? from, String? to) {
    if (from == rwaSpotAccount || to == rwaSpotAccount ||
        from == rwaContractAccount || to == rwaContractAccount) {
      return false;
    }
    if (!involvesFunding(from, to)) return true;
    return from != null && to != null && from != to &&
        _transferGroup.contains(from) && _transferGroup.contains(to);
  }

  static String? fixedCurrency(String? from, String? to) =>
      locksCurrency(from, to) ? currency : null;
}
