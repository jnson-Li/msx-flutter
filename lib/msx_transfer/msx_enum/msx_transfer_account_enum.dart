import 'package:dartx/dartx.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

enum MSXTransferAccountTag {
  Spot("SPOT"),
  Margin("LEVER"),
  USDTFutures("FUTURES_U"),
  CoinFutures("FUTURES_C"),
  CeDefi("CE_DEFI"),
  JuPay("JU_PAY"),
  Stock("EQUITY"),
  Fund("FUND"),
  /// RWA 现货。可与资金账户、RWA 合约互转，币种锁定 USDT。
  RwaSpot("RWA_SPOT"),
  /// RWA 合约。可与资金账户、RWA 现货互转，币种锁定 USDT。
  RwaContract("FUTURES_RWA_U");


  // wallet_crypto_contract_account

  final String value;

  const MSXTransferAccountTag(this.value);

  static MSXTransferAccountTag? fromString(dynamic value) => MSXTransferAccountTag.values
      .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXTransferAccountTag.Spot:
        return context.l10n().wallet_crypto_spot_account;
      case MSXTransferAccountTag.Margin:
        return context.l10n().wallet_lever_account_f;
      case MSXTransferAccountTag.USDTFutures:
        return context.l10n().wallet_crypto_contract_account;
      case MSXTransferAccountTag.CoinFutures:
        return context.l10n().wallet_b_contract_account_f;
      case MSXTransferAccountTag.CeDefi:
        return context.l10n().wallet_b_chain_account_f;
      case MSXTransferAccountTag.JuPay:
        return context.l10n().wallet_b_msx_pay_account_f;
      case MSXTransferAccountTag.Stock:
        return context.l10n().wallet_b_stock_account_f;
      case MSXTransferAccountTag.Fund:
        return context.l10n().wallet_new_funding_account;
      case MSXTransferAccountTag.RwaSpot:
        return context.l10n().wallet_rwa_spot_tab;
      case MSXTransferAccountTag.RwaContract:
        return context.l10n().wallet_rwa_contract_tab;
    }
  }
}