import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_spot_selected_order_type_dialog.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  // 从面板真实下拉入口打开弹窗并选择，保留类型更新及输入框监听的先后顺序。
  Future<void> selectType(WidgetTester tester, SpotTradePanelFixture panel,
      MSXSpotDoOrderModel current, MSXSpotDoOrderModel next) async {
    final currentLabel =
        current.getTypeName(tester.element(find.byKey(panel.key)));
    final entry = find.text(currentLabel).first;
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    final dialog = find.byType(MSXSpotSelectOrderTypeDialog);
    expect(dialog, findsOneWidget);
    final nextLabel = next.getTypeName(tester.element(dialog));
    await tester
        .tap(find.descendant(of: dialog, matching: find.text(nextLabel)));
    await tester.pumpAndSettle();
  }

  for (final product in MSXSpotProduct.values) {
    for (final price in ['', '200']) {
      testWidgets('${product.name} 限价=$price 切市价立即重算可买，来回切换不保留旧值',
          (tester) async {
        final panel = SpotTradePanelFixture();
        await panel.mount(tester, product: product);
        await panel.enter(tester, panel.state.controllerPrice, '200');
        if (price.isEmpty) {
          await panel.enter(tester, panel.state.controllerPrice, '');
        }
        expect(Decimal.parse(panel.state.canBuy!),
            Decimal.fromInt(price.isEmpty ? 0 : 5));

        await selectType(tester, panel, MSXSpotDoOrderModel.limit,
            MSXSpotDoOrderModel.market);
        // 余额 1000、最新价 100；市价无需等待价格、余额或行情再次刷新。
        expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(10));
        expect(
            find.textContaining(RegExp(r'^10(?:\.0+)? BTC$')), findsOneWidget);
        expect(panel.state.controllerPrice.text, price);

        await selectType(tester, panel, MSXSpotDoOrderModel.market,
            MSXSpotDoOrderModel.limit);
        // 沿用既有交互：切回限价自动填最新价，再编辑到 200 时可买变为 5。
        expect(panel.state.controllerPrice.text, '100');
        expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(10));
        await panel.enter(tester, panel.state.controllerPrice, '200');
        expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(5));
        await selectType(tester, panel, MSXSpotDoOrderModel.limit,
            MSXSpotDoOrderModel.market);
        expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(10));
        expect(panel.repository.orders, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('${product.name} 外部订单类型通知也立即重算可买', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester, product: product);
      await panel.enter(tester, panel.state.controllerPrice, '200');
      expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(5));
      panel.orderType.changeOrderType(MSXSpotDoOrderModel.market);
      await tester.pumpAndSettle();
      expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(10));
      panel.orderType.changeOrderType(MSXSpotDoOrderModel.limit);
      await tester.pumpAndSettle();
      expect(Decimal.parse(panel.state.canBuy!), Decimal.fromInt(5));
      expect(panel.repository.orders, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
