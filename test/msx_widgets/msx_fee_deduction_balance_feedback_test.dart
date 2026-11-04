import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

import '../msx_fee_deduction/msx_fee_deduction_controller_test.dart'
    show FakeFeeSource;
import '../msx_fee_deduction/msx_fee_deduction_model_test.dart'
    show feeOverviewJson;

void main() {
  setUp(() async => Lokalise.initMock());

  // 展示规范化不改变原始接口字符串；大额和极小数均不得经过浮点或提前舍入。
  for (final entry in <String?, String>{
    '0': '0',
    '0.00000000': '0',
    '-0.0000': '0',
    '2.00020000': '2.0002',
    '2.00000000': '2',
    '0.00000000000000000001': '0.00000000000000000001',
    '9007199254740993.00020000': '9007199254740993.0002',
    '-2.00020000': '-2.0002',
    null: '--',
    '': '--',
    'invalid': '--',
  }.entries) {
    test('available display preserves precision for ${entry.key}', () {
      final json = feeOverviewJson();
      json['msx'] = {...json['msx'] as Map, 'available': entry.key};
      final overview = MSXFeeDeductionOverview.fromJson(json);
      expect(overview.availableDisplay, entry.value);
      if (entry.value != '--') expect(overview.available, entry.key);
    });
  }

  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES'
  ]) {
    testWidgets('$product trims balance and reports accepted enable/disable',
        (tester) async {
      final source = FakeFeeSource();
      var balance = '2.00020000';
      source.read = (_) async {
        final json = feeOverviewJson(productLine: product);
        (json['msx'] as Map)['available'] = balance;
        return MSXFeeDeductionOverview.fromJson(json);
      };
      var response = Completer<MSXFeePreferenceResult>();
      source.write = (_) => response.future;
      final controller = MSXFeeDeductionController(
          source: source, accountIdentity: () => 'account-a');
      addTearDown(controller.dispose);
      await controller.load(MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product));
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        // 全局Toast从业务Navigator向上找Overlay，测试与应用一致放在外层路由中。
        home: Navigator(
          key: Global.navigatorKey,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) =>
                  Scaffold(body: MSXTradeFeeDeduction(controller: controller))),
        ),
      ));
      await tester.pumpAndSettle();

      // 取消预览不是关闭抵扣，不发送保存请求，也不能显示关闭成功提示。
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();
      expect(find.text('2.0002 MSX'), findsOneWidget);
      expect(find.text('2.00020000 MSX'), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(source.bodies, isEmpty);
      expect(find.text('MSX手续费抵扣已关闭'), findsNothing);
      balance = '0.00000000';
      await controller.load(MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product));

      await tester.pumpAndSettle();

      // 提示只在服务端受理后出现；开启和关闭必须分别匹配本次目标状态。
      for (final enabled in [true, false]) {
        response = Completer<MSXFeePreferenceResult>();
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        if (enabled) {
          expect(find.text('0 MSX'), findsOneWidget);
          expect(find.text('0.00000000 MSX'), findsNothing);
          await tester.tap(find.text('确认'));
          await tester.pumpAndSettle();
        }
        final message = enabled ? 'MSX手续费抵扣已开启' : 'MSX手续费抵扣已关闭';
        expect(find.text(message), findsNothing);
        response.complete(MSXFeePreferenceResult.fromJson({
          'productLine': product,
          'enabled': enabled,
          'version': enabled ? '1' : '2',
          'status': 'ACCEPTED',
        }));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        expect(controller.overview!.enabled, enabled);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
