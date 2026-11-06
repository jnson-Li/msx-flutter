import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_widgets/msx_fee_deduction_info_sheet.dart';

import '../msx_fee_deduction/msx_fee_deduction_model_test.dart'
    show feeOverviewJson;

void main() {
  setUp(() async => Lokalise.initMock());

  for (final balance in ['0.00', '0.000000000000000001', null]) {
    testWidgets('zero balance notice for raw balance $balance', (tester) async {
      final json = feeOverviewJson();
      json['msx'] = {
        ...json['msx'] as Map<String, dynamic>,
        'available': balance,
      };
      final overview = MSXFeeDeductionOverview.fromJson(json);
      var buyCount = 0;
      bool? result = true;
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Builder(builder: (context) {
            return TextButton(
              onPressed: () async {
                result = await MSXFeeDeductionInfoSheet.show(
                  context,
                  requestedEnabled: true,
                  overview: overview,
                  displayName: 'SOL/USDT',
                  onBuyMsx: () => buyCount++,
                );
              },
              child: const Text('Open'),
            );
          }),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final notice = find.text(
        'Your MSX balance is 0. Buy MSX on spot to get fee discounts.',
      );
      if (balance == '0.00') {
        expect(notice, findsOneWidget);
        await tester.tap(notice);
        await tester.pumpAndSettle();
        expect(notice, findsNothing);
        expect(find.text('Confirm'), findsNothing);
        expect(result, isNull);
        expect(buyCount, 1);
      } else {
        expect(notice, findsNothing);
        expect(buyCount, 0);
      }
    });
  }

  final translations = {
    const Locale('zh', 'CN'): [
      '买单',
      '卖单',
      '可用MSX',
      'SOL/USDT费率信息',
      'Maker（挂单）',
      'Taker（吃单）',
      '确认',
      '手续费抵扣25%'
    ],
    const Locale('zh', 'TW'): [
      '買單',
      '賣單',
      '可用MSX',
      'SOL/USDT費率資訊',
      'Maker（掛單）',
      'Taker（吃單）',
      '確認',
      '手續費抵扣25%'
    ],
    const Locale('en'): [
      'Buy Order',
      'Sell Order',
      'Available MSX',
      'SOL/USDT Rate Information',
      'Maker',
      'Taker',
      'Confirm',
      'Fee discount 25%'
    ],
    const Locale('ja'): [
      '買い注文',
      '売り注文',
      '利用可能なMSX',
      'SOL/USDTの手数料率情報',
      'メイカー',
      'テイカー',
      '選択完了',
      '手数料25%割引'
    ],
    const Locale('ko'): [
      '매수 주문',
      '매도 주문',
      '사용 가능한 MSX',
      'SOL/USDT 수수료율 정보',
      '메이커',
      '테이커',
      '확인하다',
      '수수료 25% 할인'
    ],
  };

  // 四条产品线逐语言打开真实弹框，校验所有静态文案和确认返回值，不依赖在线翻译。
  for (final entry in translations.entries) {
    for (final product in [
      'CRYPTO_SPOT',
      'RWA_SPOT',
      'CRYPTO_FUTURES',
      'RWA_FUTURES'
    ]) {
      testWidgets('${entry.key} $product localizes every sheet label',
          (tester) async {
        final words = entry.value;
        final overview = MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product));
        bool? result;
        await tester.pumpWidget(MaterialApp(
          locale: entry.key,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                        onPressed: () async {
                          result = await MSXFeeDeductionInfoSheet.show(context,
                              requestedEnabled: true,
                              overview: overview,
                              displayName: 'SOL/USDT');
                        },
                        child: const Text('open'),
                      ))),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.text(words[2]), findsOneWidget);
        expect(find.text(words[3]), findsOneWidget);
        expect(find.text(words[6]), findsOneWidget);
        expect(find.text(words[7]), findsOneWidget);
        expect(tester.getTopLeft(find.text(words[7])).dy,
            lessThan(tester.getTopLeft(find.text(words[2])).dy));
        expect(find.text('128.56 MSX'), findsOneWidget);
        final futures = product.endsWith('FUTURES');
        for (final index in futures ? [4, 5] : [0, 1]) {
          expect(find.text(words[index]), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(words[6]));
        await tester.pumpAndSettle();
        expect(result, true);
      });
    }
  }
}
