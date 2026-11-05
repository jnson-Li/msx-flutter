import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_small_assets_exchange_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

MSXSmallAssetExchangeItemModel _asset(int id, String msxAmount) =>
    MSXSmallAssetExchangeItemModel(
      currencyId: id,
      currency: 'C$id',
      availableAmount: '1',
      convertMSXAmount: msxAmount,
    );

MSXWalletSmallAssetsExchangeController _controller(
  String feeRate,
  List<String> msxAmounts,
) {
  final assets = [
    for (var i = 0; i < msxAmounts.length; i++) _asset(i + 1, msxAmounts[i]),
  ];
  return MSXWalletSmallAssetsExchangeController()
    ..smallAssetExchangeListModel = MSXSmallAssetExchangeListModel(
      maxSwapLimit: 10,
      feeRate: feeRate,
      balances: assets,
    )
    ..selectedAssets.addAll(assets);
}

void main() {
  MSXAppInfo? previousAppInfo;

  setUp(() {
    previousAppInfo = MSXAppInfoManager().appInfo;
    MSXAppInfoManager().appInfo = null;
  });
  tearDown(() => MSXAppInfoManager().appInfo = previousAppInfo);

  group('小额兑换 JU 金额与手续费', () {
    test('扣费后到账与手续费按选中资产合计计算，相加等于合计', () {
      final controller = _controller('0.02', ['1.5', '2.5']);
      expect(controller.selectedAssetsAmount(), '3.92');
      expect(controller.calculateFee(), '0.08');
      expect(controller.selectedAssetsAmount(delFee: false), '4');
    });

    test('累加和乘费率不因浮点误差在第 8 位少 1', () {
      final sum = _controller('0', ['0.7', '0.1']);
      expect(sum.selectedAssetsAmount(), '0.8');

      final fee = _controller('0.1', ['0.29']);
      expect(fee.calculateFee(), '0.029');
      expect(fee.selectedAssetsAmount(), '0.261');

      final net = _controller('0.1', ['0.011']);
      expect(net.selectedAssetsAmount(), '0.0099');
      expect(net.calculateFee(), '0.0011');
    });

    test('极小手续费按普通小数展示，不出现科学计数法或空白', () {
      final controller = _controller('0.002', ['0.00005']);
      expect(controller.calculateFee(), '0.0000001');
      expect(controller.selectedAssetsAmount(), '0.0000499');
    });

    test('大额合计保留完整精度并截断到 8 位小数', () {
      final controller = _controller('0', ['123456789.12345678', '0.00000001']);
      expect(controller.selectedAssetsAmount(), '123,456,789.12345679');

      final withFee = _controller('0.001', ['0.123456789']);
      expect(withFee.calculateFee(), '0.00012345');
      expect(withFee.selectedAssetsAmount(), '0.12333333');
    });

    test('未选资产、费率缺失或折合数量无法解析时按 0 计算', () {
      final empty = _controller('0.02', []);
      expect(empty.selectedAssetsAmount(), '0');
      expect(empty.calculateFee(), '0');

      final noRate = _controller('', ['1.5']);
      expect(noRate.calculateFee(), '0');
      expect(noRate.selectedAssetsAmount(), '1.5');

      final badAmount = _controller('0.02', ['abc', '1']);
      expect(badAmount.selectedAssetsAmount(), '0.98');
    });
  });
}
