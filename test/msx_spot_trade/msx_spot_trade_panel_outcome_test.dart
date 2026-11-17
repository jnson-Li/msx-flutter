import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'spot_trade_panel_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(SpotTradePanelFixture.initializePlatform);

  for (final continuous in [false, true]) {
    testWidgets('下单成功只回调一次，连续下单=$continuous 决定是否保留数量', (tester) async {
      final panel = SpotTradePanelFixture();
      await panel.mount(tester, continuous: continuous);
      await panel.enter(tester, panel.state.controllerPrice, '100');
      await panel.enter(tester, panel.state.controllerAmount, '1');
      panel.repository.response = () async => true;
      panel.state.doOrder();
      await tester.pumpAndSettle();
      expect(panel.repository.orders, hasLength(1));
      expect(panel.completions, 1);
      expect(panel.state.controllerPrice.text, '100');
      expect(panel.state.controllerAmount.text, continuous ? '1' : isEmpty);
      expect(panel.state.controllerVol.text, continuous ? '100' : isEmpty);
      expect(EasyLoading.isShow, isFalse);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('超时先释放 loading 并提示核对委托，确认前阻止重复提交且保留输入', (tester) async {
    final panel = SpotTradePanelFixture();
    await panel.mount(tester);
    await panel.enter(tester, panel.state.controllerPrice, '100');
    await panel.enter(tester, panel.state.controllerAmount, '1');
    panel.repository.response =
        () async => throw TimeoutException('fixture timeout');
    panel.state.doOrder();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // 提示与确认按钮使用页面当前语言资源，避免文案更新后仍查找旧文本。
    final l10n = Lt.of(panel.state.context);
    expect(panel.unknownOutcomes, 1);
    expect(find.text(l10n.futures_order_outcome_unknown), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
    panel.state.doOrder();
    expect(panel.repository.orders, hasLength(1));
    expect(panel.completions, 0);
    expect(panel.state.controllerAmount.text, '1');
    await tester.tap(find.text(l10n.ok));
    await tester.pumpAndSettle();
    expect(find.text(l10n.futures_order_outcome_unknown), findsNothing);
    expect(panel.repository.orders, hasLength(1));
    expect(panel.state.controllerAmount.text, '1');
    expect(tester.takeException(), isNull);
  });

  for (final loggedOut in [false, true]) {
    testWidgets('ORDER_008 确认${loggedOut ? '前退出登录不清空账户表单' : '后才清空并刷新限制'}',
        (tester) async {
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
      expect(panel.precisionErrors, 0);
      expect(panel.state.controllerPrice.text, '100');
      expect(panel.state.controllerAmount.text, '1');
      expect(EasyLoading.isShow, isFalse);
      panel.state.doOrder();
      expect(panel.repository.orders, hasLength(1));
      if (loggedOut) MSXUserInfoCase().setUserInfoCase = null;
      await tester.tap(find.text('立即刷新'));
      await tester.pumpAndSettle();
      expect(panel.precisionErrors, loggedOut ? 0 : 1);
      expect(panel.state.controllerPrice.text, loggedOut ? '100' : isEmpty);
      expect(panel.state.controllerAmount.text, loggedOut ? '1' : isEmpty);
      expect(panel.completions, 0);
      expect(panel.repository.orders, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }
}
