
class MSXJCDateUtils {

  /// 获取当前时间到23:59:59的时间戳
  static int currentDayLastSeconds() {
    DateTime now = DateTime.now();
    // 获取当天的 23:59:59 时间戳
    DateTime endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    int timestamp = endOfDay.millisecondsSinceEpoch;
    return timestamp;
  }

  // 获取当前时间戳向后180天到00:00:00的时间戳
  static int regulationTimeAfterDays({required int days}) {
    // DateTime now = DateTime.now();
    // // 获取当前时间之后180天的 00:00:00 时间戳
    // DateTime futureDate = now.add(Duration(days: days));
    // DateTime startOfDay = DateTime(futureDate.year, futureDate.month, futureDate.day, 0, 0, 0);
    // int timestamp = startOfDay.millisecondsSinceEpoch;
    // return timestamp;

    DateTime now = DateTime.now();
    // 获取当前时间之前180天的 00:00:00 时间戳
    DateTime pastDate = now.subtract(Duration(days: days));
    DateTime startOfDay = DateTime(pastDate.year, pastDate.month, pastDate.day, 0, 0, 0);
    int timestamp = startOfDay.millisecondsSinceEpoch;
    return timestamp;
  }

}