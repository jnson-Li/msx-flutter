import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import '../msx_console_test_app.dart';

const _options = [
  MSXConsoleOption(id: 'all', label: '全部'),
  MSXConsoleOption(id: '10000001', label: '示例合伙人 · 10000001'),
  MSXConsoleOption(id: '10000002', label: 'Alice · 10000002'),
];

/// 打开浮层的宿主页，记录浮层的返回值。
class _Host extends StatelessWidget {
  const _Host({required this.onResult, this.selectedId});

  final ValueChanged<String?> onResult;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async {
            final result = await showMSXConsoleSelectSheet(
              context,
              title: '合伙人名称 / UID',
              options: _options,
              selectedId: selectedId,
              defaultId: 'all',
              searchHint: '搜索合伙人名称 / UID',
            );
            onResult(result);
          },
          child: const Text('open'),
        ),
      ),
    );
  }
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('点选后需要点确定才返回选中项', (tester) async {
    await setUpConsoleTest(tester);
    final results = <String?>[];
    await pumpConsoleApp(tester, _Host(onResult: results.add));
    await _open(tester);

    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsOneWidget);
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('10000001')));
    await tester.pump();
    expect(find.byKey(MSXPopupFilter.checkKey('10000001')), findsOneWidget);
    expect(results, isEmpty);

    await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
    await tester.pumpAndSettle();
    expect(results, ['10000001']);
  });

  testWidgets('点遮罩关闭浮层返回 null，不改变原选择', (tester) async {
    await setUpConsoleTest(tester);
    final results = <String?>[];
    await pumpConsoleApp(
      tester,
      _Host(onResult: results.add, selectedId: '10000002'),
    );
    await _open(tester);
    expectConsoleSheetChrome();
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('10000001')));
    await dismissConsoleSheetByBarrier(tester);
    expect(results, [null]);
  });

  testWidgets('重置回到默认选项', (tester) async {
    await setUpConsoleTest(tester);
    final results = <String?>[];
    await pumpConsoleApp(
      tester,
      _Host(onResult: results.add, selectedId: '10000002'),
    );
    await _open(tester);
    expect(find.byKey(MSXPopupFilter.checkKey('10000002')), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleSheetFooter.resetKey));
    await tester.pump();
    expect(find.byKey(MSXPopupFilter.checkKey('all')), findsOneWidget);
    await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
    await tester.pumpAndSettle();
    expect(results, ['all']);
  });

  testWidgets('搜索忽略大小写过滤选项，无匹配时展示暂无数据', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _Host(onResult: (_) {}));
    await _open(tester);

    await tester.enterText(find.byKey(MSXModal.searchKey), 'alice');
    await tester.pump();
    expect(find.byKey(MSXPopupFilter.itemKey('10000002')), findsOneWidget);
    expect(find.byKey(MSXPopupFilter.itemKey('10000001')), findsNothing);

    await tester.enterText(find.byKey(MSXModal.searchKey), 'zzz');
    await tester.pump();
    expect(find.byKey(MSXConsoleSelectPanel.emptyKey), findsOneWidget);
  });
}
