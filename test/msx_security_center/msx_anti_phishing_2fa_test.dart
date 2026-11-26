import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_new_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

import 'support/anti_phishing_test_support.dart';

void main() {
  initAntiPhishingTestEnv();

  group('防钓鱼码 2FA 页面对齐登录样式', () {
    testWidgets('多项验证渲染选择页 MSXSecurityAuthenticationNewPage', (tester) async {
      final model = MSXFaAuthItemsModel(
        faCheckId: 'chk-multi',
        faType: 2,
        email: 'user@msx.com',
        faItems: [
          MSXFaItemModel(
            validateItemType: MSXValidateItemType.email,
            codeType: 'USER_2011',
            priority: 1,
          ),
          MSXFaItemModel(
            validateItemType: MSXValidateItemType.ga,
            codeType: 'USER_2011',
            priority: 2,
          ),
        ],
      );

      for (final bizType in [
        MSXFaBizType.setAntiPhishingCode,
        MSXFaBizType.updateAntiPhishingCode,
      ]) {
        await tester.pumpWidget(wrapAntiPhishingApp(
          MSXSecurityAuthenticationMainPage(
            faBizType: bizType,
            securityResp: jsonEncode(model.toJson()),
            passkeySupported: () async => false,
          ),
        ));
        await tester.pumpAndSettle();

        expect(find.byType(MSXSecurityAuthenticationNewPage), findsOneWidget);
        expect(
            find.byType(MSXSecurityAuthenticationCodeMainPage), findsNothing);
      }
    });

    testWidgets('单项必验直达登录同款验证码表单且隐藏更换邮箱，提交返回 faResultId', (tester) async {
      final http = FakeAntiPhishingHttp();
      addTearDown(http.dispose);
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
        token: 'tok',
        userId: 101,
        userAccountLevel: 1,
      );
      final model = MSXFaAuthItemsModel(
        faCheckId: 'chk-single',
        faType: 2,
        email: 'user@msx.com',
        faItems: [
          MSXFaItemModel(
            validateItemType: MSXValidateItemType.email,
            codeType: 'USER_2011',
            priority: 1,
          ),
        ],
      );

      for (final bizType in [
        MSXFaBizType.setAntiPhishingCode,
        MSXFaBizType.updateAntiPhishingCode,
      ]) {
        String? poppedResult;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      poppedResult = await context.push<String>('/auth');
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/auth',
              builder: (_, __) => MSXSecurityAuthenticationMainPage(
                faBizType: bizType,
                securityResp: jsonEncode(model.toJson()),
                passkeySupported: () async => false,
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(wrapAntiPhishingRouter(router));
        await tester.pumpAndSettle();

        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(
            find.byType(MSXSecurityAuthenticationCodeMainPage), findsOneWidget);
        expect(find.byType(MSXAuthCodeForm), findsOneWidget);
        expect(find.byKey(const ValueKey('auth-code-submit')), findsOneWidget);
        expect(find.byKey(const ValueKey('auth-email-help')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('auth-security-unavailable')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('auth-change-email')), findsNothing);

        await tester.enterText(find.byType(EditableText), '123456');
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('auth-code-submit')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(poppedResult, 'fa-2fa-result');
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }
    });

    testWidgets('XCard 业务（value 同为 21）不误入防钓鱼码分支', (tester) async {
      final http = FakeAntiPhishingHttp();
      addTearDown(http.dispose);
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
        token: 'tok',
        userId: 101,
        userAccountLevel: 1,
      );

      final singleEmailModel = MSXFaAuthItemsModel(
        faCheckId: 'chk-xcard-email',
        faType: 2,
        email: 'user@msx.com',
        faItems: [
          MSXFaItemModel(
            validateItemType: MSXValidateItemType.email,
            codeType: 'USER_2011',
            priority: 1,
          ),
        ],
      );

      await tester.pumpWidget(wrapAntiPhishingApp(
        MSXSecurityAuthenticationMainPage(
          faBizType: MSXFaBizType.xcard,
          securityResp: jsonEncode(singleEmailModel.toJson()),
          passkeySupported: () async => false,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(MSXSecurityAuthenticationNewPage), findsOneWidget);
      expect(
          find.byType(MSXSecurityAuthenticationCodeMainPage), findsNothing);
      expect(find.byType(MSXAuthCodeForm), findsNothing);

      final gaItem = MSXFaItemModel(
        validateItemType: MSXValidateItemType.ga,
        codeType: 'USER_2011',
        priority: 1,
      );
      final gaModel = MSXFaAuthItemsModel(
        faCheckId: 'chk-xcard-ga',
        faType: 2,
        email: 'user@msx.com',
        faItems: [gaItem],
      );

      await tester.pumpWidget(wrapAntiPhishingApp(
        MSXSecurityAuthenticationCodeMainPage(
          securityResp: jsonEncode(gaModel.toJson()),
          item: gaItem,
          type: MSXValidateItemType.ga,
          faBizType: MSXFaBizType.xcard,
          puzzleValidateString: '',
          passkeySupported: () async => false,
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(MSXAuthCodeForm), findsNothing);
    });

    testWidgets('通过 MSXSecurityAuthenticationRouters 路由透传精确区分 setAntiPhishingCode 与 xcard',
        (tester) async {
      final http = FakeAntiPhishingHttp();
      addTearDown(http.dispose);
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(
        token: 'tok',
        userId: 101,
        userAccountLevel: 1,
      );

      final singleEmailModel = MSXFaAuthItemsModel(
        faCheckId: 'chk-route-email',
        faType: 2,
        email: 'user@msx.com',
        faItems: [
          MSXFaItemModel(
            validateItemType: MSXValidateItemType.email,
            codeType: 'USER_2011',
            priority: 1,
          ),
        ],
      );
      final gaItem = MSXFaItemModel(
        validateItemType: MSXValidateItemType.ga,
        codeType: 'USER_2011',
        priority: 1,
      );
      final gaModel = MSXFaAuthItemsModel(
        faCheckId: 'chk-route-ga',
        faType: 2,
        email: 'user@msx.com',
        faItems: [gaItem],
      );

      // 场景 1：flutterPushToAuth(setAntiPhishingCode) -> 走防钓鱼码同款登录样式并隐藏更换邮箱
      final routerAntiPhishing = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  MSXSecurityAuthenticationRouters().flutterPushToAuth(
                    context,
                    faBizType: MSXFaBizType.setAntiPhishingCode,
                    model: singleEmailModel,
                    puzzleValidateString: '',
                  );
                },
                child: const Text('push-anti-phishing'),
              ),
            ),
          ),
          ...MSXSecurityAuthenticationRouters.routersList,
        ],
      );
      addTearDown(routerAntiPhishing.dispose);

      await tester.pumpWidget(wrapAntiPhishingRouter(routerAntiPhishing));
      await tester.pumpAndSettle();
      await tester.tap(find.text('push-anti-phishing'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
          find.byType(MSXSecurityAuthenticationCodeMainPage), findsOneWidget);
      expect(find.byType(MSXAuthCodeForm), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-change-email')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      // 场景 2：flutterPushToAuth(xcard) -> 保留原多项选择页，不走防钓鱼码分支
      final routerXcard = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  MSXSecurityAuthenticationRouters().flutterPushToAuth(
                    context,
                    faBizType: MSXFaBizType.xcard,
                    model: singleEmailModel,
                    puzzleValidateString: '',
                  );
                },
                child: const Text('push-xcard'),
              ),
            ),
          ),
          ...MSXSecurityAuthenticationRouters.routersList,
        ],
      );
      addTearDown(routerXcard.dispose);

      await tester.pumpWidget(wrapAntiPhishingRouter(routerXcard));
      await tester.pumpAndSettle();
      await tester.tap(find.text('push-xcard'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(MSXSecurityAuthenticationNewPage), findsOneWidget);
      expect(find.byType(MSXAuthCodeForm), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      // 场景 3：securityAuthenticationCodePage(faBizTypeName: setAntiPhishingCode) -> 渲染 MSXAuthCodeForm
      final routerCodeAnti = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  context.push(
                    MSXSecurityAuthenticationRouters
                        .securityAuthenticationCodePage(
                      jsonEncode(gaModel.toJson()),
                      MSXValidateItemType.ga.value,
                      MSXFaBizType.setAntiPhishingCode.value,
                      '',
                      '',
                      null,
                      faBizTypeName: MSXFaBizType.setAntiPhishingCode.name,
                    ),
                    extra: gaItem,
                  );
                },
                child: const Text('push-code-anti'),
              ),
            ),
          ),
          ...MSXSecurityAuthenticationRouters.routersList,
        ],
      );
      addTearDown(routerCodeAnti.dispose);

      await tester.pumpWidget(wrapAntiPhishingRouter(routerCodeAnti));
      await tester.pumpAndSettle();
      await tester.tap(find.text('push-code-anti'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(MSXAuthCodeForm), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      // 场景 4：securityAuthenticationCodePage(faBizTypeName: xcard) -> 不渲染 MSXAuthCodeForm
      final routerCodeXcard = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  context.push(
                    MSXSecurityAuthenticationRouters
                        .securityAuthenticationCodePage(
                      jsonEncode(gaModel.toJson()),
                      MSXValidateItemType.ga.value,
                      MSXFaBizType.xcard.value,
                      '',
                      '',
                      null,
                      faBizTypeName: MSXFaBizType.xcard.name,
                    ),
                    extra: gaItem,
                  );
                },
                child: const Text('push-code-xcard'),
              ),
            ),
          ),
          ...MSXSecurityAuthenticationRouters.routersList,
        ],
      );
      addTearDown(routerCodeXcard.dispose);

      await tester.pumpWidget(wrapAntiPhishingRouter(routerCodeXcard));
      await tester.pumpAndSettle();
      await tester.tap(find.text('push-code-xcard'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(MSXAuthCodeForm), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });
}
