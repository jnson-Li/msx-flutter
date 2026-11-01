import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_math/msx_spot_trade_math.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

void main() {
  test('resolved direction rate avoids applying VIP and MSX discount twice',
      () {
    final math = MSXSpotTradeMath(
        useEffectiveRate: true,
        effectiveFeeRate: '0.00225',
        tradeDeductionFeeModel: MSXTradeDeductionFeeModel.fromJson(
            {'deductEnable': true, 'discountRate': '0.25'}));
    final result = math.getEstimatedFee(
        spotDoOrderModel: MSXSpotDoOrderModel.limit,
        isSellState: false,
        amount: '100',
        price: '350',
        lastPrice: '350');
    expect(Decimal.parse(result!), Decimal.parse('0.225'));
  });
  test('missing effective rate stays unknown rather than charging zero', () {
    final math = MSXSpotTradeMath(useEffectiveRate: true);
    expect(
        math.getEstimatedFee(
            spotDoOrderModel: MSXSpotDoOrderModel.market,
            isSellState: false,
            amount: '100',
            price: '350',
            lastPrice: '350'),
        null);
  });
  test('explicit zero rate stays zero', () {
    final math =
        MSXSpotTradeMath(useEffectiveRate: true, effectiveFeeRate: '0');
    final result = math.getEstimatedFee(
        spotDoOrderModel: MSXSpotDoOrderModel.market,
        isSellState: true,
        amount: '100',
        price: '350',
        lastPrice: '350');
    expect(Decimal.parse(result!), Decimal.zero);
  });
}
