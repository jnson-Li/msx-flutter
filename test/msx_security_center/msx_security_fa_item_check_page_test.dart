import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 覆盖更改邮箱/更改密码并入统一安全验证页后的 UI 形态：
/// 1. 常规业务（更改邮箱/密码）必须展示业务警示条与专属文案；
/// 2. 更改邮箱表单的验证码提示使用“请输入新邮箱收到的6位验证码”；
/// 3. 重置安全项流程类型不展示警示条（原重置验证页形态）。
void main() {
  setUp(() async {
    // l10n 走 mock 数据，避免测试请求 Lokalise 远端配置
    await Lokalise.initMock();
  });

  Future<void> pumpCheckPage(
    WidgetTester tester,
    MSXFaBizType faBizType, {
    List<MSXFaAuthItem> faAuthItems = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => MSXSecurityFaItemCheckPage(
          faBizType: faBizType,
          faCheckId: 'check-id',
          faAuthItems: faAuthItems,
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
            routerConfig: router,
            debugShowCheckedModeBanner: false,
            builder: EasyLoading.init(),
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales)));
    // 重置页验证码输入框自动聚焦，光标持续闪烁；等待布局和路由动画即可。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('更改邮箱展示警示条与新邮箱验证码提示', (tester) async {
    await pumpCheckPage(tester, MSXFaBizType.changeEmail);
    // 警示条文案：更改邮箱专属提示
    expect(
        find.text('为了保护您的资金安全，在您完成此更改后，该账户将禁用提币和C2C卖出24小时。'), findsOneWidget);
    // 大标题
    expect(find.text('更改邮箱'), findsOneWidget);
    // 验证码提示仍为表单文案，而非“已发送至（空邮箱）”
    expect(find.text('请输入新邮箱收到的6位验证码'), findsOneWidget);
  });

  testWidgets('更改密码展示警示条', (tester) async {
    await pumpCheckPage(tester, MSXFaBizType.changePassword);
    expect(find.text('为了保护您的资金，您在更改或解绑验证后，提款和 C2C 销售将在24小时内被禁用。请确认您是否希望继续。'),
        findsOneWidget);
    expect(find.text('更改密码'), findsOneWidget);
  });

  testWidgets('重置流程类型不展示警示条', (tester) async {
    final item = MSXFaAuthItem(
      validateItemType: MSXValidateItemType.email,
      account: 'a***@example.com',
      codeType: 'USER_2015',
    );
    await pumpCheckPage(tester, MSXFaBizType.resetEmail, faAuthItems: [item]);
    // 重置验证页只展示“安全验证”标题与可用验证项输入，无业务警示条
    expect(find.text('安全验证'), findsOneWidget);
    expect(find.textContaining('我们已将验证码发送至'), findsOneWidget);
    expect(find.text('为了保护您的资金，您在更改或解绑验证后，提款和 C2C 销售将在24小时内被禁用。请确认您是否希望继续。'),
        findsNothing);
  });
}
