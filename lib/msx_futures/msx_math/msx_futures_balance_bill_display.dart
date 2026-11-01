import 'package:decimal/decimal.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_balance_bills.dart';

class MSXFuturesBalanceBillDisplay {
  const MSXFuturesBalanceBillDisplay({this.coin, this.amount});

  final String? coin;
  final String? amount;
}

/// 零金额手续费流水使用抵扣币种和支出金额；其他流水保留原展示。
/// 不改写原始 coin、amount 或 afterAmount，余额仍属于原账户币种。
MSXFuturesBalanceBillDisplay formatFuturesBalanceBill(
  MSXJCBalanceBillsModel bill,
) {
  final useDeduction =
      bill.type == 'FEE' && Decimal.tryParse(bill.amount ?? '') == Decimal.zero;
  if (!useDeduction) {
    return MSXFuturesBalanceBillDisplay(
      coin: bill.coin?.toUpperCase(),
      amount: bill.amount,
    );
  }

  // 只增加一个负号并保留接口金额精度，避免浮点换算和重复负号。
  final fee = bill.deductFee;
  final magnitude = fee != null && (fee.startsWith('-') || fee.startsWith('+'))
      ? fee.substring(1)
      : fee;
  return MSXFuturesBalanceBillDisplay(
    coin: bill.deductCoin?.toUpperCase(),
    amount: magnitude == null || magnitude.isEmpty ? null : '-$magnitude',
  );
}
