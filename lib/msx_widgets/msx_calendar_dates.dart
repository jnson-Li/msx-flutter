import 'package:intl/intl.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// 美东市场日历的日期计算。
///
/// 周从周日开始，和设计稿一致。返回的 [DateTime] 只表示年月日，
/// 时分秒为本地零点，不能当作某一瞬间使用。
class MSXCalendarDates {
  const MSXCalendarDates._();

  /// 任意时刻对应的美东日历日。
  ///
  /// 夏令时按 UTC-4、冬令时按 UTC-5，切换规则与行情美东时钟相同。
  /// 这样北京时间已经进入下一天时，日历仍停在美东当日。
  static DateTime easternDate(DateTime time) {
    final utc = time.toUtc();
    final offsetHours =
        MSXMarketSessionSchedule.isUsDaylightSaving(utc) ? 4 : 5;
    final eastern = utc.subtract(Duration(hours: offsetHours));
    return DateTime(eastern.year, eastern.month, eastern.day);
  }

  /// 丢掉时分秒，只保留日历日。
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  /// 所在周的周日。周日本身的偏移是 0。
  static DateTime startOfWeek(DateTime day) {
    final date = dateOnly(day);
    return date.subtract(Duration(days: date.weekday % 7));
  }

  /// 周日到周六的 7 天。
  static List<DateTime> weekOf(DateTime day) {
    final start = startOfWeek(day);
    return List<DateTime>.generate(
      7,
      (index) => start.add(Duration(days: index)),
    );
  }

  /// 覆盖本月的周列表。月初、月末不足一周时带上相邻月的日期。
  static List<List<DateTime>> monthWeeks(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final weeks = <List<DateTime>>[];
    var cursor = startOfWeek(first);
    while (!cursor.isAfter(last)) {
      weeks.add(weekOf(cursor));
      cursor = cursor.add(const Duration(days: 7));
    }
    return weeks;
  }

  /// 周日到周六的窄星期文案，随语言变化。
  static List<String> weekdayLabels(String locale) {
    final sampleSunday = DateTime(2026, 10, 18);
    return List<String>.generate(
      7,
      (index) => DateFormat(
        'EEEEE',
        locale,
      ).format(sampleSunday.add(Duration(days: index))),
    );
  }

  /// 标题分段。
  ///
  /// 中日韩是「2026年」和「10月」两段，中间留出设计稿的间距；
  /// 其他语言用本地年月顺序，例如 October 2026。
  static List<String> titleParts(DateTime month, String locale) {
    final language = locale.split(RegExp('[_-]')).first;
    if (language == 'zh' || language == 'ja' || language == 'ko') {
      return [yearLabel(month, locale), monthLabel(month, locale)];
    }
    return [DateFormat.yMMMM(locale).format(month)];
  }

  static String yearLabel(DateTime month, String locale) =>
      DateFormat.y(locale).format(month);

  /// 数字月份，中文是「10月」而不是「十月」，和设计稿一致。
  static String monthLabel(DateTime month, String locale) =>
      DateFormat.MMM(locale).format(DateTime(month.year, month.month, 1));

  static List<String> monthLabels(int year, String locale) =>
      List<String>.generate(
        12,
        (index) => monthLabel(DateTime(year, index + 1), locale),
      );
}
