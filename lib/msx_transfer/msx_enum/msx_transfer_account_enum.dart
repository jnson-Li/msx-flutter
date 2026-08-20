import 'package:dartx/dartx.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

enum MSXTransferAccountTag {
  Spot("SPOT"),
  Margin("LEVER"),
  USDTFutures("FUTURES_U"),
  CoinFutures("FUTURES_C"),
  CeDefi("CE_DEFI"),
  JuPay("JU_PAY"),
  Stock("EQUITY");


  // wallet_u_contract_account_f

  final String value;

  const MSXTransferAccountTag(this.value);

  static MSXTransferAccountTag? fromString(dynamic value) => MSXTransferAccountTag.values
      .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXTransferAccountTag.Spot:
        return context.l10n().wallet_spot_account_f;
      case MSXTransferAccountTag.Margin:
        return context.l10n().wallet_lever_account_f;
      case MSXTransferAccountTag.USDTFutures:
        return context.l10n().wallet_u_contract_account_f;
      case MSXTransferAccountTag.CoinFutures:
        return context.l10n().wallet_b_contract_account_f;
      case MSXTransferAccountTag.CeDefi:
        return context.l10n().wallet_b_chain_account_f;
      case MSXTransferAccountTag.JuPay:
        return context.l10n().wallet_b_jupay_account_f;
      case MSXTransferAccountTag.Stock:
        return context.l10n().wallet_b_stock_account_f;
    }
  }
}