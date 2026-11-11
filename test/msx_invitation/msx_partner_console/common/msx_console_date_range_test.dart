import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import '../msx_console_test_app.dart';

final _now = DateTime(2026, 10, 26, 15, 30);
DateTime _fixedNow() => _now;

CupertinoPicker _wheel(WidgetTester tester, Key key) =>
    tester.widget<CupertinoPicker>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(CupertinoPicker),
      ),
    );

int _selectedIndex(WidgetTester tester, Key key) =>
    _wheel(tester, key).scrollController!.selectedItem;

int? _itemCount(WidgetTester tester, Key key) =>
    _wheel(tester, key).childDelegate.estimatedChildCount;

Future<void> _scrollTo(WidgetTester tester, Key key, int index) async {
  _wheel(tester, key).scrollController!.jumpToItem(index);
  await tester.pumpAndSettle();
}

/// 打开快捷列表并选择「自定义」，进入日期滚轮面板（默认近 30 天）。
Future<List<MSXConsoleDateRange?>> _openCustomPanel(
  WidgetTester tester,
) async {
  await setUpConsoleTest(tester);
  final results = <MSXConsoleDateRange?>[];
  await pumpConsoleApp(
    tester,
    _Host(current: const MSXConsoleDateRange.all(), onResult: results.add),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(MSXPopupFilter.itemKey(MSXConsoleDatePreset.custom.name)),
  );
  await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
  await tester.pumpAndSettle();
  return results;
}

class _Host extends StatelessWidget {
  const _Host({required this.current, required this.onResult});

  final MSXConsoleDateRange current;
  final ValueChanged<MSXConsoleDateRange?> onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async => onResult(
            await pickMSXConsoleDateRange(
              context,
              current: current,
              now: _fixedNow,
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );
  }
}

void main() {
  group('时间范围模型', () {
    test('近 N 天包含今天，按当地日期截断时分秒', () {
      final range = MSXConsoleDateRange.preset(
        MSXConsoleDatePreset.last7Days,
        now: _now,
      );
      expect(range.start, DateTime(2026, 10, 20));
      expect(range.end, DateTime(2026, 10, 26));

      final today = MSXConsoleDateRange.preset(
        MSXConsoleDatePreset.today,
        now: _now,
      );
      expect(today.start, today.end);
    });

    test('近 30 天跨月计算正确', () {
      final range = MSXConsoleDateRange.preset(
        MSXConsoleDatePreset.last30Days,
        now: DateTime(2026, 3, 1),
      );
      expect(range.start, DateTime(2026, 1, 31));
      expect(range.end, DateTime(2026, 3, 1));
    });

    test('全部时间没有起止日期', () {
      const range = MSXConsoleDateRange.all();
      expect(range.isAll, isTrue);
      expect(range.start, isNull);
      expect(range.end, isNull);
    });

    test('自定义范围开始晚于结束时自动交换', () {
      final range = MSXConsoleDateRange.custom(
        DateTime(2026, 10, 26),
        DateTime(2026, 9, 27),
      );
      expect(range.start, DateTime(2026, 9, 27));
      expect(range.end, DateTime(2026, 10, 26));
    });

    test('草稿修改一端时保证开始不晚于结束', () {
      final draft = MSXConsoleDateRangeDraft(
        DateTime(2026, 9, 27),
        DateTime(2026, 10, 26),
      );
      draft.updateStart(DateTime(2026, 11, 1));
      expect(draft.start, DateTime(2026, 11, 1));
      expect(draft.end, DateTime(2026, 11, 1));

      draft.updateEnd(DateTime(2026, 8, 1));
      expect(draft.start, DateTime(2026, 8, 1));
      expect(draft.end, DateTime(2026, 8, 1));
    });

    testWidgets('快捷范围展示对应名称，自定义展示起止日期', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const Scaffold());
      final l10n = consoleL10n(tester);

      expect(const MSXConsoleDateRange.all().label(l10n), l10n.all_time);
      expect(
        MSXConsoleDateRange.preset(MSXConsoleDatePreset.last90Days, now: _now)
            .label(l10n),
        l10n.last_three_month,
      );
      expect(
        MSXConsoleDateRange.custom(
                DateTime(2026, 9, 27), DateTime(2026, 10, 26))
            .label(l10n),
        '2026-09-27 ~ 2026-10-26',
      );
    });
  });

  group('时间范围选择', () {
    testWidgets('选择快捷范围后直接返回对应范围', (tester) async {
      await setUpConsoleTest(tester);
      final results = <MSXConsoleDateRange?>[];
      await pumpConsoleApp(
        tester,
        _Host(current: const MSXConsoleDateRange.all(), onResult: results.add),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(MSXPopupFilter.itemKey(MSXConsoleDatePreset.last7Days.name)),
      );
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();

      expect(
        results.single,
        MSXConsoleDateRange.preset(MSXConsoleDatePreset.last7Days, now: _now),
      );
    });

    testWidgets('选择自定义后打开数字滚轮，默认近 30 天，可切换起止页签', (tester) async {
      final results = await _openCustomPanel(tester);

      expect(find.byType(MSXConsoleDateRangePanel), findsOneWidget);
      expect(find.byType(CupertinoDatePicker), findsNothing);
      expect(find.text('2026-09-27'), findsOneWidget);
      expect(find.text('2026-10-26'), findsOneWidget);
      // 开始页签：滚轮定位到 2026 / 09 / 27，月、日补两位且不带单位
      expect(find.text('2026'), findsOneWidget);
      expect(find.text('09'), findsOneWidget);
      expect(find.text('27'), findsOneWidget);
      expect(find.textContaining('年'), findsNothing);
      const yearKey = MSXConsoleDateRangePanel.yearWheelKey;
      expect(_selectedIndex(tester, yearKey), 2026 - 1970);
      expect(_itemCount(tester, yearKey), 2026 - 1970 + 1);

      await tester.tap(find.byKey(MSXConsoleDateRangePanel.endTabKey));
      await tester.pumpAndSettle();
      // 结束页签：定位到今天，今年的月份只到 10 月，本月只到 26 日
      expect(_selectedIndex(tester, yearKey), 2026 - 1970);
      expect(_selectedIndex(tester, MSXConsoleDateRangePanel.monthWheelKey), 9);
      expect(_selectedIndex(tester, MSXConsoleDateRangePanel.dayWheelKey), 25);
      expect(_itemCount(tester, MSXConsoleDateRangePanel.monthWheelKey), 10);
      expect(_itemCount(tester, MSXConsoleDateRangePanel.dayWheelKey), 26);

      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(
        results.single,
        MSXConsoleDateRange.custom(
            DateTime(2026, 9, 27), DateTime(2026, 10, 26)),
      );
    });

    testWidgets('切换月份时日期截断到当月最后一天，闰年二月为 29 日', (tester) async {
      await _openCustomPanel(tester);
      const yearKey = MSXConsoleDateRangePanel.yearWheelKey;
      const monthKey = MSXConsoleDateRangePanel.monthWheelKey;
      const dayKey = MSXConsoleDateRangePanel.dayWheelKey;

      await _scrollTo(tester, monthKey, 2);
      await _scrollTo(tester, dayKey, 30);
      expect(find.text('2026-03-31'), findsOneWidget);

      await _scrollTo(tester, monthKey, 1);
      expect(find.text('2026-02-28'), findsOneWidget);
      expect(_itemCount(tester, dayKey), 28);
      expect(_selectedIndex(tester, dayKey), 27);

      await _scrollTo(tester, yearKey, 2024 - 1970);
      await _scrollTo(tester, monthKey, 2);
      await _scrollTo(tester, dayKey, 30);
      await _scrollTo(tester, monthKey, 1);
      expect(find.text('2024-02-29'), findsOneWidget);
      expect(_selectedIndex(tester, dayKey), 28);
    });

    testWidgets('切到今年时月、日截断到今天，不能选未来日期', (tester) async {
      await _openCustomPanel(tester);
      const yearKey = MSXConsoleDateRangePanel.yearWheelKey;
      const monthKey = MSXConsoleDateRangePanel.monthWheelKey;
      const dayKey = MSXConsoleDateRangePanel.dayWheelKey;

      await _scrollTo(tester, yearKey, 2025 - 1970);
      await _scrollTo(tester, monthKey, 11);
      await _scrollTo(tester, dayKey, 30);
      expect(find.text('2025-12-31'), findsOneWidget);
      expect(_itemCount(tester, monthKey), 12);

      await _scrollTo(tester, yearKey, 2026 - 1970);
      // 开始日期截断为今天，与结束日期相同
      expect(find.text('2026-10-26'), findsNWidgets(2));
      expect(_itemCount(tester, monthKey), 10);
      expect(_selectedIndex(tester, monthKey), 9);
      expect(_itemCount(tester, dayKey), 26);
      expect(_selectedIndex(tester, dayKey), 25);
    });

    testWidgets('滚到最早可选 1970-01-01，确定后返回该范围', (tester) async {
      final results = await _openCustomPanel(tester);

      await _scrollTo(tester, MSXConsoleDateRangePanel.yearWheelKey, 0);
      await _scrollTo(tester, MSXConsoleDateRangePanel.monthWheelKey, 0);
      await _scrollTo(tester, MSXConsoleDateRangePanel.dayWheelKey, 0);
      expect(find.text('1970-01-01'), findsOneWidget);
      expect(find.text('1970'), findsOneWidget);

      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(
        results.single,
        MSXConsoleDateRange.custom(
            DateTime(1970, 1, 1), DateTime(2026, 10, 26)),
      );
    });

    testWidgets('关闭快捷列表返回 null', (tester) async {
      await setUpConsoleTest(tester);
      final results = <MSXConsoleDateRange?>[];
      await pumpConsoleApp(
        tester,
        _Host(current: const MSXConsoleDateRange.all(), onResult: results.add),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(results, [null]);
    });
  });
}
