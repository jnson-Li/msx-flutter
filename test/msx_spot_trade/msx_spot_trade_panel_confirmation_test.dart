import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_confirmation_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  Future<void> open(WidgetTester tester, SpotTradePanelFixture panel) async {
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1');
    expect(panel.state.canOnclick(), isTrue);
    panel.state.showSurePopup(true);
    await tester.pumpAndSettle();
    expect(find.byType(MSXOrderConfirmationDialog), findsOneWidget);
    expect(panel.repository.orders, isEmpty);
    expect(EasyLoading.isShow, isFalse);
  }

  Future<void> confirm(WidgetTester tester) async {
    final dialog = find.byType(MSXOrderConfirmationDialog);
    final text = Lt.of(tester.element(dialog)).jc_sure;
    await tester.tap(find.descendant(of: dialog, matching: find.text(text)));
    await tester.pumpAndSettle();
  }

  testWidgets('确认弹窗取消不下单，确认后仅提交一次且沿用展示参数', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await open(tester, panel);
    final dialog = tester.widget<MSXOrderConfirmationDialog>(
        find.byType(MSXOrderConfirmationDialog));
    expect(dialog.price, '100');
    expect(dialog.amount, '1');
    expect(dialog.volume, '100');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MSXOrderConfirmationDialog), findsNothing);
    expect(panel.repository.orders, isEmpty);
    expect(panel.state.controllerAmount.text, '1');
    panel.state.showSurePopup(true);
    await tester.pumpAndSettle();
    await confirm(tester);
    expect(panel.repository.orders, hasLength(1));
    expect(panel.repository.orders.single['price'], '100');
    expect(panel.repository.orders.single['quantity'], '1');
    expect(find.byType(MSXOrderConfirmationDialog), findsNothing);
  });

  testWidgets('实际确认弹窗期间休市，点击确认不提交并显示休市原因', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester,
        product: MSXSpotProduct.rwa, type: MSXSpotDoOrderModel.market);
    await panel.enter(tester, panel.state.controllerAmount, '100');
    panel.state.showSurePopup(true);
    await tester.pumpAndSettle();
    expect(find.byType(MSXOrderConfirmationDialog), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
    panel.allowsOrder = false;
    await confirm(tester);
    expect(panel.repository.orders, isEmpty);
    expect(panel.rejections, 1);
    expect(find.textContaining('休市'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('确认弹窗对应 A 币对，切到 B 后不能把旧确认当成 B 订单', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await open(tester, panel);
    await panel.switchSymbol(tester);
    panel.state.controllerPrice.text = '200';
    panel.state.controllerAmount.text = '2';
    await tester.pump();
    await confirm(tester);
    expect(panel.repository.orders, isEmpty);
    expect(panel.state.controllerPrice.text, '200');
    expect(panel.state.controllerAmount.text, '2');
  });

  testWidgets('确认弹窗期间移除面板，确认结果不再触发请求', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await open(tester, panel);
    await panel.removePanel(tester);
    await confirm(tester);
    expect(panel.repository.orders, isEmpty);
    expect(panel.completions, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('确认期间 A→B→A 仍拒绝旧确认，不能仅比较当前 symbol', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    final originalConfig = panel.config;
    await open(tester, panel);
    await panel.switchSymbol(tester);
    panel.config = originalConfig;
    await panel.rebuild(tester);
    panel.state.controllerPrice.text = '100';
    panel.state.controllerAmount.text = '2';
    await confirm(tester);
    expect(panel.repository.orders, isEmpty);
    expect(panel.state.controllerAmount.text, '2');
  });
}
