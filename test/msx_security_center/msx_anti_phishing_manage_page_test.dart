import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_manage_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

import 'support/anti_phishing_test_support.dart';

void main() {
  initAntiPhishingTestEnv();

  group('MSXAntiPhishingManagePage 管理页与 2FA 显隐', () {
    for (final dark in [false, true]) {
      testWidgets('默认脱敏展示，点击眼睛经 2FA 后显示明文，再点击直接隐藏 dark=$dark', (tester) async {
        final http = FakeAntiPhishingHttp(antiFishingCode: 'w12345');
        addTearDown(http.dispose);
        final observer = LifecycleObserver();
        addTearDown(observer.dispose);
        var faCalls = 0;
        String? faBizPassed;
        String? returnFaResult = 'fa-view-ok';

        await tester.pumpWidget(wrapAntiPhishingApp(
          MSXAntiPhishingManagePage(
            initialCode: 'w12345',
            request: MSXRequest(),
            onRequest2Fa: (_, bizType, model) async {
              faCalls++;
              faBizPassed = bizType.value;
              return returnFaResult;
            },
          ),
          dark: dark,
          observers: [observer],
        ));
        await tester.pumpAndSettle();

        expect(find.text('w****'), findsOneWidget);
        expect(find.text('w12345'), findsNothing);

        // 2FA 取消时不显示明文
        returnFaResult = null;
        await tester
            .tap(find.byKey(const Key('anti_phishing_visibility_toggle')));
        await tester.pumpAndSettle();
        expect(faCalls, 1);
        expect(faBizPassed, '22');
        expect(find.text('w****'), findsOneWidget);
        expect(find.text('w12345'), findsNothing);

        // 2FA 成功时显示明文
        returnFaResult = 'fa-view-ok';
        await tester
            .tap(find.byKey(const Key('anti_phishing_visibility_toggle')));
        await tester.pumpAndSettle();
        expect(faCalls, 2);
        expect(find.text('w12345'), findsOneWidget);

        // 再次点击直接隐藏，不再拉起 2FA
        await tester
            .tap(find.byKey(const Key('anti_phishing_visibility_toggle')));
        await tester.pumpAndSettle();
        expect(faCalls, 2);
        expect(find.text('w****'), findsOneWidget);
      });
    }

    testWidgets('点击更改防钓鱼码完成 2FA 后跳转编辑页并携带凭据', (tester) async {
      final http = FakeAntiPhishingHttp(antiFishingCode: 'w12345');
      addTearDown(http.dispose);
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      String? capturedCheckId;
      String? capturedResultId;

      await tester.pumpWidget(wrapAntiPhishingApp(
        MSXAntiPhishingManagePage(
          initialCode: 'w12345',
          request: MSXRequest(),
          onRequest2Fa: (_, bizType, model) async {
            expect(bizType, MSXFaBizType.updateAntiPhishingCode);
            return 'fa-update-res';
          },
          onNavigateToEdit: (_,
              {required faCheckId, required faResultId}) async {
            capturedCheckId = faCheckId;
            capturedResultId = faResultId;
            return true;
          },
        ),
        observers: [observer],
      ));
      await tester.pumpAndSettle();

      http.antiFishingCode = 'Z999';
      await tester.tap(find.byType(MSXCommonButton));
      await tester.pumpAndSettle();

      expect(capturedCheckId, 'check-999');
      expect(capturedResultId, 'fa-update-res');
      expect(find.text('Z****'), findsOneWidget);
    });
  });
}
