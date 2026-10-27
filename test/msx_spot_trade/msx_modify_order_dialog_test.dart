import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_modify_order_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  late MSXAppInfo? previousAppInfo;
  late bool previousNetworkBlocked;
  setUp(() async {
    Lokalise.initMock();
    Global.navigatorKey = GlobalKey<NavigatorState>();
    previousAppInfo = MSXAppInfoManager().appInfo;
    // 只验证输入和提交边界，用传输门禁隔离初始化时的配置请求及原生网络依赖。
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() {
    MSXAppInfoManager().appInfo = previousAppInfo;
    MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked;
  });

  // 直接操作共用改单弹窗；提交回调代表即将发起改单请求，零值必须在此之前拦截。
  for (final values in [
    ['0', '1'],
    ['341.42', '0'],
    ['0.00', '1'],
    ['341.42', '0.00000000'],
    ['0', '0'],
  ]) {
    testWidgets('RWA blocks zero price or quantity: $values', (tester) async {
      final submissions = <Map<String, String?>>[];
      await _pumpDialog(tester, submissions: submissions);
      await tester.enterText(find.byType(TextField).at(0), values[0]);
      await tester.enterText(find.byType(TextField).at(1), values[1]);
      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(submissions, isEmpty);
      expect(find.text('数量不能为0，请输入有效数量'), findsOneWidget);
      expect(find.byType(MSXModifyOrderDialog), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  }

  for (final values in [
    ['341.42', '1'],
    ['0.00000001', '0.00000001'],
  ]) {
    testWidgets('RWA submits nonzero values unchanged: $values',
        (tester) async {
      final submissions = <Map<String, String?>>[];
      await _pumpDialog(tester, submissions: submissions);
      await tester.enterText(find.byType(TextField).at(0), values[0]);
      await tester.enterText(find.byType(TextField).at(1), values[1]);
      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(submissions, [
        {'orderId': 'test-order', 'price': values[0], 'quantity': values[1]},
      ]);
      expect(find.text('数量不能为0，请输入有效数量'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('comma decimal zero is blocked and correction can be submitted',
      (tester) async {
    MSXAppInfoManager().appInfo = MSXAppInfo(
      decimalSeparator: ',',
      groupingSeparator: '.',
    );
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester, submissions: submissions);
    await tester.enterText(find.byType(TextField).at(0), '0,00');
    await tester.tap(find.text('确认'));
    await tester.pump();

    expect(submissions, isEmpty);
    expect(find.text('数量不能为0，请输入有效数量'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.enterText(find.byType(TextField).at(0), '341,42');
    await tester.tap(find.text('确认'));
    await tester.pump();

    expect(submissions, [
      {'orderId': 'test-order', 'price': '341,42', 'quantity': '1'},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero input uses the active locale for its error',
      (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester,
        locale: const Locale('en'), submissions: submissions);
    await tester.enterText(find.byType(TextField).at(1), '0');
    await tester.tap(find.text('Confirm'));
    await tester.pump();

    expect(submissions, isEmpty);
    expect(find.text('Quantity cannot be 0. Please enter a valid quantity.'),
        findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary spot keeps its existing submit behavior',
      (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester,
        product: MSXSpotProduct.spot, submissions: submissions);
    await tester.enterText(find.byType(TextField).at(0), '0');
    await tester.tap(find.text('确认'));
    await tester.pump();

    expect(submissions, [
      {'orderId': 'test-order', 'price': '0', 'quantity': '1'},
    ]);
    expect(find.text('数量不能为0，请输入有效数量'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

// 当前交易对直接使用传入行情，不开启 WebSocket；回调只收集参数，不访问改单接口。
Future<void> _pumpDialog(
  WidgetTester tester, {
  MSXSpotProduct product = MSXSpotProduct.rwa,
  Locale locale = const Locale('zh', 'CN'),
  required List<Map<String, String?>> submissions,
}) async {
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    // Toast 通过全局 Navigator 的 context 查找上层 Overlay，使用嵌套导航承载它。
    home: Navigator(
      key: Global.navigatorKey,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: MSXModifyOrderDialog(
            spotOrderInfo: MSXSpotOrderInfo(
              orderId: 'test-order',
              symbol: 'aapl_usdt',
              side: MSXSpotTradeSide.sell,
              type: MSXSpotDoOrderModel.limit,
            ),
            isCurrentMarket: true,
            initCurrentMarketPrice: '341.42',
            initPrice: '341.42',
            initAmount: '1',
            bizType: MSXBizType.spot,
            product: product,
            submitCallback: submissions.add,
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}
