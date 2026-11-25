import 'package:flutter/material.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  testWidgets('销毁面板移除外部监听，父页面继续通知不会访问已释放 State', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    expect(panel.side.hasSubscriptions, isTrue);
    await panel.removePanel(tester);
    for (final controller in <PanelListenerProbe>[
      panel.depth,
      panel.clear,
      panel.symbol,
      panel.assets,
      panel.side,
      panel.orderType
    ]) {
      expect(controller.hasSubscriptions, isFalse);
    }
    panel.depth.setLastPrice('101', 'btc_usdt', true);
    panel.clear.clearInput();
    panel.symbol.changeSymbol(null, 'eth_usdt', false);
    panel.assets.updateAsset({});
    panel.side.changeSide('SELL');
    panel.orderType.changeOrderType(MSXSpotDoOrderModel.market);
    panel.tickers.updateNewPrice('102');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(panel.repository.orders, isEmpty);
  });

  testWidgets('相同 State 更换方向 Controller 后解除旧监听，只响应新来源', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    final originalState = panel.state;
    final oldSide = panel.side;
    addTearDown(oldSide.dispose);
    panel.side = PanelSideController();
    await panel.rebuild(tester);
    expect(panel.state, same(originalState));
    expect(oldSide.hasSubscriptions, isFalse);
    oldSide.changeSide('SELL');
    await tester.pump();
    expect(panel.state.state, 0);
    panel.side.changeSide('SELL');
    await tester.pump();
    expect(panel.state.state, 1);
    expect(tester.takeException(), isNull);
  });

  for (final succeeds in [true, false]) {
    testWidgets('A 订单${succeeds ? '成功' : '失败'}晚于切换 B，不清空 B 输入或显示 A 反馈',
        (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester);
      await panel.enter(tester, panel.state.controllerPrice, '100');
      await panel.enter(tester, panel.state.controllerAmount, '1');
      final pending = Completer<dynamic>();
      panel.repository.response = () => pending.future;
      panel.state.doOrder();
      await tester.pump();
      final originalState = panel.state;
      // loading 按设计持续旋转，先推进配置重建帧，不等待在途请求结束。
      panel.config.symbol = 'eth_usdt';
      panel.revision.value++;
      await tester.pump();
      expect(panel.state, same(originalState));
      panel.state.controllerPrice.text = '200';
      panel.state.controllerAmount.text = '2';
      if (succeeds) {
        pending.complete(true);
      } else {
        pending.completeError(TimeoutException('fixture timeout'));
      }
      await tester.pumpAndSettle();
      expect(panel.state.controllerPrice.text, '200');
      expect(panel.state.controllerAmount.text, '2');
      expect(panel.completions, 0);
      expect(panel.unknownOutcomes, 0);
      expect(panel.repository.orders.single['symbol'], 'btc_usdt');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('切换交易对保留 State，并按新币对和新精度提交', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    final originalState = panel.state;
    await panel.switchSymbol(tester);
    expect(panel.state, same(originalState));
    await panel.enter(tester, panel.state.controllerPrice, '200.123');
    await panel.enter(tester, panel.state.controllerAmount, '1.23456');
    expect(panel.state.controllerAmount.text, '1.2345');
    expect(panel.state.canOnclick(), isTrue);
    panel.state.doOrder();
    await tester.pumpAndSettle();
    expect(panel.repository.orders.single['symbol'], 'eth_usdt');
    expect(panel.repository.orders.single['price'], '200.123');
    expect(panel.repository.orders.single['quantity'], '1.2345');
    expect(tester.takeException(), isNull);
  });
  testWidgets('A 的限制刷新弹窗已出现后切到 B，确认不能清空 B', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1');
    panel.repository.response = () async => throw MSXJCBizError(
          requestOptions: RequestOptions(path: '/fixture/order'),
          mc: 'ORDER_008',
          code: 'ORDER_008',
          type: MSXJCErrorType.jc3,
          message: 'fixture rejection',
          ma: [],
        );
    panel.state.doOrder();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('立即刷新'), findsOneWidget);
    await panel.switchSymbol(tester, settle: false);
    panel.state.controllerPrice.text = '200';
    panel.state.controllerAmount.text = '2';
    await tester.tap(find.text('立即刷新'));
    await tester.pumpAndSettle();
    expect(panel.precisionErrors, 0);
    expect(panel.state.controllerPrice.text, '200');
    expect(panel.state.controllerAmount.text, '2');
    expect(tester.takeException(), isNull);
  });

  testWidgets('面板移除再挂载复用父级 Controller，不残留旧 State 监听', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    final oldState = panel.state;
    await panel.removePanel(tester);
    panel.visible.value = true;
    await tester.pumpAndSettle();
    expect(panel.state, isNot(same(oldState)));
    panel.side.changeSide('SELL');
    panel.depth.setLastPrice('100.25', 'btc_usdt', false);
    await tester.pumpAndSettle();
    expect(panel.state.state, 1);
    expect(panel.state.controllerPrice.text, '100.25');
    expect(tester.takeException(), isNull);
  });

  // 验证真实面板的七个输入都参与认证意图版本，改回原文也不恢复旧点击。
  for (final field in [
    'price',
    'amount',
    'quote',
    'trigger',
    'amplitude',
    'amplitudeValue',
    'activation'
  ]) {
    testWidgets('认证意图追踪 $field 文本变化，忽略光标变化', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester);
      final controllers = {
        'price': panel.state.controllerPrice,
        'amount': panel.state.controllerAmount,
        'quote': panel.state.controllerVol,
        'trigger': panel.state.controllerTrigger,
        'amplitude': panel.state.controllerAmplitude,
        'amplitudeValue': panel.state.controllerAmplitudeValue,
        'activation': panel.state.controllerActivationPrice,
      };
      final controller = controllers[field]!;
      Object? intent() => tester
          .widget<MSXTradeSubmitButton>(find.byType(MSXTradeSubmitButton))
          .orderIntent!();
      final before = intent();
      final originalText = controller.text;
      controller.text = originalText == '123' ? '124' : '123';
      expect(intent(), isNot(before));
      controller.text = originalText;
      expect(intent(), isNot(before));
      final restored = intent();
      controller.selection =
          TextSelection.collapsed(offset: originalText.length);
      expect(intent(), restored);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(panel.repository.orders, isEmpty);
    });
  }
}
