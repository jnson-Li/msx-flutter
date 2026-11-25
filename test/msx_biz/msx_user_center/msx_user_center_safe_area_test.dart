import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_biz/msx_user_center/msx_about_jc_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_agreement/msx_agreement_data.dart';
import 'package:msx/msx_biz/msx_user_center/msx_agreement/msx_agreement_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_user_center_unlogin_widget.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

import '../../msx_corporate_action/msx_corporate_action_fake_repository.dart';
import 'personal_center_security_fixture.dart';

// 保留真实页面与登录事件，隔离版本、安全等级和公司行动角标请求。
class _OfflinePersonalPage extends MSXPersonalCenterPage {
  _OfflinePersonalPage({required PersonalCenterSecurityFixture security})
      : super(
          securityState: security.state,
          corporateActionRepository: MSXCorporateActionFakeSummaryRepository(),
        );

  @override
  MSXPersonalCenterPageState createState() => _OfflinePersonalState();
}

class _OfflinePersonalState extends MSXPersonalCenterPageState {
  @override
  void onLifecycleEvent(LifecycleEvent event) {}

  void refreshFixture() {
    // 与生产链路一致：切换本地账户夹具后发登录事件，保留原安全区及登录断言。
    eventBus.fire(MSXUserLoginStatusEvent(
        isLogin: MSXUserInfoCase().getUserInfoCase?.token?.isNotEmpty == true));
  }
}

class _OfflineAboutPage extends MSXAboutJCPage {
  const _OfflineAboutPage();

  @override
  MSXAboutJCPageState createState() => _OfflineAboutState();
}

class _OfflineAboutState extends MSXAboutJCPageState {
  @override
  Future<void> checkVersion() async {
    currentVersion = '1.10.1.10180(1793104683)';
    updateCheckVersion = 'V1.10.1';
  }
}

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });

  Future<void> mount(WidgetTester tester, Widget page, double width,
      EdgeInsets padding) async {
    await tester.binding.setSurfaceSize(Size(width, 900));
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'Switzer'),
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
              size: Size(width, 900), padding: padding, viewPadding: padding),
          child: page,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  // 两页按同一矩阵检查普通手机、Duo 左右非对称边距及嵌套导航安全区。
  // 个人中心的登录状态切换只刷新本地夹具，不修改鉴权或发出账户请求。
  for (final page in ['personal', 'about']) {
    testWidgets('$page 正文与底部入口避让侧边且普通iPhone不额外留白', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final previous = MSXUserInfoCase().getUserInfoCase;
      addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
      MSXUserInfoCase().setUserInfoCase = null;
      final security =
          page == 'personal' ? PersonalCenterSecurityFixture() : null;
      for (final width in [320.0, 375.0, 390.0, 430.0, 466.0]) {
        for (final padding in [
          const EdgeInsets.only(top: 24, bottom: 34),
          if (width == 320) const EdgeInsets.only(top: 20),
          if (width == 466) ...[
            const EdgeInsets.only(top: 24, right: 84, bottom: 34),
            const EdgeInsets.only(top: 24, left: 64, right: 20, bottom: 34),
          ],
        ]) {
          await mount(
              tester,
              security != null
                  ? _OfflinePersonalPage(security: security)
                  : const _OfflineAboutPage(),
              width,
              padding);
          final scroll = find.byType(SingleChildScrollView);
          final rect = tester.getRect(scroll);
          expect(rect.left, padding.left);
          expect(rect.right, width - padding.right);
          final nested = MediaQuery.of(tester.element(scroll));
          expect(nested.padding.left, 0);
          expect(nested.padding.right, 0);
          expect(nested.padding.bottom, padding.bottom);
          if (security != null) {
            final about = find
                .ancestor(of: find.text('关于我们'), matching: find.byType(InkWell))
                .first;
            final footer = tester.getRect(about);
            expect(footer.left, padding.left);
            expect(footer.right, width - padding.right);
            expect(footer.bottom, 900);
            final state = tester.state<_OfflinePersonalState>(
                find.byType(_OfflinePersonalPage));
            expect(find.byType(MSXUserCenterUnloginWidget), findsOneWidget);
            MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
                token: 'fixture-session', nickName: '布局测试', userId: 1000);
            state.refreshFixture();
            await tester.pumpAndSettle();
            expect(find.byType(MSXUserCenterUnloginWidget), findsNothing);
            security.expectLoaded();
            state.refreshFixture();
            await tester.pumpAndSettle();
            MSXUserInfoCase().setUserInfoCase = null;
            state.refreshFixture();
            await tester.pumpAndSettle();
            expect(find.byType(MSXUserCenterUnloginWidget), findsOneWidget);
          } else {
            final email = tester.getRect(find.text('support@msx.tech'));
            expect(email.right, lessThanOrEqualTo(rect.right - 16));
            final logo = tester.getRect(find.byType(Image));
            expect(logo.center.dx, closeTo(rect.center.dx, 0.001));
            await tester.drag(scroll, const Offset(0, -120));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull,
              reason: '$page $width $padding');
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  }

  testWidgets('关于页避让后协议入口仍可打开', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const width = 466.0;
    const padding = EdgeInsets.only(right: 84);
    await mount(tester, const _OfflineAboutPage(), width, padding);
    final aboutPage = tester.element(find.byType(_OfflineAboutPage));
    final agreementEntry = find.text(Lt.of(aboutPage).about_jc_user_agreement);
    expect(tester.getRect(agreementEntry).right,
        lessThanOrEqualTo(width - padding.right));
    await tester.tap(agreementEntry);
    await tester.pumpAndSettle();
    final agreementPage =
        tester.widget<MSXAgreementPage>(find.byType(MSXAgreementPage));
    expect(agreementPage.type, MSXAgreementType.userAgreement);
    expect(tester.takeException(), isNull);
  });
}
