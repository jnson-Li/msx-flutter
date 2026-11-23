import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_modify_asset_cost_dialog.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    // 弹窗只校验输入，屏蔽全局初始化可能触发的网络和原生插件调用。
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() => MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked);

  testWidgets('保存成本价期间显示新版 Logo，完成后关闭弹窗', (tester) async {
    final pending = Completer<void>();
    final submissions = <String>[];
    await _pumpDialog(tester, submissions: submissions, pending: pending);
    await tester.tap(find.byKey(const ValueKey('asset-cost-confirm')));
    await tester.pump();
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(submissions, ['338.30']);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    expect(find.byType(MSXModifyAssetCostDialog), findsNothing);
  });

  // 超限输入原样保留，提示请输入有效价格；确认不能调用保存接口。
  for (final price in ['123456789', '123456789.12', '338.305', '1.230']) {
    testWidgets('超限成本价 $price 提示请输入有效价格且不提交', (tester) async {
      final submissions = <String>[];
      await _pumpDialog(tester, submissions: submissions);
      await tester.enterText(find.byType(TextField), price);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('asset-cost-confirm')));
      await tester.pump();

      expect(find.text('请输入有效价格'), findsOneWidget);
      expect(find.byType(MSXModifyAssetCostDialog), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
          price);
      expect(submissions, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('修正超限输入后按八位整数和币对精度边界提交原值', (tester) async {
    final submissions = <String>[];
    await _pumpDialog(tester, submissions: submissions);
    await tester.enterText(find.byType(TextField), '999999999.999');
    await tester.pump();
    expect(find.text('请输入有效价格'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '99999999.99');
    await tester.pump();
    expect(find.text('请输入有效价格'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('asset-cost-confirm')));
    await tester.pumpAndSettle();
    expect(submissions, ['99999999.99']);
    expect(find.byType(MSXModifyAssetCostDialog), findsNothing);
  });

  testWidgets('价格精度为三位时允许 AAPL 成本价三位小数', (tester) async {
    final submissions = <String>[];
    await _pumpDialog(tester, submissions: submissions, precision: 3);
    await tester.enterText(find.byType(TextField), '338.305');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('asset-cost-confirm')));
    await tester.pumpAndSettle();
    expect(submissions, ['338.305']);
  });

  testWidgets('初始回填超过精度也显示错误，不能直接提交', (tester) async {
    final submissions = <String>[];
    await _pumpDialog(tester,
        submissions: submissions, initialPrice: '338.305');
    expect(find.text('请输入有效价格'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('asset-cost-confirm')));
    await tester.pump();
    expect(submissions, isEmpty);
  });

  testWidgets('配置缺失时不放行提交', (tester) async {
    final submissions = <String>[];
    await _pumpDialog(tester, submissions: submissions, precision: null);
    expect(find.text('请输入有效价格'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('asset-cost-confirm')));
    await tester.pump();
    expect(submissions, isEmpty);
  });

  testWidgets('错误使用当前语言的请输入有效价格文案', (tester) async {
    await _pumpDialog(tester, submissions: [], locale: const Locale('en'));
    await tester.enterText(find.byType(TextField), '123456789');
    await tester.pump();
    expect(find.text('Please enter a valid price'), findsOneWidget);
  });
}

// 使用实际底部弹窗验证确认回调与关闭行为，不连接成本价接口。
Future<void> _pumpDialog(
  WidgetTester tester, {
  required List<String> submissions,
  int? precision = 2,
  String initialPrice = '338.30',
  Completer<void>? pending,
  Locale locale = const Locale('zh', 'CN'),
}) async {
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: Builder(builder: (context) {
      return TextButton(
        onPressed: () => showModifyAssetCostDialog(
          context,
          initialPrice: initialPrice,
          pricePrecision: precision,
          onSubmit: (price) async {
            submissions.add(price);
            await pending?.future;
          },
        ),
        child: const Text('open'),
      );
    })),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}
