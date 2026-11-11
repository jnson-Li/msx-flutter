import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';

void main() {
  group('MSXNewsPointTimeHelper Tests', () {
    final fixedNow = DateTime(2026, 11, 2, 12, 0, 0);

    // 工具类不再自带任何语言文案，测试用固定占位文案验证分支选择
    String format(dynamic timestamp) =>
        MSXNewsPointTimeHelper.formatArticleTime(
          timestamp,
          now: fixedNow,
          justNowText: 'just-now',
          hoursAgoBuilder: (h) => '$h-hours-ago',
        );

    test('formatArticleTime returns empty string on null or non-positive value',
        () {
      expect(format(null), '');
      expect(format(0), '');
      expect(format('invalid'), '');
    });

    test('diff < 1 hour returns justNowText', () {
      // 30 minutes ago (in milliseconds)
      final time =
          fixedNow.subtract(const Duration(minutes: 30)).millisecondsSinceEpoch;
      expect(format(time), 'just-now');
    });

    test('1 <= diff < 24 hours returns hours ago', () {
      // 5 hours ago
      final time =
          fixedNow.subtract(const Duration(hours: 5)).millisecondsSinceEpoch;
      expect(format(time), '5-hours-ago');
    });

    test('diff >= 24 hours returns standard date format', () {
      // 2 days ago
      final date = DateTime(2026, 10, 31, 10, 15);
      final time = date.millisecondsSinceEpoch;
      expect(format(time), '2026-10-31 10:15');
    });

    test('supports seconds timestamp automatically', () {
      // Seconds timestamp
      final date = DateTime(2026, 10, 31, 10, 15);
      final seconds = date.millisecondsSinceEpoch ~/ 1000;
      expect(format(seconds), '2026-10-31 10:15');
    });
  });

  group('MSXNewsPointTimeHelper feed formats', () {
    setUpAll(() async {
      await initializeDateFormatting();
    });

    int ms(DateTime time) => time.millisecondsSinceEpoch;

    const labels = MSXNewsPointRelativeLabels(
      justNow: 'just-now',
      yesterday: 'Y',
      minutesAgo: _minutes,
      hoursAgo: _hours,
      daysAgo: _days,
    );

    test('clock and absolute formats, invalid input returns empty', () {
      final time = DateTime(2025, 9, 19, 1, 34);
      expect(MSXNewsPointTimeHelper.formatClock(ms(time)), '01:34');
      expect(
          MSXNewsPointTimeHelper.formatAbsolute(ms(time)), '2025-09-19 01:34');
      expect(MSXNewsPointTimeHelper.formatClock('bad'), '');
      expect(MSXNewsPointTimeHelper.formatAbsolute(null), '');
    });

    test('compact covers today, yesterday, same year and cross year', () {
      final now = DateTime(2026, 7, 29, 12);
      String compact(DateTime t) => MSXNewsPointTimeHelper.formatCompact(ms(t),
          now: now, yesterdayText: 'Y');
      expect(compact(DateTime(2026, 7, 29, 0, 5)), '00:05');
      expect(compact(DateTime(2026, 7, 28, 23, 55)), 'Y 23:55');
      expect(compact(DateTime(2026, 7, 27, 9, 34)), '07-27 09:34');
      expect(compact(DateTime(2025, 12, 31, 23, 18)), '2025-12-31 23:18');
      // 未来时间不显示为「今天」
      expect(compact(DateTime(2026, 7, 29, 13)), '2026-07-29 13:00');
    });

    test('compact uses calendar day, not 24h difference', () {
      final now = DateTime(2025, 1, 2, 0, 10);
      expect(
        MSXNewsPointTimeHelper.formatCompact(ms(DateTime(2025, 1, 1, 23, 50)),
            now: now, yesterdayText: 'Y'),
        'Y 23:50',
      );
    });

    test('relative covers minutes, hours, yesterday, days and date', () {
      final now = DateTime(2026, 7, 29, 12);
      String relative(DateTime t) =>
          MSXNewsPointTimeHelper.formatRelative(ms(t),
              now: now, labels: labels, locale: 'en');
      expect(relative(now.subtract(const Duration(seconds: 20))), 'just-now');
      expect(relative(now.add(const Duration(minutes: 5))), 'just-now');
      expect(relative(now.subtract(const Duration(minutes: 5))), '5m');
      expect(relative(now.subtract(const Duration(hours: 4))), '4h');
      expect(relative(DateTime(2026, 7, 28, 10)), 'Y');
      expect(relative(DateTime(2026, 7, 27, 12)), '2d');
      expect(relative(DateTime(2026, 7, 20, 12)), 'Jul 20');
      expect(relative(DateTime(2025, 7, 20, 12)), 'Jul 20, 2025');
    });

    test('relative keeps hours when crossing midnight within 24h', () {
      final now = DateTime(2026, 7, 29, 1);
      expect(
        MSXNewsPointTimeHelper.formatRelative(ms(DateTime(2026, 7, 28, 23)),
            now: now, labels: labels),
        '2h',
      );
    });

    test('group header prefixes yesterday only and localizes date', () {
      final now = DateTime(2026, 6, 9, 12);
      String header(DateTime day,
              {String locale = 'en', bool weekday = false}) =>
          MSXNewsPointTimeHelper.formatGroupHeader(day,
              now: now,
              yesterdayText: 'Y',
              locale: locale,
              withWeekday: weekday);
      expect(header(DateTime(2026, 6, 9)), 'June 9');
      expect(header(DateTime(2026, 6, 8)), 'Y · June 8');
      expect(header(DateTime(2026, 6, 7)), 'June 7');
      expect(header(DateTime(2026, 6, 9), weekday: true), 'Tuesday, June 9');
      expect(header(DateTime(2025, 12, 31)), 'December 31, 2025');
      expect(header(DateTime(2026, 6, 9), locale: 'zh_CN'), '6月9日');
    });
  });
}

String _minutes(int value) => '${value}m';
String _hours(int value) => '${value}h';
String _days(int value) => '${value}d';
