import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';

void main() {
  group('MSXTradeDeductionFeeModel.fromJson', () {
    test('keeps string discountRate', () {
      final model = MSXTradeDeductionFeeModel.fromJson({
        'deductEnable': true,
        'discountRate': '0.25',
      });

      expect(model.discountRate, '0.25');
      expect(model.deductEnable, isTrue);
    });

    test('converts numeric discountRate to string', () {
      final model = MSXTradeDeductionFeeModel.fromJson({
        'deductEnable': false,
        'discountRate': 0.25,
      });

      expect(model.discountRate, '0.25');
      expect(model.deductEnable, isFalse);
    });
  });
}
