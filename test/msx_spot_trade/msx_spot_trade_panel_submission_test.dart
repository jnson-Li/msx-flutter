import 'dart:async';

import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  for (final product in MSXSpotProduct.values) {
    for (final type in MSXSpotDoOrderModel.values) {
      for (final sell in [0, 1]) {
        testWidgets('${product.name} ${type.name} side=$sell 真实面板提交参数',
            (tester) async {
          final panel = SpotTradePanelFixture();
          await panel.mount(tester, product: product, type: type, sell: sell);
          // RWA 各订单类型及买卖方向均启用认证，普通现货保持原有行为。
          final submit = tester.widget<MSXTradeSubmitButton>(
              find.byType(MSXTradeSubmitButton));
          expect(submit.requiresKycBenefit, product == MSXSpotProduct.rwa);
          final priced = type == MSXSpotDoOrderModel.limit ||
              type == MSXSpotDoOrderModel.profitLoss;
          if (!priced) await panel.selectAmountUnit(tester, 0);
          if (priced) {
            await panel.enter(tester, panel.state.controllerPrice, '100.25');
          }
          await panel.enter(tester, panel.state.controllerAmount, '1.234');
          if (type == MSXSpotDoOrderModel.profitLoss) {
            panel.state.controllerTrigger.text = '99.5';
          }
          if (type == MSXSpotDoOrderModel.tracking) {
            panel.state.controllerAmplitude.text = '0.5';
          }
          expect(panel.state.canOnclick(), isTrue);
          // 从挂载后的真实 State 进入最终提交，Repository 仅捕获边界参数。
          panel.state.doOrder();
          await tester.pumpAndSettle();
          expect(panel.repository.orders, [
            {
              'symbol': 'btc_usdt',
              'bizType': MSXBizType.spot,
              'side': sell,
              'type': type,
              'price': priced ? '100.25' : null,
              'quantity': priced || sell == 1 ? '1.234' : null,
              'quoteQty': !priced && sell == 0 ? '123.40000' : null,
              'triggerPrice':
                  type == MSXSpotDoOrderModel.profitLoss ? '99.5' : null,
              'activePrice': null,
              'turnRate': type == MSXSpotDoOrderModel.tracking ? '0.5' : null,
              'priceDiff': null,
            }
          ]);
          // 空响应不能伪造成功，也不能清空用户输入。
          expect(panel.completions, 0);
          expect(panel.state.controllerAmount.text, '1.234');
          expect(EasyLoading.isShow, isFalse);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final sell in [0, 1]) {
    testWidgets('市价按成交额提交 side=$sell，不把成交额误作数量', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester, type: MSXSpotDoOrderModel.market, sell: sell);
      expect(panel.state.amountIndex, 1);
      await panel.enter(tester, panel.state.controllerAmount, '123.45');
      expect(panel.state.canOnclick(), isTrue);
      panel.state.doOrder();
      await tester.pumpAndSettle();
      final order = panel.repository.orders.single;
      expect(order['price'], isNull);
      expect(order['quantity'], sell == 0 ? isNull : '1.234');
      expect(order['quoteQty'], sell == 0 ? '123.45' : isNull);
    });
  }

  testWidgets('请求在途按钮 loading 且最终提交防重，结束后可再次提交', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1');
    final pending = Completer<dynamic>();
    panel.repository.response = () => pending.future;
    panel.state.doOrder();
    await tester.pump();
    panel.state.doOrder();
    final button =
        tester.widget<MSXTradeSubmitButton>(find.byType(MSXTradeSubmitButton));
    expect(button.isSubmitting, isTrue);
    expect(panel.repository.orders, hasLength(1));
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(EasyLoading.isShow, isFalse);
    panel.repository.response = null;
    panel.state.doOrder();
    await tester.pumpAndSettle();
    expect(panel.repository.orders, hasLength(2));
  });

  testWidgets('确认期间变为休市，最终提交再次校验并保留输入', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester,
        product: MSXSpotProduct.rwa, type: MSXSpotDoOrderModel.market);
    await panel.enter(tester, panel.state.controllerAmount, '1');
    expect(panel.state.canOnclick(), isTrue);
    panel.allowsOrder = false;
    panel.state.doOrder();
    await tester.pump();
    expect(panel.rejections, 1);
    expect(find.textContaining('休市'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));
    expect(panel.repository.orders, isEmpty);
    expect(panel.state.controllerAmount.text, '1');
    expect(EasyLoading.isShow, isFalse);
  });

  for (final changedAccount in [false, true]) {
    testWidgets('请求期间${changedAccount ? '切换账户' : '退出登录'}，晚到成功不清空原输入或回调',
        (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester);
      await panel.enter(tester, panel.state.controllerPrice, '100');
      await panel.enter(tester, panel.state.controllerAmount, '1');
      final pending = Completer<dynamic>();
      panel.repository.response = () => pending.future;
      panel.state.doOrder();
      await tester.pump();
      MSXUserInfoCase().setUserInfoCase = changedAccount
          ? MSXUserInfoModel(token: 'another-fixture-session')
          : null;
      pending.complete(true);
      await tester.pumpAndSettle();
      expect(panel.completions, 0);
      expect(panel.state.controllerAmount.text, '1');
      expect(EasyLoading.isShow, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('页面销毁释放 loading，晚到成功不更新 State 或调用完成回调', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1');
    final pending = Completer<dynamic>();
    panel.repository.response = () => pending.future;
    panel.state.doOrder();
    await tester.pump();
    await panel.removePanel(tester);
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(panel.completions, 0);
    expect(EasyLoading.isShow, isFalse);
    expect(panel.repository.orders, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
