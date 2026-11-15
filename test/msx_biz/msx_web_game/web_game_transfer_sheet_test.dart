import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_transfer_controller.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_transfer_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'web_game_test_support.dart';

/// 构造一次充值桥接消息，金额 100.00 USDT，对应设计稿“确认充值”弹窗。
String _depositMessage() => jsonEncode({
      'type': 'requestTransferAuth',
      'payload': {
        'type': 'deposit',
        'appId': 'app1',
        'openId': 'o1',
        'outOrderNo': 'n1',
        'amount': '100.00',
        'asset': 'USDT',
      },
    });

const _totpPrecheck = MSXTransferPrecheck(
  coreBalance: '500',
  securityVerification: MSXSecurityVerification(
    required: true,
    verificationType: 'totp_2fa',
  ),
  canConfirm: true,
);

MSXTransferPrecheck _blockedPrecheck(String reason) => MSXTransferPrecheck(
      coreBalance: '0',
      securityVerification: const MSXSecurityVerification(),
      canConfirm: false,
      blockReason: reason,
    );

void main() {
  late StubOpenPlatformRepository repository;
  late MSXWebGameTransferController controller;
  late List<String> confirmCodes;
  late List<String> exchangedCodes;
  late String? lastRoute;

  setUp(() async {
    // 本地化代理依赖 Lokalise 离线实例，测试里使用 mock 初始化。
    Lokalise.initMock();
    repository = StubOpenPlatformRepository();
    confirmCodes = [];
    exchangedCodes = [];
    lastRoute = null;
    repository.onConfirm = (request, code) async {
      confirmCodes.add(code ?? '');
      return MSXTransferResult(
        appId: request.appId,
        openId: request.openId,
        outOrderNo: request.outOrderNo,
        amount: request.amount,
        asset: request.asset,
        type: request.type,
        status: 1,
      );
    };
    controller = MSXWebGameTransferController(
      repository: repository,
      getSession: () => 'session-token',
      getAppInfo: () => sampleAppInfo(),
      texts: const FakeWebGameTexts(),
      runScript: ScriptRecorder().call,
      // 换票隔离网络：记录提交的 6 位验证码，并返回固定的一次性凭证。
      exchangeGoogleCode: (code) async {
        exchangedCodes.add(code);
        return const MSXXCard2FaExchangeResult.success(
            faResultId: 'fa-result-1');
      },
    );
  });

  /// 挂载弹层内容；使用 GoRouter 以便断言“去绑定”的跳转目标。
  Future<void> pumpSheet(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: MSXWebGameTransferSheet(controller: controller),
            ),
          ),
        ),
        GoRoute(
          path: MSXSecurityCenterRouters.faItemManagement,
          builder: (context, state) {
            lastRoute = state.location;
            return const Scaffold(body: Text('fa-item-management'));
          },
        ),
      ],
    );
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    );
    await tester.pump();
  }

  /// 确认按钮：文案由控制器的展示信息提供（实际运行时为“确认充值”）。
  Finder confirmButton() =>
      find.text(controller.modal.value.displayInfo!.confirmText);

  /// 发起充值并等待预检完成后挂载弹层。
  Future<void> openDeposit(
    WidgetTester tester,
    MSXTransferPrecheck precheck,
  ) async {
    repository.onPrecheck = (request) async => precheck;
    controller.handleBridgeMessage(_depositMessage());
    await tester.runAsync(settleAsync);
    await pumpSheet(tester);
  }

  testWidgets('开启 2FA 的充值：展示设计稿的标题、金额、说明、验证码输入和两个按钮', (tester) async {
    await openDeposit(tester, _totpPrecheck);
    final l10n = tester.element(find.byType(MSXWebGameTransferSheet)).l10n();

    expect(find.text(l10n.xcard_confirm_recharge), findsOneWidget,
        reason: '标题为“确认充值”');
    expect(confirmButton(), findsOneWidget);
    expect(find.text('100.00 USDT'), findsOneWidget);
    expect(
        find.text('· ${l10n.web_game_transfer_deposit_tip}'), findsOneWidget);
    expect(find.text(l10n.web_game_transfer_totp_label), findsOneWidget);
    expect(find.text(l10n.paste), findsOneWidget);
    expect(find.text(l10n.cancel), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text(l10n.web_game_transfer_go_bind), findsNothing);
  });

  testWidgets('验证码不足 6 位时确认无效，输入 6 位后换票并提交凭证', (tester) async {
    await openDeposit(tester, _totpPrecheck);
    final confirm = confirmButton();

    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pump();
    expect(exchangedCodes, isEmpty);
    expect(confirmCodes, isEmpty);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(confirm);
    await tester.runAsync(settleAsync);
    await tester.pump();
    // 换票用的是输入的 6 位验证码，confirm 提交的是换到的 faResultId。
    expect(exchangedCodes, ['123456']);
    expect(confirmCodes, ['fa-result-1']);
  });

  testWidgets('未绑定 2FA：显示禁用的“未绑定谷歌验证器”和“去绑定”，确认按钮置灰', (tester) async {
    await openDeposit(tester, _blockedPrecheck('2fa_not_enabled'));
    final l10n = tester.element(find.byType(MSXWebGameTransferSheet)).l10n();

    expect(find.text(l10n.web_game_transfer_ga_not_bound), findsOneWidget);
    expect(find.text(l10n.web_game_transfer_go_bind), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(l10n.web_game_transfer_blocked_title), findsNothing);

    // 确认按钮仍展示但不可提交。
    await tester.tap(confirmButton());
    await tester.runAsync(settleAsync);
    expect(repository.confirmCalls, 0);
    expect(controller.modal.value.visible, isTrue);
  });

  testWidgets('点击“去绑定”：取消当前划转并跳转谷歌验证器管理页', (tester) async {
    await openDeposit(tester, _blockedPrecheck('2fa_not_enabled'));
    final l10n = tester.element(find.byType(MSXWebGameTransferSheet)).l10n();

    await tester.tap(find.text(l10n.web_game_transfer_go_bind));
    await tester.pumpAndSettle();

    expect(controller.modal.value.visible, isFalse);
    expect(find.text('fa-item-management'), findsOneWidget);
    expect(lastRoute, contains('faType=GA'));
  });

  testWidgets('其他风控阻断原因：展示阻断说明，只保留取消按钮', (tester) async {
    await openDeposit(tester, _blockedPrecheck('security_changed_within_24h'));
    final l10n = tester.element(find.byType(MSXWebGameTransferSheet)).l10n();

    expect(find.text(l10n.web_game_transfer_blocked_title), findsOneWidget);
    expect(find.text(l10n.web_game_transfer_security_changed), findsOneWidget);
    expect(find.text(l10n.cancel), findsOneWidget);
    // 标题仍为“确认充值”，但没有确认按钮。
    expect(find.text(l10n.xcard_confirm_recharge), findsOneWidget);
    expect(confirmButton(), findsNothing);
    expect(find.text(l10n.web_game_transfer_go_bind), findsNothing);
  });
}
