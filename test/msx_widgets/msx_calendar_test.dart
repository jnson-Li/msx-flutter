import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_calendar_dates.dart';

/// 本地 2026-10-19 12:00。日历日固定，不随运行机器的时区改变。
final _october19Local = DateTime(2026, 10, 19, 12);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('zh_CN');
    await initializeDateFormatting('zh_TW');
    await initializeDateFormatting('en');
    await initializeDateFormatting('ja');
    await initializeDateFormatting('ko');
  });

  group('MSXCalendarDates', () {
    test('uses the device timezone calendar day', () {
      // 2026-10-19 16:00 UTC 在东八区已经是 10 月 20 日，美东仍是 10 月 19 日。
      // 断言跟设备本地日期走，运行在不同时区时期望值也跟着变。
      final utcInstant = DateTime.utc(2026, 10, 19, 16);
      expect(
        MSXCalendarDates.localDate(utcInstant),
        MSXCalendarDates.dateOnly(utcInstant.toLocal()),
      );
      // 本地构造的时刻直接使用它自己的年月日。
      expect(
        MSXCalendarDates.localDate(DateTime(2026, 11, 1, 0, 30)),
        DateTime(2026, 11, 1),
      );
      expect(
        MSXCalendarDates.localDate(DateTime(2026, 1, 15, 4, 30)),
        DateTime(2026, 1, 15),
      );
      expect(
        MSXCalendarDates.localDate(_october19Local),
        DateTime(2026, 10, 19),
      );
    });

    test('builds October 2026 from Sunday with the previous month leading days',
        () {
      final weeks = MSXCalendarDates.monthWeeks(DateTime(2026, 10, 1));

      expect(weeks, hasLength(5));
      expect(
        weeks.first.map((day) => day.day).toList(),
        [27, 28, 29, 30, 1, 2, 3],
      );
      expect(weeks.first.first, DateTime(2026, 9, 27));
      expect(
        weeks[3].map((day) => day.day).toList(),
        [18, 19, 20, 21, 22, 23, 24],
      );
      expect(weeks.last.last, DateTime(2026, 10, 31));
      expect(weeks.last.any((day) => day.month == 11), isFalse);
    });

    test('includes trailing days and exact February weeks', () {
      final march = MSXCalendarDates.monthWeeks(DateTime(2026, 3, 1));
      expect(march.first.first, DateTime(2026, 3, 1));
      expect(march.last.last, DateTime(2026, 4, 4));

      final february = MSXCalendarDates.monthWeeks(DateTime(2026, 2, 1));
      expect(february, hasLength(4));
      expect(february.first.first, DateTime(2026, 2, 1));
      expect(february.last.last, DateTime(2026, 2, 28));
    });

    test('localizes weekday labels and year-month titles', () {
      expect(
        MSXCalendarDates.weekdayLabels('zh_CN'),
        ['日', '一', '二', '三', '四', '五', '六'],
      );
      expect(
        MSXCalendarDates.weekdayLabels('ja'),
        ['日', '月', '火', '水', '木', '金', '土'],
      );
      expect(
        MSXCalendarDates.weekdayLabels('ko'),
        ['일', '월', '화', '수', '목', '금', '토'],
      );
      expect(
        MSXCalendarDates.weekdayLabels('en'),
        ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
      );
      expect(
        MSXCalendarDates.titleParts(DateTime(2026, 10, 1), 'zh_CN'),
        ['2026年', '10月'],
      );
      expect(
        MSXCalendarDates.titleParts(DateTime(2026, 10, 1), 'zh_TW'),
        ['2026年', '10月'],
      );
      expect(
        MSXCalendarDates.titleParts(DateTime(2026, 10, 1), 'ja'),
        ['2026年', '10月'],
      );
      expect(
        MSXCalendarDates.titleParts(DateTime(2026, 10, 1), 'ko'),
        ['2026년', '10월'],
      );
      expect(
        MSXCalendarDates.titleParts(DateTime(2026, 10, 1), 'en'),
        ['October 2026'],
      );
    });
  });

  testWidgets('selects the device-local today in week view by default',
      (tester) async {
    await _pumpCalendar(tester, now: () => _october19Local);

    expect(find.text('2026年'), findsOneWidget);
    expect(find.text('10月'), findsOneWidget);
    expect(find.text('日'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('17'), findsNothing);
    expect(find.text('25'), findsNothing);
    expect(find.text('27'), findsNothing);
    expect(
      _dayColor(tester, DateTime(2026, 10, 19)),
      MSXColors.light().btnPrimary,
    );
    expect(
      _dayText(tester, DateTime(2026, 10, 19)).style?.color,
      MSXColors.light().textInverseMain,
    );
    expect(
      _dayText(tester, DateTime(2026, 10, 18)).style?.color,
      MSXColors.light().textFirst,
    );
    expect(
      _caretAsset(tester, MSXCalendar.toggleKey),
      'assets/images/icon/arrow_down_s_line.svg',
    );
  });

  testWidgets('gray adjacent-month dates stay muted until tapped, then jump',
      (tester) async {
    final selected = <DateTime>[];
    final months = <DateTime>[];
    await _pumpCalendar(
      tester,
      now: () => _october19Local,
      onSelectedDateChanged: selected.add,
      onDisplayedMonthChanged: months.add,
    );
    await tester.tap(find.byKey(MSXCalendar.toggleKey));
    await tester.pumpAndSettle();

    expect(
      _dayColor(tester, DateTime(2026, 9, 27)),
      MSXColors.light().containerDisable,
    );

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 9, 27))));
    await tester.pump();

    expect(selected, [DateTime(2026, 9, 27)]);
    expect(months, [DateTime(2026, 9)]);
    expect(find.text('9月'), findsOneWidget);
    expect(find.text('10月'), findsNothing);
    expect(
      _dayColor(tester, DateTime(2026, 9, 27)),
      MSXColors.light().btnPrimary,
    );
    expect(
      _dayColor(tester, DateTime(2026, 10, 1)),
      MSXColors.light().containerDisable,
    );

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 10, 1))));
    await tester.pump();

    expect(selected.last, DateTime(2026, 10, 1));
    expect(months.last, DateTime(2026, 10));
    expect(find.text('10月'), findsOneWidget);
    expect(
      _dayColor(tester, DateTime(2026, 10, 1)),
      MSXColors.light().btnPrimary,
    );
  });

  testWidgets('gray dates in a spanning week jump to that week and month',
      (tester) async {
    await _pumpCalendar(tester, now: () => _october19Local);

    await tester.tap(find.byKey(MSXCalendar.toggleKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 10, 1))));
    await tester.pump();
    await tester.tap(find.byKey(MSXCalendar.toggleKey));
    await tester.pumpAndSettle();

    expect(find.text('27'), findsOneWidget);
    expect(
      _dayColor(tester, DateTime(2026, 9, 27)),
      MSXColors.light().containerDisable,
    );
    expect(find.text('10月'), findsOneWidget);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 9, 27))));
    await tester.pumpAndSettle();

    expect(find.text('9月'), findsOneWidget);
    expect(find.text('27'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsNothing);
    expect(
      _dayColor(tester, DateTime(2026, 9, 27)),
      MSXColors.light().btnPrimary,
    );
    expect(
      _dayColor(tester, DateTime(2026, 10, 3)),
      MSXColors.light().containerDisable,
    );
  });

  testWidgets('expands the default week into the month and collapses back',
      (tester) async {
    await _pumpCalendar(tester, now: () => _october19Local);

    expect(find.text('18'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('27'), findsNothing);
    expect(
      _caretAsset(tester, MSXCalendar.toggleKey),
      'assets/images/icon/arrow_down_s_line.svg',
    );

    await tester.tap(find.byKey(MSXCalendar.toggleKey));
    await tester.pumpAndSettle();

    expect(find.text('27'), findsNWidgets(2));
    expect(
      _dayColor(tester, DateTime(2026, 9, 27)),
      MSXColors.light().containerDisable,
    );
    expect(
      _caretAsset(tester, MSXCalendar.toggleKey),
      'assets/images/icon/arrow_up_s_line.svg',
    );
    expect(
      _caretAsset(tester, MSXCalendar.titleKey),
      'assets/images/icon/arrow_down_s_line.svg',
    );

    await tester.tap(find.byKey(MSXCalendar.toggleKey));
    await tester.pumpAndSettle();

    expect(find.text('18'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('17'), findsNothing);
    expect(find.text('25'), findsNothing);
    expect(find.text('27'), findsNothing);
    expect(
      _caretAsset(tester, MSXCalendar.toggleKey),
      'assets/images/icon/arrow_down_s_line.svg',
    );
  });

  testWidgets('uses English month order and dark theme colors', (tester) async {
    await _pumpCalendar(
      tester,
      locale: const Locale('en'),
      dark: true,
      now: () => _october19Local,
    );

    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('日'), findsNothing);
    expect(find.text('10月'), findsNothing);
    await tester.tap(find.byKey(MSXCalendar.toggleKey));
    await tester.pumpAndSettle();
    expect(
      _dayColor(tester, DateTime(2026, 10, 19)),
      MSXColors.dark().btnPrimary,
    );
    expect(
      _dayText(tester, DateTime(2026, 10, 19)).style?.color,
      MSXColors.dark().textInverseMain,
    );
    expect(
      _dayColor(tester, DateTime(2026, 9, 27)),
      MSXColors.dark().containerDisable,
    );
  });

  testWidgets('follows a controlled selected date into its month',
      (tester) async {
    var selected = DateTime(2026, 10, 19);
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: _delegates,
          supportedLocales: _locales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    MSXCalendar(
                      now: () => _october19Local,
                      selectedDate: selected,
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => selected = DateTime(2026, 11, 3)),
                      child: const Text('next-month'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      _dayColor(tester, DateTime(2026, 10, 19)),
      MSXColors.light().btnPrimary,
    );

    await tester.tap(find.text('next-month'));
    await tester.pumpAndSettle();

    expect(find.text('11月'), findsOneWidget);
    expect(
      _dayColor(tester, DateTime(2026, 11, 3)),
      MSXColors.light().btnPrimary,
    );
    expect(
        find.byKey(MSXCalendar.dayKey(DateTime(2026, 10, 19))), findsNothing);
  });

  testWidgets('changes the displayed month from the title picker',
      (tester) async {
    final months = <DateTime>[];
    await _pumpCalendar(
      tester,
      now: () => _october19Local,
      onDisplayedMonthChanged: months.add,
    );

    await tester.tap(find.byKey(MSXCalendar.titleKey));
    await tester.pumpAndSettle();

    expect(find.byKey(MSXCalendar.monthPickerKey), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('2027年'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MSXCalendar.monthKey(2027, 1)));
    await tester.pumpAndSettle();

    expect(months, [DateTime(2027, 1)]);
    expect(find.text('2027年'), findsOneWidget);
    expect(find.text('1月'), findsOneWidget);
    expect(find.text('10月'), findsNothing);
    expect(
        find.byKey(MSXCalendar.dayKey(DateTime(2027, 1, 1))), findsOneWidget);
    expect(
        find.byKey(MSXCalendar.dayKey(DateTime(2026, 10, 19))), findsNothing);
  });
}

const _delegates = <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

const _locales = <Locale>[
  Locale('en'),
  Locale('ja'),
  Locale('ko'),
  Locale('zh', 'CN'),
  Locale('zh', 'TW'),
];

Future<void> _pumpCalendar(
  WidgetTester tester, {
  Locale locale = const Locale('zh', 'CN'),
  bool dark = false,
  DateTime Function()? now,
  DateTime? selectedDate,
  ValueChanged<DateTime>? onSelectedDateChanged,
  ValueChanged<DateTime>? onDisplayedMonthChanged,
}) {
  return tester
      .pumpWidget(
        MSXAppTheme(
          theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: _delegates,
            supportedLocales: _locales,
            home: Scaffold(
              body: MSXCalendar(
                now: now,
                selectedDate: selectedDate,
                onSelectedDateChanged: onSelectedDateChanged,
                onDisplayedMonthChanged: onDisplayedMonthChanged,
              ),
            ),
          ),
        ),
      )
      .then((_) => tester.pumpAndSettle());
}

Color? _dayColor(WidgetTester tester, DateTime day) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byKey(MSXCalendar.dayKey(day)),
      matching: find.byType(Container),
    ),
  );
  return (container.decoration! as BoxDecoration).color;
}

Text _dayText(WidgetTester tester, DateTime day) {
  return tester.widget<Text>(
    find.descendant(
      of: find.byKey(MSXCalendar.dayKey(day)),
      matching: find.byType(Text),
    ),
  );
}

String _caretAsset(WidgetTester tester, Key key) {
  final svg = tester.widget<SvgPicture>(
    find.descendant(
      of: find.byKey(key),
      matching: find.byType(SvgPicture),
    ),
  );
  final loader = svg.bytesLoader;
  expect(loader, isA<SvgAssetLoader>());
  return (loader as SvgAssetLoader).assetName;
}
