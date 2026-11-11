import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

import '../msx_console_test_app.dart';

/// 测试用筛选条件：UID + 类型。
class _Filter {
  const _Filter({this.uid = '', this.type});

  final String uid;
  final String? type;

  _Filter copyWith({String? uid, String? type}) =>
      _Filter(uid: uid ?? this.uid, type: type ?? this.type);
}

class _Host extends StatelessWidget {
  const _Host({required this.initial, required this.onResult});

  final _Filter initial;
  final ValueChanged<_Filter?> onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async {
            final result = await showMSXConsoleFilterSheet<_Filter>(
              context,
              title: '佣金筛选',
              initial: initial,
              defaultValue: const _Filter(),
              builder: (context, value, onChanged) => Column(
                children: [
                  MSXConsoleFilterField(
                    label: 'UID',
                    child: MSXConsoleFilterInput(
                      key: const Key('uid'),
                      hint: '请输入 UID',
                      value: value.uid,
                      onChanged: (uid) => onChanged(value.copyWith(uid: uid)),
                    ),
                  ),
                  MSXConsoleFilterField(
                    label: '类型',
                    child: MSXConsoleFilterSelectBox(
                      key: const Key('type'),
                      text: value.type,
                      hint: '请选择',
                      onTap: () => onChanged(value.copyWith(type: '合约返佣')),
                    ),
                  ),
                ],
              ),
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
  testWidgets('修改字段后点搜索返回新的筛选条件', (tester) async {
    await setUpConsoleTest(tester);
    final results = <_Filter?>[];
    await pumpConsoleApp(
      tester,
      _Host(initial: const _Filter(), onResult: results.add),
    );
    await _open(tester);
    final l10n = consoleL10n(tester);

    expect(find.text('请选择'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('uid')).last, '10001');
    await tester.pump();
    await tester.tap(find.byKey(const Key('type')));
    await tester.pump();
    expect(find.text('合约返佣'), findsOneWidget);
    expect(find.text(l10n.jc_search), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
    await tester.pumpAndSettle();
    expect(results.single?.uid, '10001');
    expect(results.single?.type, '合约返佣');
  });

  testWidgets('重置恢复默认条件并清空输入框，不关闭面板', (tester) async {
    await setUpConsoleTest(tester);
    final results = <_Filter?>[];
    await pumpConsoleApp(
      tester,
      _Host(
        initial: const _Filter(uid: '888', type: '现货返佣'),
        onResult: results.add,
      ),
    );
    await _open(tester);
    expect(find.text('888'), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleSheetFooter.resetKey));
    await tester.pump();
    expect(find.text('888'), findsNothing);
    expect(find.text('请选择'), findsOneWidget);
    expect(find.byType(MSXConsoleFilterPanel<_Filter>), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
    await tester.pumpAndSettle();
    expect(results.single?.uid, '');
    expect(results.single?.type, isNull);
  });

  testWidgets('点遮罩关闭面板返回 null', (tester) async {
    await setUpConsoleTest(tester);
    final results = <_Filter?>[];
    await pumpConsoleApp(
      tester,
      _Host(initial: const _Filter(), onResult: results.add),
    );
    await _open(tester);
    expectConsoleSheetChrome();
    await tester.enterText(find.byKey(const Key('uid')).last, '1');
    await dismissConsoleSheetByBarrier(tester);
    expect(results, [null]);
  });

  testWidgets('下拉面板关闭返回 null', (tester) async {
    await setUpConsoleTest(tester);
    final results = <_Filter?>[];
    await pumpConsoleApp(
      tester,
      _Host(initial: const _Filter(), onResult: results.add),
    );
    await _open(tester);
    await tester.drag(
      find.byKey(MSXModal.dragHandleKey),
      const Offset(0, 600),
    );
    await tester.pumpAndSettle();
    expect(results, [null]);
  });
}
