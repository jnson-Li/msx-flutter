import 'package:intl/intl.dart';

class MSXTimeUtils {
  static String formatTimestamp(int? timestamp,
      {String pattern = 'yyyy/MM/dd HH:mm:ss'}) {
    if (timestamp == null) {
      return "----";
    }

    try {
      if (timestamp <= 0) {
        return '----';
      }
      final int timestampInMillis;
      final String timestampStr = timestamp.toString();

      if (timestampStr.length == 10) {
        timestampInMillis = timestamp * 1000;
      } else if (timestampStr.length == 13) {
        timestampInMillis = timestamp;
      } else {
        return '----';
      }

      final DateTime dateTime =
          DateTime.fromMillisecondsSinceEpoch(timestampInMillis);

      return DateFormat(pattern).format(dateTime);
    } catch (e) {
      return '----';
    }
  }

  static int getCurrentMinuteStartTimestamp() {
    final now = DateTime.now();
    final minuteStart = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    return minuteStart.millisecondsSinceEpoch;
  }
}
