import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';

void main() {
  group('RWA 现货资产行法币折合', () {
    test('折合为 0 时不展示，和币币现货一致', () {
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('0'), isFalse);
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('0.00'), isFalse);
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('0.00000000'), isFalse);
    });

    test('折合不为 0 时展示', () {
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('0.01'), isTrue);
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('12.34'), isTrue);
    });

    test('换算失败仍展示，由页面显示 --', () {
      expect(MSXRwaSpotBalanceDisplay.showRowFiat(null), isTrue);
      expect(MSXRwaSpotBalanceDisplay.showRowFiat(''), isTrue);
    });

    test('非数字文本不当作 0 隐藏', () {
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('1,234.56'), isTrue);
      expect(MSXRwaSpotBalanceDisplay.showRowFiat('--'), isTrue);
    });
  });
}
