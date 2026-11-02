import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

import '../msx_fee_deduction/msx_fee_deduction_controller_test.dart'
    show FakeFeeSource;
import '../msx_fee_deduction/msx_fee_deduction_model_test.dart'
    show feeOverviewJson;

Widget _host(MSXFeeDeductionController controller) => MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: Column(children: [
          MSXTradeFeeDeduction(controller: controller),
          MSXTradeFeeDeduction(controller: controller),
        ]),
      ),
    );

void main() {
  setUp(() async => Lokalise.initMock());

  // 四类交易共用关闭直提逻辑：等待受理期间保留旧状态并锁住所有共享入口。
  for (final product in [
    'CRYPTO_SPOT',
    'RWA_SPOT',
    'CRYPTO_FUTURES',
    'RWA_FUTURES',
  ]) {
    testWidgets('$product disables without a sheet and waits for acceptance',
        (tester) async {
      final source = FakeFeeSource();
      source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product, enabled: true, version: '7'),
          );
      final response = Completer<MSXFeePreferenceResult>();
      source.write = (_) => response.future;
      final controller = MSXFeeDeductionController(
          source: source, accountIdentity: () => 'account-a');
      addTearDown(controller.dispose);
      await controller.load(MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product));
      await tester.pumpWidget(_host(controller));
      await tester.pumpAndSettle();
      final switches = find.byType(CupertinoSwitch);
      final staleToggle =
          tester.widget<CupertinoSwitch>(switches.last).onChanged!;

      await tester.tap(switches.first);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('确认'), findsNothing);
      expect(source.bodies, [
        {'productLine': product, 'enabled': false, 'expectedVersion': '7'},
      ]);
      expect(controller.saving, true);
      expect(controller.overview!.enabled, true);
      for (final toggle in tester.widgetList<CupertinoSwitch>(switches)) {
        expect(toggle.value, true);
        expect(toggle.onChanged, isNull);
      }
      // 同一帧残留的另一个入口回调也不能重复提交或弹出费率框。
      staleToggle(false);
      await tester.pumpAndSettle();
      expect(source.keys, hasLength(1));
      expect(find.byType(BottomSheet), findsNothing);

      response.complete(MSXFeePreferenceResult.fromJson({
        'status': 'ACCEPTED',
        'productLine': product,
        'enabled': false,
        'version': '8',
      }));
      await tester.pumpAndSettle();
      expect(controller.saving, false);
      expect(controller.overview!.enabled, false);
      expect(controller.overview!.version, '8');
      for (final toggle in tester.widgetList<CupertinoSwitch>(switches)) {
        expect(toggle.value, false);
        expect(toggle.onChanged, isNotNull);
      }

      // 关闭成功后重新开启仍必须确认；取消预览不会发出第二次请求。
      await tester.tap(switches.first);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);
      expect(source.keys, hasLength(1));
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(source.keys, hasLength(1));
      expect(controller.overview!.enabled, false);
      expect(tester.takeException(), isNull);
    });

    // 直接保存同样受账号隔离保护，切换账号后不能让旧响应关闭新账号开关。
    testWidgets('$product ignores a late disable result after account change',
        (tester) async {
      var account = 'account-a';
      final source = FakeFeeSource();
      source.read = (_) async => MSXFeeDeductionOverview.fromJson(
            feeOverviewJson(productLine: product, enabled: true),
          );
      final response = Completer<MSXFeePreferenceResult>();
      source.write = (_) => response.future;
      final controller = MSXFeeDeductionController(
          source: source, accountIdentity: () => account);
      addTearDown(controller.dispose);
      final target = MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product);
      await controller.load(target);
      await tester.pumpWidget(_host(controller));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();
      expect(source.keys, hasLength(1));
      expect(controller.saving, true);
      expect(find.byType(BottomSheet), findsNothing);

      account = 'account-b';
      await controller.load(target);
      await tester.pumpAndSettle();
      response.complete(MSXFeePreferenceResult.fromJson({
        'status': 'ACCEPTED',
        'productLine': product,
        'enabled': false,
        'version': '1',
      }));
      await tester.pumpAndSettle();
      expect(controller.currentAccount, true);
      expect(controller.overview!.enabled, true);
      expect(controller.overview!.version, '0');
      expect(controller.saving, false);
      for (final toggle
          in tester.widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))) {
        expect(toggle.value, true);
        expect(toggle.onChanged, isNotNull);
      }
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
