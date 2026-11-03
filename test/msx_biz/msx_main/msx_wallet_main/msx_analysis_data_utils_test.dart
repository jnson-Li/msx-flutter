import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_analysis_profit_loss/msx_utils/msx_analysis_data_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  MSXAppInfo? previousAppInfo;

  setUp(() => previousAppInfo = MSXAppInfoManager().appInfo);
  tearDown(() => MSXAppInfoManager().appInfo = previousAppInfo);

  void useCommaDecimal() {
    MSXAppInfoManager().appInfo =
        MSXAppInfo(decimalSeparator: ',', groupingSeparator: '.');
  }

  // 法币零值函数会先读取全局法币设置，需要可用的 kGlobalRef
  Future<void> pumpGlobalRef(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return const SizedBox();
      }),
    ));
  }

  group('总资产字符串', () {
    test('USDT 计价补足 4 位小数，其他计价补足 8 位，忽略大小写', () {
      expect(zeroTotalAssetString(coinConvert: 'usdt'), '0.0000');
      expect(zeroTotalAssetString(coinConvert: 'USDT'), '0.0000');
      expect(zeroTotalAssetString(coinConvert: 'btc'), '0.00000000');
      expect(zeroTotalAssetString(), '0.00000000');
    });

    test('零值使用当前语言的小数分隔符', () {
      useCommaDecimal();
      expect(zeroTotalAssetString(coinConvert: 'usdt'), '0,0000');
    });

    test('金额带千分位并补足最小小数位', () {
      expect(getTotalAssetString('1234.5', coinConvert: 'usdt'), '1,234.5000');
      expect(getTotalAssetString('0', coinConvert: 'btc'), '0.00000000');
    });

    test('金额缺失或无法解析时显示零值，不显示原始文本', () {
      expect(getTotalAssetString(null, coinConvert: 'usdt'), '0.0000');
      expect(getTotalAssetString('abc', coinConvert: 'btc'), '0.00000000');
    });
  });

  group('盈亏率字符串', () {
    test('小数按百分比展示，正数带加号，至少 2 位小数', () {
      expect(getProfitLossRateString('0.0123'), '+1.23%');
      expect(getProfitLossRateString('-0.05'), '-5.00%');
      expect(getProfitLossRateString('12.3456'), '+1,234.56%');
    });

    test('乘 100 不引入浮点误差', () {
      expect(getProfitLossRateString('0.07'), '+7.00%');
      expect(getProfitLossRateString('0.29'), '+29.00%');
    });

    test('盈亏率缺失或无法解析时显示 +0.00%', () {
      expect(getProfitLossRateString(null), '+0.00%');
      expect(getProfitLossRateString(''), '+0.00%');
      expect(getProfitLossRateString('abc'), '+0.00%');
      expect(profitLossZeroRateString, '+0.00%');
    });

    test('使用当前语言的小数和千分位分隔符', () {
      useCommaDecimal();
      expect(getProfitLossRateString('0.0123'), '+1,23%');
      expect(getProfitLossRateString('12.3456'), '+1.234,56%');
      expect(profitLossZeroRateString, '+0,00%');
    });

    test('盈亏总字符串把盈亏率拼在金额后的括号里', () {
      expect(getProfitLossString('+\$12.34', '0.0123'), '+\$12.34(+1.23%)');
      expect(getProfitLossString('-\$1.00', null), '-\$1.00(+0.00%)');
    });
  });

  group('法币零值字符串', () {
    testWidgets('盈亏零值带加号和法币符号，小数位跟随法币', (tester) async {
      await pumpGlobalRef(tester);
      expect(profitLossZeroAmountString(fiatSymbol: 'usd'), '+\$0.00');
      expect(profitLossZeroAmountString(fiatSymbol: 'krw'), '+₩0');
      expect(profitLossZeroString(fiatSymbol: 'usd'), '+\$0.00(+0.00%)');
    });

    testWidgets('未指定法币时使用当前选择的法币', (tester) async {
      await pumpGlobalRef(tester);
      expect(profitLossZeroAmountString(), '+\$0.00');
      expect(zeroTotalAssetConvertString(), '≈\$0.00');

      kGlobalRef.read(fiatConvertProvider.notifier).state = 'CNY';
      expect(profitLossZeroAmountString(), '+￥0.00');
      expect(zeroTotalAssetConvertString(), '≈￥0.00');
    });

    testWidgets('指定法币优先于当前选择的法币', (tester) async {
      await pumpGlobalRef(tester);
      kGlobalRef.read(fiatConvertProvider.notifier).state = 'CNY';
      expect(zeroTotalAssetConvertString(fiatSymbol: 'hkd'), '≈HK\$0.00');
      expect(profitLossZeroAmountString(fiatSymbol: 'eur'), '+€0.00');
    });

    testWidgets('法币零值使用当前语言的小数分隔符', (tester) async {
      await pumpGlobalRef(tester);
      useCommaDecimal();
      expect(profitLossZeroAmountString(fiatSymbol: 'usd'), '+\$0,00');
      expect(zeroTotalAssetConvertString(fiatSymbol: 'usd'), '≈\$0,00');
    });
  });
}
