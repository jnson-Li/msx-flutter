import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// k线间隔
enum MSXKlineInterval {
  /// 分时
  minute1k('1mk'),

  /// 1分
  minute1('1m'),

  /// 3分
  minute3('3m'),

  /// 5分
  minute5('5m'),

  /// 15分
  minute15('15m'),

  /// 30分
  minute30('30m'),

  /// 1小时
  hour1('1h'),

  /// 2小时
  hour2('2h'),

  /// 4小时
  hour4('4h'),

  /// 6小时
  hour6('6h'),

  /// 8小时
  hour8('8h'),

  /// 12小时
  hour12('12h'),

  /// 1天
  day1('1d'),

  /// 2天 (合约)
  day2('2d'),

  /// 3天
  day3('3d'),

  /// 1周
  week1('1w'),

  /// 1月
  month1('1M');

  final String value;

  const MSXKlineInterval(this.value);

  static MSXKlineInterval fromString(dynamic value,
          {MSXKlineInterval defaultInterval = MSXKlineInterval.minute15}) =>
      MSXKlineInterval.values
          .firstOrNullWhere((element) => element.value == value) ??
      defaultInterval;

  /// 国际化
  String l10n(BuildContext context) {
    switch (this) {
      case MSXKlineInterval.minute1k:
        return context.l10n().k_line_interval_1_minute_k;
      case MSXKlineInterval.minute1:
        return context.l10n().k_line_interval_1_minute;
      case MSXKlineInterval.minute3:
        return context.l10n().k_line_interval_3_minute;
      case MSXKlineInterval.minute5:
        return context.l10n().k_line_interval_5_minute;
      case MSXKlineInterval.minute15:
        return context.l10n().k_line_interval_15_minute;
      case MSXKlineInterval.minute30:
        return context.l10n().k_line_interval_30_minute;
      case MSXKlineInterval.hour1:
        return context.l10n().k_line_interval_1_hour;
      case MSXKlineInterval.hour2:
        return context.l10n().k_line_interval_2_hour;
      case MSXKlineInterval.hour4:
        return context.l10n().k_line_interval_4_hour;
      case MSXKlineInterval.hour6:
        return context.l10n().k_line_interval_6_hour;
      case MSXKlineInterval.hour8:
        return context.l10n().k_line_interval_8_hour;
      case MSXKlineInterval.hour12:
        return context.l10n().k_line_interval_12_hour;
      case MSXKlineInterval.day1:
        return context.l10n().k_line_interval_1_day;
      case MSXKlineInterval.day2:
        return context.l10n().k_line_interval_2_day;
      case MSXKlineInterval.day3:
        return context.l10n().k_line_interval_3_day;
      case MSXKlineInterval.week1:
        return context.l10n().k_line_interval_1_week;
      case MSXKlineInterval.month1:
        return context.l10n().k_line_interval_1_month;
    }
  }

  /// 字段值
  String key() {
    switch (this) {
      case MSXKlineInterval.minute1k:
        return '1m';
      case MSXKlineInterval.minute1:
        return '1m';
      case MSXKlineInterval.minute3:
        return '3m';
      case MSXKlineInterval.minute5:
        return '5m';
      case MSXKlineInterval.minute15:
        return '15m';
      case MSXKlineInterval.minute30:
        return '30m';
      case MSXKlineInterval.hour1:
        return '1h';
      case MSXKlineInterval.hour2:
        return '2h';
      case MSXKlineInterval.hour4:
        return '4h';
      case MSXKlineInterval.hour6:
        return '6h';
      case MSXKlineInterval.hour8:
        return '8h';
      case MSXKlineInterval.hour12:
        return '12h';
      case MSXKlineInterval.day1:
        return '1d';
      case MSXKlineInterval.day2:
        return '2d';
      case MSXKlineInterval.day3:
        return '3d';
      case MSXKlineInterval.week1:
        return '1w';
      case MSXKlineInterval.month1:
        return '1M';
    }
  }

  /// 刷新时间(秒)
  int secondRefreshTime() {
    switch (this) {
      case MSXKlineInterval.minute1k:
        return 60;
      case MSXKlineInterval.minute1:
        return 60;
      case MSXKlineInterval.minute3:
        return 60 * 3;
      case MSXKlineInterval.minute5:
        return 60 * 5;
      case MSXKlineInterval.minute15:
        return 60 * 15;
      case MSXKlineInterval.minute30:
        return 60 * 30;
      case MSXKlineInterval.hour1:
        return 60 * 60;
      case MSXKlineInterval.hour2:
        return 60 * 60 * 2;
      case MSXKlineInterval.hour4:
        return 60 * 60 * 4;
      case MSXKlineInterval.hour6:
        return 60 * 60 * 6;
      case MSXKlineInterval.hour8:
        return 60 * 60 * 8;
      case MSXKlineInterval.hour12:
        return 60 * 60 * 12;
      case MSXKlineInterval.day1:
        return 60 * 60 * 24;
      case MSXKlineInterval.day2:
        return 60 * 60 * 24 * 2;
      case MSXKlineInterval.day3:
        return 60 * 60 * 24 * 3;
      case MSXKlineInterval.week1:
        return 60 * 60 * 24 * 7;
      case MSXKlineInterval.month1:
        // 月 K 线周期长度随自然月变化，不能固定按 30 天计算倒计时。
        final now = DateTime.now();
        final daysInCurrentMonth = DateTime(now.year, now.month + 1, 0).day;
        return 60 * 60 * 24 * daysInCurrentMonth;
    }
  }

  /// 刷新时间(秒)
  DateTime dateOffset(DateTime date, int index) {
    if (index == 0) return date;

    switch (this) {
      case MSXKlineInterval.minute1k:
        return date.add(Duration(minutes: 1 * index));
      case MSXKlineInterval.minute1:
        return date.add(Duration(minutes: 1 * index));
      case MSXKlineInterval.minute3:
        return date.add(Duration(minutes: 1 * 3 * index));
      case MSXKlineInterval.minute5:
        return date.add(Duration(minutes: 1 * 5 * index));
      case MSXKlineInterval.minute15:
        return date.add(Duration(minutes: 1 * 15 * index));
      case MSXKlineInterval.minute30:
        return date.add(Duration(minutes: 1 * 30 * index));
      case MSXKlineInterval.hour1:
        return date.add(Duration(minutes: 1 * 60 * index));
      case MSXKlineInterval.hour2:
        return date.add(Duration(minutes: 1 * 60 * 2 * index));
      case MSXKlineInterval.hour4:
        return date.add(Duration(minutes: 1 * 60 * 4 * index));
      case MSXKlineInterval.hour6:
        return date.add(Duration(minutes: 1 * 60 * 6 * index));
      case MSXKlineInterval.hour8:
        return date.add(Duration(minutes: 1 * 60 * 8 * index));
      case MSXKlineInterval.hour12:
        return date.add(Duration(minutes: 1 * 60 * 12 * index));
      case MSXKlineInterval.day1:
        return date.add(Duration(minutes: 1 * 60 * 24 * index));
      case MSXKlineInterval.day2:
        return date.add(Duration(minutes: 1 * 60 * 48 * index));
      case MSXKlineInterval.day3:
        return date.add(Duration(minutes: 1 * 60 * 72 * index));
      case MSXKlineInterval.week1:
        return date.add(Duration(minutes: 1 * 60 * 24 * 7 * index));
      case MSXKlineInterval.month1:
        // 月 K 线按自然月计算，避免固定 30 天导致跨月时历史数据范围偏移。
        final targetMonth = DateTime(date.year, date.month + index, 1);
        final lastDayOfTargetMonth =
            DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
        final targetDay =
            date.day < lastDayOfTargetMonth ? date.day : lastDayOfTargetMonth;
        return DateTime(
          targetMonth.year,
          targetMonth.month,
          targetDay,
          date.hour,
          date.minute,
          date.second,
          date.millisecond,
          date.microsecond,
        );
    }
  }

  /// 刷新时间(毫秒)
  int millisecondsRefreshTime() {
    return secondRefreshTime() * 1000;
  }

  /// 现货支持的间隔
  static List<MSXKlineInterval> spotCases() {
    return [
      // MSXKlineInterval.minute1k,
      // MSXKlineInterval.minute1,
      // MSXKlineInterval.minute3,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute15,
      // MSXKlineInterval.minute30,
      MSXKlineInterval.hour1,
      // MSXKlineInterval.hour2,
      MSXKlineInterval.hour4,
      // MSXKlineInterval.hour6,
      // MSXKlineInterval.hour8,
      // MSXKlineInterval.hour12,
      MSXKlineInterval.day1,
      // MSXKlineInterval.day3,
      // MSXKlineInterval.week1,
      // MSXKlineInterval.month1
    ];
  }

  /// 现货支持的间隔
  static List<MSXKlineInterval> stockCases() {
    return [
      // MSXKlineInterval.minute1k,
      // MSXKlineInterval.minute1,
      // MSXKlineInterval.minute3,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute15,
      // MSXKlineInterval.minute30,
      MSXKlineInterval.hour1,
      // MSXKlineInterval.hour2,
      MSXKlineInterval.hour4,
      // MSXKlineInterval.hour6,
      // MSXKlineInterval.hour8,
      // MSXKlineInterval.hour12,
      MSXKlineInterval.day1,
      // MSXKlineInterval.day3,
      // MSXKlineInterval.week1,
      // MSXKlineInterval.month1
    ];
  }

  /// 合约支持的间隔
  static List<MSXKlineInterval> futuresCases() {
    return [
      // MSXKlineInterval.minute1k,
      // MSXKlineInterval.minute1,
      // MSXKlineInterval.minute3,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute15,
      // MSXKlineInterval.minute30,
      MSXKlineInterval.hour1,
      // MSXKlineInterval.hour2,
      MSXKlineInterval.hour4,
      // MSXKlineInterval.hour6,
      // MSXKlineInterval.hour8,
      // MSXKlineInterval.hour12,
      MSXKlineInterval.day1,
      // MSXKlineInterval.day2,
      // MSXKlineInterval.day3,
      // MSXKlineInterval.week1,
      // MSXKlineInterval.month1
    ];
  }
  /// onChain 支持的间隔
  static List<MSXKlineInterval> onChainCases() {
    return [
      MSXKlineInterval.minute1k,
      MSXKlineInterval.minute1,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute15,
      MSXKlineInterval.hour1,
      MSXKlineInterval.hour4,
      MSXKlineInterval.hour12,
      MSXKlineInterval.day1,
    ];
  }

  /// 现货时间间隔默认排序
  static List<MSXKlineInterval> spotDefaultSortedCases() {
    return [
      MSXKlineInterval.minute1k,
      MSXKlineInterval.minute15,
      MSXKlineInterval.hour1,
      MSXKlineInterval.hour4,
      MSXKlineInterval.day1,
      MSXKlineInterval.minute1,
      MSXKlineInterval.minute3,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute30,
      MSXKlineInterval.hour2,
      MSXKlineInterval.hour6,
      MSXKlineInterval.hour8,
      MSXKlineInterval.hour12,
      MSXKlineInterval.day3,
      MSXKlineInterval.week1,
      MSXKlineInterval.month1
    ];
  }

  /// 现货时间间隔默认排序
  static List<MSXKlineInterval> stockDefaultSortedCases() {
    return [
      MSXKlineInterval.minute1k,
      MSXKlineInterval.minute15,
      MSXKlineInterval.hour1,
      MSXKlineInterval.hour4,
      MSXKlineInterval.day1,
      MSXKlineInterval.minute1,
      MSXKlineInterval.minute3,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute30,
      MSXKlineInterval.hour2,
      MSXKlineInterval.hour6,
      MSXKlineInterval.hour8,
      MSXKlineInterval.hour12,
      MSXKlineInterval.day3,
      MSXKlineInterval.week1,
      MSXKlineInterval.month1
    ];
  }

  /// 合约时间间隔默认排序
  static List<MSXKlineInterval> futuresDefaultSortedCases() {
    return [
      MSXKlineInterval.minute1k,
      MSXKlineInterval.minute15,
      MSXKlineInterval.hour1,
      MSXKlineInterval.hour4,
      MSXKlineInterval.day1,
      MSXKlineInterval.minute1,
      MSXKlineInterval.minute3,
      MSXKlineInterval.minute5,
      MSXKlineInterval.minute30,
      MSXKlineInterval.hour2,
      MSXKlineInterval.hour6,
      MSXKlineInterval.hour8,
      MSXKlineInterval.hour12,
      MSXKlineInterval.day2,
      MSXKlineInterval.day3,
      MSXKlineInterval.week1,
      MSXKlineInterval.month1
    ];
  }

  /// onChain时间间隔默认排序
  static List<MSXKlineInterval> onChainDefaultSortedCases() {
    return [
      MSXKlineInterval.minute1k,
      MSXKlineInterval.minute15,
      MSXKlineInterval.hour1,
      MSXKlineInterval.hour4,
      MSXKlineInterval.day1,
      MSXKlineInterval.minute1,
      MSXKlineInterval.minute5,
      MSXKlineInterval.hour12,
    ];
  }
}
