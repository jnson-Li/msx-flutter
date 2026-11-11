import 'package:intl/intl.dart';
import 'package:msx/l10n/generated/l10n.dart';

/// 时间范围的快捷选项。
enum MSXConsoleDatePreset {
  all,
  today,
  last7Days,
  last30Days,
  last90Days,
  custom
}

/// 后台查询使用的时间范围，只精确到日（按设备当地日期）。
///
/// [start] / [end] 都是包含当天的日期；全部时间时两者为空。
class MSXConsoleDateRange {
  const MSXConsoleDateRange._(this.preset, this.start, this.end);

  const MSXConsoleDateRange.all()
      : preset = MSXConsoleDatePreset.all,
        start = null,
        end = null;

  /// 按快捷选项计算范围：近 N 天包含今天，例如近 7 天为今天往前 6 天到今天。
  factory MSXConsoleDateRange.preset(
    MSXConsoleDatePreset preset, {
    required DateTime now,
  }) {
    final today = dateOnly(now);
    switch (preset) {
      case MSXConsoleDatePreset.all:
        return const MSXConsoleDateRange.all();
      case MSXConsoleDatePreset.today:
        return MSXConsoleDateRange._(preset, today, today);
      case MSXConsoleDatePreset.last7Days:
        return MSXConsoleDateRange._(preset, _daysBefore(today, 6), today);
      case MSXConsoleDatePreset.last30Days:
        return MSXConsoleDateRange._(preset, _daysBefore(today, 29), today);
      case MSXConsoleDatePreset.last90Days:
        return MSXConsoleDateRange._(preset, _daysBefore(today, 89), today);
      case MSXConsoleDatePreset.custom:
        return MSXConsoleDateRange._(preset, _daysBefore(today, 29), today);
    }
  }

  /// 自定义范围；开始晚于结束时自动交换，保证 start 不晚于 end。
  factory MSXConsoleDateRange.custom(DateTime start, DateTime end) {
    final a = dateOnly(start);
    final b = dateOnly(end);
    return a.isAfter(b)
        ? MSXConsoleDateRange._(MSXConsoleDatePreset.custom, b, a)
        : MSXConsoleDateRange._(MSXConsoleDatePreset.custom, a, b);
  }

  final MSXConsoleDatePreset preset;
  final DateTime? start;
  final DateTime? end;

  bool get isAll => preset == MSXConsoleDatePreset.all;

  static final DateFormat _format = DateFormat('yyyy-MM-dd');

  static String formatDate(DateTime date) => _format.format(date);

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime _daysBefore(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day - days);

  /// 展示文案：快捷选项用对应名称，自定义展示「开始 ~ 结束」。
  String label(Lt l10n) {
    switch (preset) {
      case MSXConsoleDatePreset.all:
        return l10n.all_time;
      case MSXConsoleDatePreset.today:
        return l10n.today;
      case MSXConsoleDatePreset.last7Days:
        return l10n.last_seven_day;
      case MSXConsoleDatePreset.last30Days:
        return l10n.last_month;
      case MSXConsoleDatePreset.last90Days:
        return l10n.last_three_month;
      case MSXConsoleDatePreset.custom:
        return '${formatDate(start!)} ~ ${formatDate(end!)}';
    }
  }

  @override
  bool operator ==(Object other) =>
      other is MSXConsoleDateRange &&
      other.preset == preset &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(preset, start, end);
}

/// 自定义范围编辑中的草稿：修改一端时保证开始不晚于结束。
class MSXConsoleDateRangeDraft {
  MSXConsoleDateRangeDraft(DateTime start, DateTime end)
      : start = MSXConsoleDateRange.dateOnly(start),
        end = MSXConsoleDateRange.dateOnly(end);

  DateTime start;
  DateTime end;

  /// 开始日期调到结束日期之后时，结束日期跟随到同一天。
  void updateStart(DateTime value) {
    start = MSXConsoleDateRange.dateOnly(value);
    if (start.isAfter(end)) {
      end = start;
    }
  }

  /// 结束日期调到开始日期之前时，开始日期跟随到同一天。
  void updateEnd(DateTime value) {
    end = MSXConsoleDateRange.dateOnly(value);
    if (end.isBefore(start)) {
      start = end;
    }
  }

  MSXConsoleDateRange toRange() => MSXConsoleDateRange.custom(start, end);
}
