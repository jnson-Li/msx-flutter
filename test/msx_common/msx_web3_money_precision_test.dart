import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_dex_routes_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('兑换率在双向切换时保留大额和极小报价，不经过浮点值', () {
    final controller = MSXWeb3SwapHomeController();
    addTearDown(() {
      controller.payController.dispose();
      controller.payFocusNode.dispose();
    });
    controller.fromToken.value = SwapTokenModel(symbol: 'AAA', decimals: '18');
    controller.toToken.value = SwapTokenModel(symbol: 'BBB', decimals: '18');
    controller.quoteModel.value = SwapDexRoutesModel(
      fromTokenAmount: '1000000000000000000',
      toTokenAmount: '9007199254740993000000000000000001',
    );
    expect(controller.getExchangeRate(),
        '1 AAA ≈ 9007199254740993.000000000000000001 BBB');
    controller.switchExchangeRate.value = true;
    expect(controller.getExchangeRate(), '1 BBB ≈ 0.00000000000000011 AAA');
    controller.quoteModel.value =
        SwapDexRoutesModel(fromTokenAmount: '0', toTokenAmount: '1');
    expect(controller.getExchangeRate(), '--');
    controller.quoteModel.value =
        SwapDexRoutesModel(fromTokenAmount: 'invalid', toTokenAmount: '1');
    expect(controller.getExchangeRate(), '--');
  });

  test('金额有效性拒绝非有限值，支持极小正数和大额字符串', () {
    expect(MSXCommonUtils.isNumberThan0('1e-400'), isTrue);
    expect(MSXCommonUtils.isNumberThan0('9007199254740993.000000000000000001'),
        isTrue);
    for (final value in [null, '', '0', '-1', 'NaN', 'Infinity', 'invalid']) {
      expect(MSXCommonUtils.isNumberThan0(value), isFalse);
    }
    expect(msxMoneyDecimal(0.58), isNull);
    expect(msxMoneyDecimal('1,2'), isNull);
    expect(msxMoneyDecimal('1,000,00'), isNull);
    expect(msxMoneyRatioNonZeroDigits('1', '300000000000000000000'),
        '0.0000000000000000000033');
  });
}
