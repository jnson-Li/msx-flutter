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

  // 空值和零值在对应字段下方显示同一错误；确认不弹 Toast，也不能提交。
  for (final product in MSXSpotProduct.values) {
    for (final values in [
      ['0', '1'],
      ['341.42', '0'],
      ['0.00', '1'],
      ['341.42', '0.00000000'],
      ['0', '0'],
      ['', '1'],
      ['341.42', ''],
      ['', ''],
      ['0', ''],
      ['', '0'],
    ]) {
      testWidgets('${product.name} validates empty or zero input inline before confirmation: $values', (tester) async {
        final submissions = <Map<String, String?>>[];
        await _pumpDialog(tester, product: product, submissions: submissions);
        await tester.enterText(find.byType(TextField).at(0), values[0]);
        await tester.enterText(find.byType(TextField).at(1), values[1]);
        await tester.pump();

        expect(find.text('价格必须大于0'),
            values[0].isEmpty || values[0].startsWith('0') ? findsOneWidget : findsNothing);
        expect(find.text('数量必须大于0'),
            values[1].isEmpty || values[1].startsWith('0') ? findsOneWidget : findsNothing);
        if (values[0].isEmpty || values[0].startsWith('0')) {
          expect(find.descendant(
            of: find.byKey(const ValueKey('modify-order-price-error')),
            matching: find.text('价格必须大于0')), findsOneWidget);
        }
        if (values[1].isEmpty || values[1].startsWith('0')) {
          expect(find.descendant(
            of: find.byKey(const ValueKey('modify-order-quantity-error')),
            matching: find.text('数量必须大于0')), findsOneWidget);
        }
        await tester.tap(find.text('确认'));
        await tester.pump();

        expect(submissions, isEmpty);
        expect(find.text('数量不能为0，请输入有效数量'), findsNothing);
        expect(find.byType(MSXModifyOrderDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final product in MSXSpotProduct.values) {
    for (final values in [
      ['341.42', '1'],
      ['0.00000001', '0.00000001'],
    ]) {
      testWidgets('${product.name} submits nonzero values unchanged: $values',
          (tester) async {
        final submissions = <Map<String, String?>>[];
        await _pumpDialog(tester, product: product, submissions: submissions);
        await tester.enterText(find.byType(TextField).at(0), values[0]);
        await tester.enterText(find.byType(TextField).at(1), values[1]);
        await tester.tap(find.text('确认'));
        await tester.pump();

        expect(submissions, [
          {'orderId': 'test-order', 'price': values[0], 'quantity': values[1]},
        ]);
        expect(find.text('数量不能为0，请输入有效数量'), findsNothing);
        expect(find.text('价格必须大于0'), findsNothing);
        expect(find.text('数量必须大于0'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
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
    await tester.pump();
    expect(find.text('价格必须大于0'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();

    expect(submissions, isEmpty);
    expect(find.text('数量不能为0，请输入有效数量'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), '341,42');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsNothing);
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
    await tester.enterText(find.byType(TextField).at(0), '0');
    await tester.enterText(find.byType(TextField).at(1), '0');
    await tester.pump();
    expect(find.text('Price must be greater than 0'), findsOneWidget);
    expect(find.text('Quantity must be greater than 0'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pump();

    expect(submissions, isEmpty);
    expect(find.text('Quantity cannot be 0. Please enter a valid quantity.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary spot requires both inputs to be corrected before submit',
      (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester,
        product: MSXSpotProduct.spot, submissions: submissions);
    await tester.enterText(find.byType(TextField).at(0), '0');
    await tester.enterText(find.byType(TextField).at(1), '');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsOneWidget);
    expect(find.text('数量必须大于0'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, isEmpty);

    await tester.enterText(find.byType(TextField).at(0), '341.42');
    await tester.enterText(find.byType(TextField).at(1), '1');
    await tester.pump();
    await tester.tap(find.text('确认'));
    await tester.pump();

    expect(submissions, [
      {'orderId': 'test-order', 'price': '341.42', 'quantity': '1'},
    ]);
    expect(find.text('数量不能为0，请输入有效数量'), findsNothing);
    expect(find.text('价格必须大于0'), findsNothing);
    expect(find.text('数量必须大于0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // 保留输入值便于从 0 继续输入合法小数；修正一个字段不能解除另一个字段的拦截。
  testWidgets('each error clears independently and a positive decimal can submit',
      (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester, submissions: submissions);
    await tester.enterText(find.byType(TextField).at(0), '0');
    await tester.enterText(find.byType(TextField).at(1), '0');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField).at(0)).controller?.text, '0');
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller?.text, '0');

    await tester.enterText(find.byType(TextField).at(0), '0.1');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsNothing);
    expect(find.text('数量必须大于0'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, isEmpty);

    await tester.enterText(find.byType(TextField).at(1), '0.00000001');
    await tester.pump();
    expect(find.text('数量必须大于0'), findsNothing);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, [
      {'orderId': 'test-order', 'price': '0.1', 'quantity': '0.00000001'},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clearing an input keeps its error until a positive value is entered',
      (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester, submissions: submissions);
    await tester.enterText(find.byType(TextField).at(0), '0');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, isEmpty);
    await tester.enterText(find.byType(TextField).at(0), '0.00');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '0.1');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsNothing);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, [
      {'orderId': 'test-order', 'price': '0.1', 'quantity': '1'},
    ]);
  });

  testWidgets('zero initial values are validated before any editing', (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester, submissions: submissions, initialPrice: '0', initialAmount: '0');
    expect(find.text('价格必须大于0'), findsOneWidget);
    expect(find.text('数量必须大于0'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, isEmpty);
  });

  // 初始回填缺失也必须校验；只补齐价格不能解除数量为空的拦截。
  testWidgets('empty initial values require both fields to be corrected', (tester) async {
    final submissions = <Map<String, String?>>[];
    await _pumpDialog(tester, submissions: submissions, initialPrice: '', initialAmount: '');
    expect(find.text('价格必须大于0'), findsOneWidget);
    expect(find.text('数量必须大于0'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '341.42');
    await tester.pump();
    expect(find.text('价格必须大于0'), findsNothing);
    expect(find.text('数量必须大于0'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, isEmpty);

    await tester.enterText(find.byType(TextField).at(1), '1');
    await tester.pump();
    expect(find.text('数量必须大于0'), findsNothing);
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(submissions, [
      {'orderId': 'test-order', 'price': '341.42', 'quantity': '1'},
    ]);
  });
}

// 当前交易对直接使用传入行情，不开启 WebSocket；回调只收集参数，不访问改单接口。
Future<void> _pumpDialog(
  WidgetTester tester, {
  MSXSpotProduct product = MSXSpotProduct.rwa,
  Locale locale = const Locale('zh', 'CN'),
  String initialPrice = '341.42',
  String initialAmount = '1',
  required List<Map<String, String?>> submissions,
}) async {
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    // 保留全局 Overlay，以验证零值校验不再通过 Toast 展示。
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
            initPrice: initialPrice,
            initAmount: initialAmount,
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
