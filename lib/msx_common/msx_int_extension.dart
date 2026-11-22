import 'package:intl/intl.dart';

extension MSXIntExtension on int {
  // 毫秒时间戳转时分秒
  String millisecondsToHHmmss() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final a = (this - now) / 1000;
    final b = Duration(seconds: a.toInt());
    final hstr = b.inHours.toString().padLeft(2, "0");
    final mstr = b.inMinutes.remainder(60).toString().padLeft(2, "0");
    final sstr = b.inSeconds.remainder(60).toString().padLeft(2, "0");
    return "$hstr:$mstr:$sstr";
  }

  /// 自动判断是秒还是毫秒，并格式化为 yyyy-MM-dd HH:mm:ss
  String formatAsDateTime() {
    try {
      final isSeconds = this < 1000000000000;
      final millis = isSeconds ? this * 1000 : this;
      //限制时间戳范围，避免非法时间戳崩溃
      if (millis < -8640000000000000 || millis > 8640000000000000) {
        return '';
      }
      final dt = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
      return DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);
    } catch (e) {
      return '';
    }
  }

  Duration get duration {
    final now = DateTime.now().millisecondsSinceEpoch;
    final a = (this - now) / 1000;
    final b = Duration(seconds: a.toInt());
    return b;
  }

  DateTime get dateTime {
    final result = DateTime.fromMillisecondsSinceEpoch(this);
    return result;
  }

  int get timeIntervalSinceNow {
    final now = DateTime.now().millisecondsSinceEpoch;
    return this - now;
  }

  int diffSecondsSinceNow() {
    DateTime givenDateTime = DateTime.fromMillisecondsSinceEpoch(this);
    DateTime now = DateTime.now();
    Duration difference = givenDateTime.difference(now);
    int secondsDifference = difference.inSeconds;
    return secondsDifference;
  }

  // 秒数转DHMS数组
  List<String> second2FormatDHMS() {
    final dhmsList = second2DHMS();
    return dhmsList.map((e) => "$e".padLeft(2, "0")).toList();
  }

  List<int> second2DHMS() {
    List<int> dhmsList = [];
    final sec = this;
    if (sec > 0) {
      int day = sec ~/ 86400;
      int hour = (sec % 86400) ~/ 3600;
      int minute = (sec % 3600) ~/ 60;
      int second = sec % 60;
      dhmsList = [day, hour, minute, second];
      return dhmsList;
    }
    return [0, 0, 0, 0];
  }
}

num? tryParseToNum(dynamic value) {
  if (value == null) {
    return null;
  }

  if (value is double) {
    return value;
  }

  if (value is num) {
    return value;
  }
  if (value is String) {
    return num.tryParse(value);
  }
  if (value is bool) {
    return value ? 1 : 0;
  }
  return null;
}

int? tryParseToInt(dynamic value) {
  return tryParseToNum(value)?.toInt();
}

double? tryParseToDouble(dynamic value) {
  return tryParseToNum(value)?.toDouble();
}
