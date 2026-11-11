import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';

import '../msx_console_test_app.dart';

/// 模拟列表页：筛选条件存在父级，重置时把关键词清空。
class _Host extends StatefulWidget {
  const _Host({required this.log});

  final List<String> log;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String keyword = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MSXConsoleFilterBar(
        searchHint: '请输入 UID',
        keyword: keyword,
        timeLabel: '全部时间',
        onTimeTap: () => widget.log.add('time'),
        onSearch: (value) {
          widget.log.add('search:$value');
          setState(() => keyword = value);
        },
        onReset: () {
          widget.log.add('reset');
          setState(() => keyword = '');
        },
        onFilter: () => widget.log.add('filter'),
      ),
    );
  }
}

void main() {
  testWidgets('提交搜索时回调去掉首尾空格的关键词', (tester) async {
    await setUpConsoleTest(tester);
    final log = <String>[];
    await pumpConsoleApp(tester, _Host(log: log));

    await tester.enterText(
        find.byKey(MSXConsoleSearchField.inputKey), ' 1001 ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    expect(log, ['search:1001']);
  });

  testWidgets('重置后输入框同步清空', (tester) async {
    await setUpConsoleTest(tester);
    final log = <String>[];
    await pumpConsoleApp(tester, _Host(log: log));

    await tester.enterText(find.byKey(MSXConsoleSearchField.inputKey), '1001');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.tap(find.byKey(MSXConsoleFilterBar.resetKey));
    await tester.pump();

    final field = tester.widget<TextField>(
      find.byKey(MSXConsoleSearchField.inputKey),
    );
    expect(field.controller!.text, isEmpty);
    expect(log, ['search:1001', 'reset']);
  });

  testWidgets('清除按钮清空关键词并按空关键词查询', (tester) async {
    await setUpConsoleTest(tester);
    final log = <String>[];
    await pumpConsoleApp(tester, _Host(log: log));

    expect(find.byKey(MSXConsoleSearchField.clearKey), findsNothing);
    await tester.enterText(find.byKey(MSXConsoleSearchField.inputKey), '88');
    await tester.pump();
    await tester.tap(find.byKey(MSXConsoleSearchField.clearKey));
    await tester.pump();

    expect(log, ['search:']);
    expect(find.byKey(MSXConsoleSearchField.clearKey), findsNothing);
  });

  testWidgets('时间入口和筛选按钮触发各自回调', (tester) async {
    await setUpConsoleTest(tester);
    final log = <String>[];
    await pumpConsoleApp(tester, _Host(log: log));
    final l10n = consoleL10n(tester);

    expect(find.text('全部时间'), findsOneWidget);
    expect(find.text(l10n.reset), findsOneWidget);
    expect(find.text(l10n.screen), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleFilterBar.timeKey));
    await tester.tap(find.byKey(MSXConsoleFilterBar.filterKey));
    expect(log, ['time', 'filter']);
  });

  testWidgets('不传时间和筛选回调时隐藏对应入口', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleFilterBar(
          searchHint: '请输入 UID',
          onSearch: (_) {},
          onReset: () {},
        ),
      ),
    );
    expect(find.byKey(MSXConsoleFilterBar.timeKey), findsNothing);
    expect(find.byKey(MSXConsoleFilterBar.filterKey), findsNothing);
    expect(find.byKey(MSXConsoleFilterBar.resetKey), findsOneWidget);
  });
}
