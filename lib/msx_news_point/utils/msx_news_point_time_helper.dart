import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 麦点资讯发布时间格式化工具
/// 支持秒与毫秒时间戳兼容、边界计算及可注入当前时间（便于单测验证）
class MSXNewsPointTimeHelper {
  MSXNewsPointTimeHelper._();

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
    if (timestamp == null) return '';

    int? rawMillis;
    if (timestamp is int) {
      rawMillis = timestamp;
    } else if (timestamp is String) {
      rawMillis = int.tryParse(timestamp.trim());
    }

    if (rawMillis == null || rawMillis <= 0) return '';

    // 若数值小于 10 位数量级（10000000000），判定为秒级时间戳，转为毫秒
    if (rawMillis < 10000000000) {
      rawMillis *= 1000;
    }

    final publishDateTime = DateTime.fromMillisecondsSinceEpoch(rawMillis);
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

  /// 按当前界面语言格式化发布时间，列表项与详情页共用，保证两处文案一致
  static String formatLocalized(BuildContext context, dynamic timestamp) {
    final l10n = context.l10n();
    return formatArticleTime(
      timestamp,
      justNowText: l10n.news_point_just_now,
      hoursAgoBuilder: l10n.news_point_hours_ago,
    );
  }
}
