import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_widgets/msx_trade_submit_button.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';

void main() {
  var submissions = 0;
  var validations = 0;

  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    submissions = 0;
    validations = 0;
  });

  // 只挂载真实现货按钮，使用本地登录态，不发交易请求或调用原生登录插件。
  Future<void> mount(WidgetTester tester,
      {bool closed = true,
      bool paused = false,
      bool halted = false,
      int side = 0,
      bool requiresKyc = false,
      Future<bool> Function(BuildContext)? kycCheck,
      Locale locale = const Locale('zh', 'CN')}) async {
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
              body: MSXTradeSubmitButton(
            state: side,
            requiresKycBenefit: requiresKyc,
            kycBenefitCheck: kycCheck,
            isMarketClosed: closed,
            isPause: paused,
            isHalted: halted,
            canOnClick: () {
              validations++;
              return true;
            },
            callBack: () => submissions++,
          )),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final side in [0, 1]) {
    testWidgets('休市时${side == 0 ? '买入' : '卖出'}置灰禁点，不执行校验和提交', (tester) async {
      await mount(tester, side: side);
      final button = find.byType(MSXGeneralButton);
      expect(find.text('休市中'), findsOneWidget);
      expect(tester.widget<MSXGeneralButton>(button).enabled, isFalse);
      final tap = find.descendant(
          of: button, matching: find.byKey(MSXGeneralButton.tapKey));
      expect(tester.widget<GestureDetector>(tap).onTap, isNull);
      final expected = MSXGeneralButtonVisual.resolve(
          colors: tester.element(button).cvColors(),
          style: side == 0
              ? MSXGeneralButtonStyle.green
              : MSXGeneralButtonStyle.red,
          enabled: false,
          pressed: false);
      final box = tester.widget<AnimatedContainer>(find.descendant(
          of: button, matching: find.byType(AnimatedContainer)));
      expect((box.decoration as BoxDecoration).color, expected.background);
      await tester.tap(button);
      expect(validations, 0);
      expect(submissions, 0);
    });
  }

  // 每个已开放语言都必须显示本地资源中的休市文案，不能硬编码中文。
  for (final locale in Lt.supportedLocales) {
    testWidgets('$locale 休市按钮使用对应本地化文案', (tester) async {
      await mount(tester, locale: locale);
      final context = tester.element(find.byType(MSXTradeSubmitButton));
      expect(find.text(Lt.of(context).market_session_status_closed),
          findsOneWidget);
      expect(
          tester
              .widget<MSXGeneralButton>(find.byType(MSXGeneralButton))
              .enabled,
          isFalse);
    });
  }

  testWidgets('恢复交易或切换非市价单后恢复买卖文案和点击', (tester) async {
    await mount(tester);
    await mount(tester, closed: false);
    final button = find.byType(MSXGeneralButton);
    expect(find.text('休市中'), findsNothing);
    expect(tester.widget<MSXGeneralButton>(button).enabled, isTrue);
    await tester.tap(button);
    expect(validations, 1);
    expect(submissions, 1);
  });

  testWidgets('其他暂停条件仍然禁用普通买卖按钮', (tester) async {
    await mount(tester, closed: false, paused: true);
    expect(find.text('休市中'), findsNothing);
    expect(
        tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).enabled,
        isFalse);
    await tester.tap(find.byType(MSXGeneralButton));
    expect(submissions, 0);
  });

  // 停牌拦截所有订单类型：即使不是市价休市，也显示「暂停交易」并禁点。
  for (final side in [0, 1]) {
    testWidgets('停牌时${side == 0 ? '买入' : '卖出'}显示暂停交易并禁点', (tester) async {
      await mount(tester, closed: false, halted: true, side: side);
      expect(find.text('暂停交易'), findsOneWidget);
      expect(
          tester
              .widget<MSXGeneralButton>(find.byType(MSXGeneralButton))
              .enabled,
          isFalse);
      await tester.tap(find.byType(MSXGeneralButton));
      expect(validations, 0);
      expect(submissions, 0);
    });
  }

  testWidgets('停牌恢复后还原买入文案和点击；未登录停牌保留登录文案', (tester) async {
    await mount(tester, closed: false, halted: true);
    await mount(tester, closed: false);
    expect(find.text('暂停交易'), findsNothing);
    await tester.tap(find.byType(MSXGeneralButton));
    expect(submissions, 1);
    MSXUserInfoCase().setUserInfoCase = null;
    await mount(tester, closed: false, halted: true);
    final context = tester.element(find.byType(MSXTradeSubmitButton));
    expect(find.text(Lt.of(context).login), findsOneWidget);
    expect(find.text('暂停交易'), findsNothing);
  });

  testWidgets('未登录休市仍禁点，放开后保留登录入口', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    await mount(tester);
    expect(find.text('休市中'), findsOneWidget);
    expect(
        tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).enabled,
        isFalse);
    await mount(tester, closed: false);
    final context = tester.element(find.byType(MSXTradeSubmitButton));
    expect(find.text(Lt.of(context).login), findsOneWidget);
    expect(
        tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).enabled,
        isTrue);
    expect(submissions, 0);
  });

  for (final side in [0, 1]) {
    testWidgets('RWA ${side == 0 ? '买入' : '卖出'}认证失败不校验下单，认证后重试放行', (tester) async {
      var allowed = false;
      await mount(tester, closed: false, side: side, requiresKyc: true,
          kycCheck: (_) async => allowed);
      await tester.tap(find.byType(MSXGeneralButton));
      await tester.pumpAndSettle();
      expect(submissions, 0);
      expect(validations, 0);
      allowed = true;
      await tester.tap(find.byType(MSXGeneralButton));
      await tester.pumpAndSettle();
      expect(submissions, 1);
      expect(validations, 1);
    });
  }

  testWidgets('普通现货不触发新认证检查；异步校验期间重复点击不重复提交', (tester) async {
    var checks = 0;
    await mount(tester, closed: false, kycCheck: (_) async {
      checks++;
      return false;
    });
    await tester.tap(find.byType(MSXGeneralButton));
    expect(checks, 0);
    expect(submissions, 1);
    final gate = Completer<bool>();
    await mount(tester, closed: false, requiresKyc: true,
        kycCheck: (_) { checks++; return gate.future; });
    final button = tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton));
    button.onTap!();
    button.onTap!();
    expect(checks, 1);
    gate.complete(true);
    await tester.pumpAndSettle();
    expect(submissions, 2);
  });

  testWidgets('KYC 进行中只进入停牌时不再校验和提交', (tester) async {
    final gate = Completer<bool>();
    final host = _HaltedDuringKycHost(
      kycCheck: (_) => gate.future,
      canOnClick: () {
        validations++;
        return true;
      },
      callBack: () => submissions++,
    );
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: host),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).onTap!();
    tester
        .state<_HaltedDuringKycHostState>(find.byType(_HaltedDuringKycHost))
        .enterHalt();
    await tester.pump();
    expect(
        tester.widget<MSXGeneralButton>(find.byType(MSXGeneralButton)).enabled,
        isFalse);
    gate.complete(true);
    await tester.pumpAndSettle();
    expect(validations, 0);
    expect(submissions, 0);
  });
}

/// KYC 挂起期间只把停牌从 false 改成 true，休市和暂停保持关闭。
class _HaltedDuringKycHost extends StatefulWidget {
  const _HaltedDuringKycHost({
    required this.kycCheck,
    required this.canOnClick,
    required this.callBack,
  });

  final Future<bool> Function(BuildContext context) kycCheck;
  final bool Function() canOnClick;
  final VoidCallback callBack;

  @override
  State<_HaltedDuringKycHost> createState() => _HaltedDuringKycHostState();
}

class _HaltedDuringKycHostState extends State<_HaltedDuringKycHost> {
  bool _halted = false;

  void enterHalt() => setState(() => _halted = true);

  @override
  Widget build(BuildContext context) {
    return MSXTradeSubmitButton(
      state: 0,
      requiresKycBenefit: true,
      kycBenefitCheck: widget.kycCheck,
      isMarketClosed: false,
      isPause: false,
      isHalted: _halted,
      canOnClick: widget.canOnClick,
      callBack: widget.callBack,
    );
  }
}
