import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

extension MSXDateTimeExt on DateTime {
  /// 获取Date的 00:00:00
  DateTime daysFirstSeconds() {
    return DateTime(year, month, day);
  }

  /// 获取Date的 23:59:59
  DateTime daysLastSeconds() {
    final dayTime = DateTime(year, month, day);
    return dayTime
        .add(const Duration(days: 1))
        .subtract(const Duration(seconds: 1));
  }

  /// 获取[year]、[month]、[day]后的日期
  DateTime after({int? year, int? month, int? day}) {
    var date = DateTime(this.year, this.month, this.day);
    if (year != null) {
      date = DateTime(date.year + year, date.month, date.day);
    }
    if (month != null) {
      date = DateTime(date.year, date.month + month, date.day);
    }
    if (day != null) {
      date = DateTime(date.year, date.month, date.day + day);
    }
    return date;
  }

  /// 获取时间为UTC 0点
  static DateTime utcTimeAt0AM() {
    // 获取当前时间
    DateTime localTime = DateTime.now();
    DateTime utcTime = localTime.toUtc();
    // 设置时间为UTC 0点
    DateTime at0AM = DateTime.utc(utcTime.year, utcTime.month, utcTime.day, 0, 0, 0).toLocal();
    return at0AM;
  }

  /// 获取时间为第二天的UTC 0点
  static DateTime utcTomorrowAt0AM() {
    // 获取当前时间
    DateTime localTime = DateTime.now();
    DateTime utcTime = localTime.toUtc();
    // 计算第二天的时间
    DateTime tomorrow = utcTime.add(const Duration(days: 1));
    // 设置时间为UTC 0点
    DateTime tomorrowAt0AM = DateTime.utc(
      tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0,
    ).toLocal();
    return tomorrowAt0AM;
  }
}

/// 星期 text
String? weekdayText(BuildContext context, {required int weekday}) {
  switch (weekday) {
    case DateTime.monday:
      return context.l10n().week1;
    case DateTime.tuesday:
      return context.l10n().week2;
    case DateTime.wednesday:
      return context.l10n().week3;
    case DateTime.thursday:
      return context.l10n().week4;
    case DateTime.friday:
      return context.l10n().week5;
    case DateTime.saturday:
      return context.l10n().week6;
    case DateTime.sunday:
      return context.l10n().week7;
    default:
      return null;
  }
}

/// 获取当月有几周
int getNumberOfWeeksInMonth(int year, int month) {
  DateTime firstDayOfMonth = DateTime(year, month, 1);
  DateTime lastDayOfMonth = DateTime(year, month + 1, 0);

  DateTime firstSunday = firstDayOfMonth
      .subtract(Duration(days: firstDayOfMonth.weekday % 7)); // 计算第一个周日
  DateTime lastSaturday = lastDayOfMonth
      .subtract(Duration(days: lastDayOfMonth.weekday % 7)); // 计算最后一个周六

  int totalWeeks =
      ((lastSaturday.difference(firstSunday).inDays) / 7).ceil(); // 计算总周数

  if (lastDayOfMonth.weekday > 0) {
    totalWeeks++; // 如果最后一天不是周日，说明最后一天位于新的一周，总周数加一
  }

  return totalWeeks;
}
