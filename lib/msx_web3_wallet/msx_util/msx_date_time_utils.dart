import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:intl/intl.dart';


class MSXDateTimeUtils {
  /// 根据 type 和语言环境格式化时间戳
  static String formatTimestamp({
    required int timestamp,
    required int type,
    String locale = 'en', // 默认英文
  }) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);

    switch (type) {
      case 0:
        return DateFormat('HH:mm', locale).format(date);
      case 1:
        return _formatMonthDay(date, locale) +
            ' ' +
            _formatHoursMinutes(date, locale);
      case 2:
      case 3:
      case 4:
        return _formatMonthDay(date, locale);
      default:
        return DateFormat('yyyy-MM-dd HH:mm', locale).format(date);
    }
  }

  static String _formatMonthDay(DateTime date, String locale) {
    if (locale.startsWith('zh_CN') || locale.startsWith('zh_TW')) {

      return '${date.month}月${date.day}日';
    } else {

      return DateFormat('MMM d', locale).format(date);
    }
  }


  static String _formatHoursMinutes(DateTime date, String locale) {
    return DateFormat('HH:mm', locale).format(date);
  }
}
