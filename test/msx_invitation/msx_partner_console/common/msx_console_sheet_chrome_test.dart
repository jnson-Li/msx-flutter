import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_invite_share.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

import '../msx_console_test_app.dart';

const _code = 'JW1SDU';
const _link = 'https://example.com/zh-CN/accounts/register?ref=JW1SDU';

/// 每类后台弹窗的打开方式，覆盖所有基于 MSXModal 的弹窗。
final Map<String, Future<void> Function(BuildContext context)> _sheets = {
  '邀请好友': (context) =>
      showMSXDashboardInviteShare(context, code: _code, link: _link),
  '邀请二维码': (context) =>
      showMSXDashboardInviteQr(context, code: _code, link: _link),
  '表单弹窗': (context) => showMSXConsoleTextSheet(
        context,
        title: '备注',
        label: '备注',
        hint: '请输入备注',
      ),
  '筛选面板': (context) => showMSXConsoleKeywordFilterSheet(
        context,
        title: '筛选',
        initial: const MSXConsoleKeywordFilter(),
        keywordLabel: 'UID',
        keywordHint: '请输入 UID',
      ),
  '单选面板': (context) => showMSXConsoleSelectSheet(
        context,
        title: '类型',
        options: const [
          MSXConsoleOption(id: 'all', label: '全部'),
          MSXConsoleOption(id: 'spot', label: '现货'),
        ],
        defaultId: 'all',
      ),
  '时间范围': (context) => showMSXConsoleDateRangeSheet(
        context,
        initial: const MSXConsoleDateRange.all(),
        now: () => DateTime(2026, 10, 26),
      ),
};

class _Host extends StatelessWidget {
  const _Host({required this.open});

  final Future<void> Function(BuildContext context) open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => open(context),
          child: const Text('open'),
        ),
      ),
    );
  }
}

void main() {
  for (final entry in _sheets.entries) {
    testWidgets('${entry.key}：顶部有拖拽横条、没有右上角关闭，点遮罩可关闭', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, _Host(open: entry.value));

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(MSXModal), findsOneWidget);
      expectConsoleSheetChrome();
      final sheetTop = tester.getTopLeft(find.byType(MSXModal)).dy;
      final handleTop =
          tester.getTopLeft(find.byKey(MSXModal.dragHandleKey)).dy;
      expect(handleTop - sheetTop, MSXModal.dragHandleTopSpacing);

      await dismissConsoleSheetByBarrier(tester);
      expect(find.byType(MSXModal), findsNothing);
    });
  }
}
