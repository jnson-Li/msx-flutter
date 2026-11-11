import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 相对时间文案集合，由调用方从 l10n 注入，工具类内不携带任何语言的固定文案
class MSXNewsPointRelativeLabels {
  final String justNow;
  final String yesterday;
  final String Function(int minutes) minutesAgo;
  final String Function(int hours) hoursAgo;
  final String Function(int days) daysAgo;

  const MSXNewsPointRelativeLabels({
    required this.justNow,
    required this.yesterday,
    required this.minutesAgo,
    required this.hoursAgo,
    required this.daysAgo,
  });
}

/// 麦点资讯发布时间格式化工具
/// 支持秒与毫秒时间戳兼容、边界计算及可注入当前时间（便于单测验证）
class MSXNewsPointTimeHelper {
  MSXNewsPointTimeHelper._();

  /// 将秒/毫秒时间戳（整数或数字字符串）解析为本地时间，非法值返回 null
  static DateTime? parseTimestamp(dynamic timestamp) {
    int? rawMillis;
    if (timestamp is int) {
      rawMillis = timestamp;
    } else if (timestamp is String) {
      rawMillis = int.tryParse(timestamp.trim());
    }

    if (rawMillis == null || rawMillis <= 0) return null;

    // 若数值小于 10 位数量级（10000000000），判定为秒级时间戳，转为毫秒
    if (rawMillis < 10000000000) {
      rawMillis *= 1000;
    }
    return DateTime.fromMillisecondsSinceEpoch(rawMillis);
  }

  /// 两个时间相差的「本地日历日」数（按日期比较，而不是按 24 小时差值）
  static int calendarDayDiff(DateTime time, DateTime now) =>
      DateUtils.dateOnly(now).difference(DateUtils.dateOnly(time)).inDays;

  /// 格式化文章发布相对时间
  ///
  /// 规则：
  /// - 距今 < 1 小时：返回 [justNowText]
  /// - 1 <= 距今 < 24 小时：返回 [hoursAgoBuilder] 生成的“X 小时前发布”
  /// - 距今 >= 24 小时：显示本地时区完整日期 'yyyy-MM-dd HH:mm'
  /// - 支持注入 [now] 用于单元测试固定基准时间
  ///
  /// 文案必须由调用方传入本地化结果，工具类内不再携带任何语言的固定文案。
  static String formatArticleTime(
    dynamic timestamp, {
    DateTime? now,
    required String justNowText,
    required String Function(int hours) hoursAgoBuilder,
  }) {
    final publishDateTime = parseTimestamp(timestamp);
    if (publishDateTime == null) return '';
    final currentDateTime = now ?? DateTime.now();

    // 针对未来时间或极端负时间差做兜底防护
    if (publishDateTime.isAfter(currentDateTime)) {
      return DateFormat('yyyy-MM-dd HH:mm').format(publishDateTime);
    }

    final diff = currentDateTime.difference(publishDateTime);
    final hoursDiff = diff.inHours;

    if (hoursDiff < 1) {
      return justNowText;
    } else if (hoursDiff < 24) {
      return hoursAgoBuilder(hoursDiff);
    } else {
      return DateFormat('yyyy-MM-dd HH:mm').format(publishDateTime);
    }
  }

  /// 仅时分：`01:34`（快讯时间轴、按日期分组的列表）
  static String formatClock(dynamic timestamp) {
    final time = parseTimestamp(timestamp);
    return time == null ? '' : DateFormat('HH:mm').format(time);
  }

  /// 完整时间：`2025-09-19 14:29`（详情副标题、横滑卡）
  static String formatAbsolute(dynamic timestamp) {
    final time = parseTimestamp(timestamp);
    return time == null ? '' : DateFormat('yyyy-MM-dd HH:mm').format(time);
  }

  /// 要闻盒时间口径：今天 `09:34` / 昨天 `{昨天} 23:18` / 今年 `07-28 09:34` / 跨年 `2025-12-31 23:18`
  ///
  /// 未来时间按完整日期展示，避免误显示为「今天」。
  static String formatCompact(
    dynamic timestamp, {
    DateTime? now,
    required String yesterdayText,
  }) {
    final time = parseTimestamp(timestamp);
    if (time == null) return '';
    final current = now ?? DateTime.now();
    final fullFormat = DateFormat('yyyy-MM-dd HH:mm');
    if (time.isAfter(current)) return fullFormat.format(time);

    final dayDiff = calendarDayDiff(time, current);
    final clock = DateFormat('HH:mm').format(time);
    if (dayDiff == 0) return clock;
    if (dayDiff == 1) return '$yesterdayText $clock';
    if (time.year == current.year) {
      return DateFormat('MM-dd HH:mm').format(time);
    }
    return fullFormat.format(time);
  }

  /// 相对时间口径：刚刚 / `5m ago` / `4h ago` / 昨天 / `2d ago` / 超过 7 天显示日期
  ///
  /// 「昨天」按日历日判断：昨天 23:00 发布、今天 01:00 查看时，不足 24 小时仍显示为小时数。
  static String formatRelative(
    dynamic timestamp, {
    DateTime? now,
    required MSXNewsPointRelativeLabels labels,
    String? locale,
  }) {
    final time = parseTimestamp(timestamp);
    if (time == null) return '';
    final current = now ?? DateTime.now();
    final diff = current.difference(time);

    if (diff.isNegative || diff.inMinutes < 1) return labels.justNow;
    if (diff.inHours < 1) return labels.minutesAgo(diff.inMinutes);
    if (diff.inHours < 24) return labels.hoursAgo(diff.inHours);

    final dayDiff = calendarDayDiff(time, current);
    if (dayDiff <= 1) return labels.yesterday;
    if (dayDiff < 7) return labels.daysAgo(dayDiff);
    return time.year == current.year
        ? DateFormat.MMMd(locale).format(time)
        : DateFormat.yMMMd(locale).format(time);
  }

  /// 日期分组标题：今天 `June 9` / 昨天 `{昨天} · June 8` / 更早 `June 7`
  ///
  /// [withWeekday] 为 true 时带星期，如 `Tuesday, June 9`；跨年时补充年份。
  static String formatGroupHeader(
    DateTime day, {
    DateTime? now,
    required String yesterdayText,
    String? locale,
    bool withWeekday = false,
  }) {
    final current = now ?? DateTime.now();
    final sameYear = day.year == current.year;
    final DateFormat format;
    if (withWeekday) {
      format = sameYear
          ? DateFormat.MMMMEEEEd(locale)
          : DateFormat.yMMMMEEEEd(locale);
    } else {
      format = sameYear ? DateFormat.MMMMd(locale) : DateFormat.yMMMMd(locale);
    }
    final dateText = format.format(day);
    return calendarDayDiff(day, current) == 1
        ? '$yesterdayText · $dateText'
        : dateText;
  }

  /// 按当前界面语言格式化发布时间，列表项与详情页共用，保证两处文案一致
  static String formatLocalized(BuildContext context, dynamic timestamp) {
    final l10n = context.l10n();
    return formatArticleTime(
      timestamp,
      justNowText: l10n.news_point_just_now,
      hoursAgoBuilder: l10n.news_point_hours_ago,
    );
  }

  /// 按当前界面语言格式化要闻盒时间
  static String formatCompactLocalized(
      BuildContext context, dynamic timestamp) {
    return formatCompact(timestamp, yesterdayText: context.l10n().yesterday);
  }

  /// 按当前界面语言格式化相对时间
  static String formatRelativeLocalized(
      BuildContext context, dynamic timestamp) {
    final l10n = context.l10n();
    return formatRelative(
      timestamp,
      locale: Localizations.localeOf(context).toString(),
      labels: MSXNewsPointRelativeLabels(
        justNow: l10n.news_point_just_now_short,
        yesterday: l10n.yesterday,
        minutesAgo: l10n.news_point_minutes_ago,
        hoursAgo: l10n.news_point_hours_ago_short,
        daysAgo: l10n.news_point_days_ago,
      ),
    );
  }

  /// 按当前界面语言格式化日期分组标题
  static String formatGroupHeaderLocalized(BuildContext context, DateTime day,
      {bool withWeekday = false}) {
    return formatGroupHeader(
      day,
      yesterdayText: context.l10n().yesterday,
      locale: Localizations.localeOf(context).toString(),
      withWeekday: withWeekday,
    );
  }
}
