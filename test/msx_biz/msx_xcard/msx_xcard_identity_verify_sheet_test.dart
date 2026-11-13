import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_identity_verify_sheet.dart';

Widget _buildHostApp(Widget home) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: home),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  group('MSXXCardIdentityVerifySheet & MSXXCardDocumentTypeSheet 弹窗测试', () {
    testWidgets('未 KYC 身份验证引导弹窗展示标题、条件清单并响应去认证回调', (tester) async {
      bool confirmed = false;
      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showXCardIdentityVerifySheet(
                ctx,
                onConfirm: () => confirmed = true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('开卡前需完成身份验证'), findsOneWidget);
      expect(find.text('验证仅需一次，约需 3–5 分钟。'), findsOneWidget);
      expect(
        find.text('您提交的身份信息仅用于合规身份核验，并按相关法律法规加密存储。'),
        findsOneWidget,
      );
      expect(find.text('稍后再说'), findsOneWidget);
      expect(find.text('去认证'), findsOneWidget);

      await tester
          .tap(find.byKey(const Key('xcard_identity_verify_confirm_btn')));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
    });

    testWidgets('证件类型选择弹窗对齐 Web 四类枚举，未预选时确定按钮禁用且仅香港籍开放 HKID',
        (tester) async {
      String? selectedResult;
      String currentNationality = 'HK';
      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                selectedResult = await showXCardDocumentTypeSheet(
                  ctx,
                  nationalityCode: currentNationality,
                  initialType: '',
                );
              },
              child: const Text('open_doc'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_doc'));
      await tester.pumpAndSettle();

      expect(find.text('护照'), findsOneWidget);
      expect(find.text('身份证'), findsOneWidget);
      expect(find.text('驾照'), findsOneWidget);
      expect(find.text('HKID'), findsOneWidget);

      // 初始未选择时确定按钮置灰禁用
      final confirmBtnFinder =
          find.byKey(const Key('xcard_doc_type_confirm_btn'));
      expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

      await tester.tap(find.byKey(const Key('xcard_doc_type_option_HK_HKID')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ElevatedButton>(confirmBtnFinder).onPressed,
        isNotNull,
      );

      await tester.tap(confirmBtnFinder);
      await tester.pumpAndSettle();
      expect(selectedResult, 'HK_HKID');

      // 非香港籍仅展示护照/身份证/驾照三项，并返回 GOVERNMENT_ISSUED_ID_CARD / DLN
      currentNationality = 'SG';
      await tester.tap(find.text('open_doc'));
      await tester.pumpAndSettle();
      expect(find.text('护照'), findsOneWidget);
      expect(find.text('身份证'), findsOneWidget);
      expect(find.text('驾照'), findsOneWidget);
      expect(find.text('HKID'), findsNothing);

      await tester.tap(
        find.byKey(
          const Key('xcard_doc_type_option_GOVERNMENT_ISSUED_ID_CARD'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(confirmBtnFinder);
      await tester.pumpAndSettle();
      expect(selectedResult, 'GOVERNMENT_ISSUED_ID_CARD');
    });
  });
}
