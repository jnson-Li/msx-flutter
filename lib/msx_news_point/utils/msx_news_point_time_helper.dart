import 'package:intl/intl.dart';

/// 麦点资讯发布时间格式化工具
/// 支持秒与毫秒时间戳兼容、边界计算及可注入当前时间（便于单测验证）
class MSXNewsPointTimeHelper {
  MSXNewsPointTimeHelper._();

  /// 格式化文章发布相对时间
  ///
  /// 规则：
  /// - 距今 < 1 小时：显示刚刚（若指定 justNowText 则优先使用，否则返回 '刚刚发布'）
  /// - 1 <= 距今 < 24 小时：显示 'X小时前发布'（支持外部传入 hoursAgoFormat 占位处理）
  /// - 距今 >= 24 小时：显示本地时区完整日期 'yyyy-MM-dd HH:mm'
  /// - 支持注入 [now] 用于单元测试固定基准时间
  static String formatArticleTime(
    dynamic timestamp, {
    DateTime? now,
    String justNowText = '刚刚发布',
    String Function(int hours)? hoursAgoBuilder,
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
      if (hoursAgoBuilder != null) {
        return hoursAgoBuilder(hoursDiff);
      }
      return '$hoursDiff小时前发布';
    } else {
      return DateFormat('yyyy-MM-dd HH:mm').format(publishDateTime);
    }
  }
}
