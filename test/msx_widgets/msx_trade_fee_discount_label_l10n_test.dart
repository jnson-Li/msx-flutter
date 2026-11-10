import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

import '../msx_fee_deduction/msx_fee_deduction_controller_test.dart'
    show FakeFeeSource, feeTarget;
import '../msx_fee_deduction/msx_fee_deduction_model_test.dart'
    show feeOverviewJson;

void main() {
  setUp(() async => Lokalise.initMock());

  // 挂载实际抵扣开关，分别校验标题、折扣徽标和无障碍标签的最终文案。
  final translations = {
    const Locale('en'): ['Fee Discount', '25% off'],
    const Locale('zh', 'CN'): ['手续费折扣', '25% 折扣'],
    const Locale('zh', 'TW'): ['手續費折扣', '25% 折扣'],
    const Locale('ja'): ['手数料 OFF', '25% off'],
    const Locale('ko'): ['수수료 할인', '25% off'],
    const Locale('es'): ['Descuento de comisión', '25% off'],
    const Locale('tr'): ['Komisyon İndirimi', '%25 off'],
    const Locale('id'): ['Diskon Komisi', '25% off'],
    const Locale('vi'): ['Giảm phí giao dịch', '25% off'],
    const Locale('ms'): ['Diskaun Komisen', '25% off'],
    const Locale('th'): ['ส่วนลดค่าธรรมเนียม', '25% off'],
  };
  for (final entry in translations.entries) {
    testWidgets('平台币抵扣开关 ${entry.key} 使用指定折扣文案', (tester) async {
      final controller = MSXFeeDeductionController(
        source: FakeFeeSource(),
        accountIdentity: () => 'fixture-account',
      );
      addTearDown(controller.dispose);
      await controller.load(feeTarget);
      await tester.pumpWidget(MaterialApp(
        locale: entry.key,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: MSXTradeFeeDeduction(controller: controller)),
      ));
      await tester.pumpAndSettle();
      expect(find.text(entry.value[0]), findsOneWidget);
      expect(find.text(entry.value[1]), findsOneWidget);
      expect(
        find.byWidgetPredicate((widget) =>
            widget is Semantics &&
            widget.properties.label == '${entry.value[0]} ${entry.value[1]}'),
        findsOneWidget,
      );
      expect(tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
          isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in [const Locale('zh', 'CN'), const Locale('zh', 'TW')]) {
    testWidgets('中文折扣徽标保留服务端动态百分比 $locale', (tester) async {
      final source = FakeFeeSource()
        ..read = (_) async => MSXFeeDeductionOverview.fromJson(
              feeOverviewJson()..['discountRatio'] = '0.125',
            );
      final controller = MSXFeeDeductionController(
        source: source,
        accountIdentity: () => 'fixture-account',
      );
      addTearDown(controller.dispose);
      await controller.load(feeTarget);
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: MSXTradeFeeDeduction(controller: controller)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('12.5% 折扣'), findsOneWidget);
      expect(find.text('25% 折扣'), findsNothing);
      expect(find.text('12.5% off'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
