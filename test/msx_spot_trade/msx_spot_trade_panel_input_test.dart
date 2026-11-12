import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  for (final product in MSXSpotProduct.values) {
    testWidgets('${product.name} 实际价格和数量输入联动成交额且保留精度', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester, product: product);
      await panel.enter(tester, panel.state.controllerPrice, '100.25');
      await panel.enter(tester, panel.state.controllerAmount, '1.234');
      // 成交额精度是价格精度 + 数量精度，不提前按报价币两位舍入。
      expect(panel.state.controllerVol.text, '123.7085');
      expect(panel.state.canOnclick(), isTrue);
      expect(panel.repository.orders, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('${product.name} 成交额反算数量按步进向上对齐，保留输入金额', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester, product: product);
      await panel.enter(tester, panel.state.controllerPrice, '100');
      await panel.enter(tester, panel.state.controllerVol, '10.01');
      expect(panel.state.controllerAmount.text, '0.101');
      expect(panel.state.controllerVol.text, '10.01');
      expect(panel.state.canOnclick(), isTrue);
      expect(panel.state.controllerVol.text, '10.01');
      expect(panel.repository.orders, isEmpty);
    });
  }

  testWidgets('数量输入精度由真实输入框限制，不把多余位数提交', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1.23456');
    expect(panel.state.controllerAmount.text, '1.234');
    expect(panel.state.controllerVol.text, '123.4');
  });

  for (final sell in [0, 1]) {
    testWidgets('余额边界按${sell == 0 ? '报价币' : '基础币'}检查，超额不能提交', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester, sell: sell);
      await panel.enter(tester, panel.state.controllerPrice, '100');
      await panel.enter(tester, panel.state.controllerAmount, '10');
      expect(panel.state.canOnclick(), isTrue);
      await panel.enter(tester, panel.state.controllerAmount, '10.001');
      expect(panel.state.canOnclick(), isFalse);
      await tester.pumpAndSettle();
      expect(find.textContaining('余额不足'), findsWidgets);
      expect(panel.repository.orders, isEmpty);
    });
  }

  testWidgets('买卖和订单类型通知改变面板状态，清空通知重置全部输入', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1');
    panel.side.changeSide('SELL');
    panel.orderType.changeOrderType(MSXSpotDoOrderModel.market);
    await tester.pump();
    final button =
        tester.widget<MSXTradeSubmitButton>(find.byType(MSXTradeSubmitButton));
    expect(button.state, 1);
    expect(panel.state.state, 1);
    panel.clear.clearInput();
    await tester.pump();
    expect(panel.state.controllerPrice.text, isEmpty);
    expect(panel.state.controllerAmount.text, isEmpty);
    expect(panel.state.controllerVol.text, isEmpty);
    expect(panel.state.controllerAmplitude.text, isEmpty);
    expect(panel.repository.orders, isEmpty);
  });

  testWidgets('盘口点击只回填当前交易对，其他交易对不覆盖手动输入', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '99');
    panel.depth.setLastPrice('200', 'eth_usdt', false);
    await tester.pump();
    expect(panel.state.controllerPrice.text, '99');
    panel.depth.setLastPrice('100.25', 'btc_usdt', false);
    await tester.pump();
    expect(panel.state.controllerPrice.text, '100.25');
    panel.depth.setAmountValue('1.234', 'btc_usdt');
    await tester.pump();
    expect(panel.state.controllerAmount.text, '1.234');
    expect(panel.state.controllerVol.text, '123.7085');
  });

  testWidgets('未登录面板提供登录入口，不显示买入操作', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester, loggedIn: false);
    expect(find.text('登录'), findsWidgets);
    expect(panel.repository.orders, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('真实买卖切换清空旧数量并调整市价输入单位', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester, type: MSXSpotDoOrderModel.market);
    await panel.enter(tester, panel.state.controllerAmount, '100');
    await tester.ensureVisible(find.text('卖出'));
    await tester.tap(find.text('卖出'));
    await tester.pumpAndSettle();
    expect(panel.sideChanges, [1]);
    expect(panel.state.state, 1);
    expect(panel.state.amountIndex, 0);
    expect(panel.state.controllerAmount.text, isEmpty);
    await panel.enter(tester, panel.state.controllerAmount, '1');
    await tester.ensureVisible(find.text('买入'));
    await tester.tap(find.text('买入'));
    await tester.pumpAndSettle();
    expect(panel.sideChanges, [1, 0]);
    expect(panel.state.state, 0);
    expect(panel.state.amountIndex, 1);
    expect(panel.state.controllerAmount.text, isEmpty);
    expect(panel.repository.orders, isEmpty);
  });
}
