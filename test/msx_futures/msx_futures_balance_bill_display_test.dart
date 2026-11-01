import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_balance_bills.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_balance_bills_cell.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_balance_bill_display.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

MSXJCBalanceBillsModel bill([Map<String, dynamic> fields = const {}]) {
  return MSXJCBalanceBillsModel.fromMap({
    'coin': 'usdt',
    'symbol': 'btc_usdt',
    'type': 'FEE',
    'amount': '0.00000000',
    'afterAmount': '1027.85136905',
    'createdTime': 0,
    'deductFee': '1.39613040',
    'deductCoin': 'mSx',
    ...fields,
  });
}

void main() {
  setUp(() async => Lokalise.initMock());

  // 覆盖数值意义上的零，不通过 double 比较，原始金额和余额不被替换。
  for (final amount in ['0', '0.00000000', '-0.000', 0]) {
    test('零金额手续费展示抵扣币种和负数金额：$amount', () {
      final source = bill({'amount': amount});
      final display = formatFuturesBalanceBill(source);

      expect(display.coin, 'MSX');
      expect(display.amount, '-1.39613040');
      expect(source.coin, 'usdt');
      expect(source.amount, amount.toString());
      expect(source.afterAmount, '1027.85136905');
      expect(source.deductFee, '1.39613040');
      expect(source.deductCoin, 'mSx');
    });
  }

  for (final type in ['EXCHANGE', 'FUND', 'CLOSE_POSITION', null]) {
    test('非 FEE 类型即使金额为零也保留原展示：$type', () {
      final display = formatFuturesBalanceBill(bill({'type': type}));
      expect(display.coin, 'USDT');
      expect(display.amount, '0.00000000');
    });
  }

  for (final amount in [
    '-3.56907583',
    '0.00000000000000000001',
    '1.2',
    '',
    'invalid',
    null,
  ]) {
    test('非零、缺失或非法金额不误判为零：$amount', () {
      final display = formatFuturesBalanceBill(bill({'amount': amount}));
      expect(display.coin, 'USDT');
      expect(display.amount, amount);
    });
  }

  for (final fee in [
    '0',
    '1.000000000000000001',
    '-1.39613040',
    '+1.39613040',
  ]) {
    test('抵扣金额保持精度且仅显示一个负号：$fee', () {
      final display = formatFuturesBalanceBill(bill({'deductFee': fee}));
      final magnitude = fee.replaceFirst(RegExp(r'^[+-]'), '');
      expect(display.amount, '-$magnitude');
    });
  }

  test('数值类型抵扣金额转为展示文本', () {
    final source = bill({'deductFee': 2});
    expect(source.deductFee, '2');
    expect(formatFuturesBalanceBill(source).amount, '-2');
  });

  test('缺少抵扣字段时不伪造抵扣金额或币种', () {
    final display = formatFuturesBalanceBill(
      bill({'deductFee': null, 'deductCoin': null}),
    );
    expect(display.coin, isNull);
    expect(display.amount, isNull);
  });

  // 使用真实流水组件验证普通/RWA 合约和赠金下划线分支，测试不访问网络。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    for (final bonus in ['0.00000000', '0.10']) {
      testWidgets('$market 抵扣流水展示及原余额币种（bonus=$bonus）', (tester) async {
        final source = bill({
          'symbol': market == MSXKlineMarketType.rwaFutures
              ? 'aapl_usdt'
              : 'btc_usdt',
          'bonus': bonus,
        });
        await tester.pumpWidget(
          ProviderScope(
            child: MSXAppTheme(
              theme: MSXAppThemeData.light(),
              child: MaterialApp(
                theme: MSXJCThemeData.light,
                locale: const Locale('zh', 'CN'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                home: Scaffold(
                  body: MSXJCFuturesBalanceBillsCell(
                    coinType: market,
                    billsModel: source,
                    marketRepository: MSXFuturesMarketDataRepository(
                      loader: (_) async => [],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('MSX'), findsOneWidget);
        expect(find.text('-1.39613040', findRichText: true), findsOneWidget);
        expect(find.text('余额(USDT)'), findsOneWidget);
        expect(find.text('余额(MSX)'), findsNothing);
        expect(find.text('1027.85136905', findRichText: true), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
