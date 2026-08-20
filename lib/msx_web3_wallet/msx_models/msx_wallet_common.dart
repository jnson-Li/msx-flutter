import 'package:dartx/dartx_io.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';

enum MSXWeb3WalletTabType {
  COIN_TYPE("COIN_TYPE"), // None
  HISTORY("HISTORY"), // 历史
  PENDING("PENDING"); // Pending

  const MSXWeb3WalletTabType(this.value);

  final String value;

  static MSXWeb3WalletTabType? fromValue(dynamic value) =>
      MSXWeb3WalletTabType.values.firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXWeb3WalletTabType.COIN_TYPE:
        return context.l10n().recharge_fast_coin_name;
      case MSXWeb3WalletTabType.HISTORY:
        return context.l10n().web3_home_tab_confirmed;
      case MSXWeb3WalletTabType.PENDING:
        return context.l10n().web3_home_tab_pending;
    }
  }
}
