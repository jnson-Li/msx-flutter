import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

enum MSXCommonTag {
  MSXTransfer("MCMTransfer"), //划转
  Borrow("Borrow"), //借款
  Refund("Refund"), //还款
  Interest("Interest"), //利息
  Trade("Trade"); //交易

  final String value;

  const MSXCommonTag(this.value);

  static MSXCommonTag? fromInt(dynamic value) =>
      MSXCommonTag.values.firstOrNullWhere(
        (element) => element.value == value,
      );

  String name(BuildContext context) {
    switch (this) {
      case MSXCommonTag.MSXTransfer:
        return context.l10n().wallet_transfer;
      case MSXCommonTag.Borrow:
        return context.l10n().borrow_history;
      case MSXCommonTag.Refund:
        return context.l10n().refund_history;
      case MSXCommonTag.Interest:
        return context.l10n().interest_history;
      case MSXCommonTag.Trade:
        return context.l10n().deal_record;
    }
  }
}

enum MSXTakerMaker {
  taker('TAKER'),
  maker('MAKER');

  final String value;

  const MSXTakerMaker(this.value);

  static MSXTakerMaker? fromString(dynamic value) =>
      MSXTakerMaker.values.firstOrNullWhere((element) => element.value == value);
}

enum MSXFundsHistorySide {
  all('ALL'),
  sideOne('SIDEONE'),
  sideTwo('SIDETWO');

  final String value;

  const MSXFundsHistorySide(this.value);
}
