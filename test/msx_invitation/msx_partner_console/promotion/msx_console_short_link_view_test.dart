import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_short_link_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_create_short_link_sheet.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import '../msx_console_test_app.dart';
import 'msx_console_promotion_test_helpers.dart';

void main() {
  tearDown(Get.reset);

  group('短链接', () {
    testWidgets('没有短链接时展示空状态和创建引导', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleShortLinkView(onPerformance: () {})),
      );
      final l10n = consoleL10n(tester);
      expect(find.byKey(MSXConsoleShortLinkView.emptyKey), findsOneWidget);
      expect(find.text(l10n.partner_console_short_link_empty_hint),
          findsOneWidget);
    });

    testWidgets('创建短链接：目标链接不合法或与短链接不同域名时标红，修正后创建并展示在表格中', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleShortLinkView(onPerformance: () {})),
      );
      final l10n = consoleL10n(tester);

      await tester.tap(find.byKey(MSXConsoleShortLinkView.createKey));
      await tester.pumpAndSettle();
      expect(promotionConfirmButton(tester).enabled, isFalse);
      expect(find.text('https://test.msxzcun.click/pro/'), findsOneWidget);

      await tester.tap(find.byKey(MSXCreateShortLinkSheet.inviteCodeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXPopupFilter.itemKey('JW1SDU')));
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();

      await tester.enterText(
          promotionField(MSXCreateShortLinkSheet.nameKey), '活动邀请');
      await tester.enterText(
          promotionField(MSXCreateShortLinkSheet.suffixKey), 'msx2026');
      await tester.enterText(
          promotionField(MSXCreateShortLinkSheet.targetKey), 'msx');
      await tester.pump();
      expect(promotionConfirmButton(tester).enabled, isTrue);

      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pump();
      expect(
          find.text(l10n.partner_console_target_link_invalid), findsOneWidget);

      // 与 Web 一致：目标链接必须与短链接同域名
      await tester.enterText(
        promotionField(MSXCreateShortLinkSheet.targetKey),
        'https://www.msx.com/act',
      );
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pump();
      expect(find.byType(MSXCreateShortLinkSheet), findsOneWidget);
      expect(
          find.text(l10n.partner_console_target_link_invalid), findsOneWidget);

      await tester.enterText(
        promotionField(MSXCreateShortLinkSheet.targetKey),
        'https://test.msxzcun.click/act',
      );
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();

      expect(find.byType(MSXCreateShortLinkSheet), findsNothing);
      expect(find.text('活动邀请'), findsOneWidget);
      expect(
          find.text('https://test.msxzcun.click/pro/MSX2026'), findsOneWidget);
    });
  });
}
