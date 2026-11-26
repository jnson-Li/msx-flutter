import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_edit_page.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

import 'support/anti_phishing_test_support.dart';

void main() {
  initAntiPhishingTestEnv();

  group('MSXAntiPhishingEditPage 页面交互', () {
    for (final dark in [false, true]) {
      testWidgets('实时校验规则、示例修正与首次设置提交 dark=$dark', (tester) async {
        final http = FakeAntiPhishingHttp();
        addTearDown(http.dispose);
        var refreshed = false;
        String? toastMessage;
        String? navigatedCode;

        await tester.pumpWidget(wrapAntiPhishingApp(
          MSXAntiPhishingEditPage(
            isUpdate: false,
            faCheckId: 'check-init',
            faResultId: 'result-init',
            request: MSXRequest(),
            onRefreshUserInfo: () async {
              refreshed = true;
            },
            onShowSuccessToast: (msg) {
              toastMessage = msg;
            },
            onSubmitSuccess: (_, savedCode) {
              navigatedCode = savedCode;
            },
          ),
          dark: dark,
        ));
        await tester.pumpAndSettle();

        expect(find.textContaining('MSX387462'), findsOneWidget);
        expect(find.text('4-20 个字符'), findsOneWidget);
        final inputField = tester
            .widget<TextField>(find.byKey(const Key('anti_phishing_input')));
        expect(inputField.decoration?.hintText, '4-20个字符，不包括特殊字符');

        MSXCommonButton submitBtn() =>
            tester.widget<MSXCommonButton>(find.byType(MSXCommonButton));
        expect(submitBtn().enable, isFalse);

        // 输入不足 4 位或超过 20 位字符串：字符集通过但长度不通过，按钮仍禁用
        await tester.enterText(
            find.byKey(const Key('anti_phishing_input')), 'abc');
        await tester.pump();
        expect(submitBtn().enable, isFalse);

        await tester.enterText(find.byKey(const Key('anti_phishing_input')),
            '123456789012345678901');
        await tester.pump();
        expect(submitBtn().enable, isFalse);

        // 输入含特殊字符：字符集不通过，按钮禁用
        await tester.enterText(
            find.byKey(const Key('anti_phishing_input')), 'ab@12');
        await tester.pump();
        expect(submitBtn().enable, isFalse);

        // 输入合规示例 MSX387462：双规则均绿勾，按钮启用
        await tester.enterText(
            find.byKey(const Key('anti_phishing_input')), 'MSX387462');
        await tester.pump();
        expect(submitBtn().enable, isTrue);

        final context = tester.element(find.byType(MSXAntiPhishingEditPage));
        final icons = tester.widgetList<Icon>(find.byIcon(Icons.check_circle));
        for (final icon in icons) {
          expect(icon.color, context.cvColors().textSuccess);
        }

        await tester.tap(find.byType(MSXCommonButton));
        await tester.pumpAndSettle();

        final saveReq = http.requests
            .where((r) => r.path == '/ex/user/user/fa/item/setAntiFishingCode')
            .single;
        expect(saveReq.data, {
          'antiFishingCode': 'MSX387462',
          'faCheckId': 'check-init',
          'faResultId': 'result-init',
        });
        expect(refreshed, isTrue);
        expect(toastMessage, Lt.of(context).set_success);
        expect(navigatedCode, 'MSX387462');
      });
    }

    testWidgets('修改场景调用 updateAntiFishingCode 并展示更改成功', (tester) async {
      final http = FakeAntiPhishingHttp();
      addTearDown(http.dispose);
      String? toastMessage;
      String? navigatedCode;

      await tester.pumpWidget(wrapAntiPhishingApp(
        MSXAntiPhishingEditPage(
          isUpdate: true,
          faCheckId: 'check-edit',
          faResultId: 'result-edit',
          request: MSXRequest(),
          onRefreshUserInfo: () async {},
          onShowSuccessToast: (msg) {
            toastMessage = msg;
          },
          onSubmitSuccess: (_, savedCode) {
            navigatedCode = savedCode;
          },
        ),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('anti_phishing_input')), 'New123');
      await tester.pump();
      await tester.tap(find.byType(MSXCommonButton));
      await tester.pumpAndSettle();

      final saveReq = http.requests
          .where((r) => r.path == '/ex/user/user/fa/item/updateAntiFishingCode')
          .single;
      expect(saveReq.data, {
        'antiFishingCode': 'New123',
        'faCheckId': 'check-edit',
        'faResultId': 'result-edit',
      });
      final context = tester.element(find.byType(MSXAntiPhishingEditPage));
      expect(toastMessage, Lt.of(context).anti_phishing_update_success);
      expect(navigatedCode, 'New123');
    });

    testWidgets('保存接口失败时不跳转且可恢复重试', (tester) async {
      final http = FakeAntiPhishingHttp(failSave: true);
      addTearDown(http.dispose);
      String? navigatedCode;

      await tester.pumpWidget(wrapAntiPhishingApp(
        MSXAntiPhishingEditPage(
          isUpdate: false,
          faCheckId: 'check-fail',
          faResultId: 'result-fail',
          request: MSXRequest(),
          onRefreshUserInfo: () async {},
          onSubmitSuccess: (_, savedCode) {
            navigatedCode = savedCode;
          },
        ),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('anti_phishing_input')), 'Abc1');
      await tester.pump();
      await tester.tap(find.byType(MSXCommonButton));
      await tester.pumpAndSettle();

      expect(navigatedCode, isNull);
      expect(
          tester.widget<MSXCommonButton>(find.byType(MSXCommonButton)).enable,
          isTrue);

      http.failSave = false;
      await tester.tap(find.byType(MSXCommonButton));
      await tester.pumpAndSettle();
      expect(navigatedCode, 'Abc1');
    });
  });
}
