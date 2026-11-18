import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';

// 挂载真实提交按钮，保留异步检查、重建和释放时序；不发送认证或交易请求。
class _Fixture {
  final rebuild = ValueNotifier(0);
  final config = MSXSpotMarketConfig(symbol: 'btc_usdt');
  Completer<bool> check = Completer<bool>();
  int side = 0;
  int formVersion = 0;
  int validations = 0;
  final submissions = <int>[];

  Future<void> mount(WidgetTester tester) async {
    addTearDown(rebuild.dispose);
    await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
            theme: MSXAppThemeData.light(),
            child: MaterialApp(
                locale: const Locale('zh', 'CN'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                home: Scaffold(
                    body: ValueListenableBuilder<int>(
                        valueListenable: rebuild,
                        builder: (_, value, child) => MSXTradeSubmitButton(
                              state: side,
                              currentSymbolConfig: config,
                              requiresKycBenefit: true,
                              orderIntent: () => [formVersion],
                              kycBenefitCheck: (_) => check.future,
                              canOnClick: () {
                                validations++;
                                return true;
                              },
                              callBack: () => submissions.add(side),
                            )))))));
    await tester.pumpAndSettle();
  }

  Future<void> begin(WidgetTester tester) async {
    await tester.tap(find.byType(MSXGeneralButton));
    await tester.pump();
  }

  Future<void> update(WidgetTester tester) async {
    rebuild.value++;
    await tester.pump();
  }

  Future<void> complete(WidgetTester tester) async {
    check.complete(true);
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final old = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = old);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
  });

  for (final originalSide in [0, 1]) {
    testWidgets('认证检查期间从 $originalSide 切换方向，旧点击不执行校验和下单', (tester) async {
      final panel = _Fixture()..side = originalSide;
      await panel.mount(tester);
      await panel.begin(tester);
      panel.side = 1 - originalSide;
      await panel.update(tester);
      await panel.complete(tester);
      expect(panel.validations, 0);
      expect(panel.submissions, isEmpty);
      // 旧检查结束后恢复可点击，新方向由用户重新点击才能继续。
      panel.check = Completer<bool>();
      await panel.begin(tester);
      await panel.complete(tester);
      expect(panel.submissions, [1 - originalSide]);
    });
  }

  testWidgets('方向切走再切回，仍取消原点击', (tester) async {
    final panel = _Fixture();
    await panel.mount(tester);
    await panel.begin(tester);
    panel.side = 1;
    await panel.update(tester);
    panel.side = 0;
    await panel.update(tester);
    await panel.complete(tester);
    expect(panel.submissions, isEmpty);
  });

  testWidgets('配置对象原地切换币对，不复用旧点击', (tester) async {
    final panel = _Fixture();
    await panel.mount(tester);
    await panel.begin(tester);
    panel.config.symbol = 'eth_usdt';
    await panel.update(tester);
    await panel.complete(tester);
    expect(panel.submissions, isEmpty);
    expect(panel.validations, 0);
  });

  testWidgets('表单版本变化即使未重建按钮，也取消旧点击', (tester) async {
    final panel = _Fixture();
    await panel.mount(tester);
    await panel.begin(tester);
    panel.formVersion++;
    await panel.complete(tester);
    expect(panel.submissions, isEmpty);
    expect(panel.validations, 0);
  });

  testWidgets('无关重建不影响未改变的交易意图', (tester) async {
    final panel = _Fixture();
    await panel.mount(tester);
    await panel.begin(tester);
    await panel.update(tester);
    await panel.complete(tester);
    expect(panel.submissions, [0]);
    expect(panel.validations, 1);
  });

  testWidgets('销毁后迟到的检查结果不调用父面板', (tester) async {
    final panel = _Fixture();
    await panel.mount(tester);
    await panel.begin(tester);
    await tester.pumpWidget(const SizedBox());
    await panel.complete(tester);
    expect(panel.submissions, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
