/// 全新 MSX App 的版本提醒记录，按目标 build 和七天间隔控制提醒频率。
class MSXVersionReminderStore {
  MSXVersionReminderStore({required this.readInt, required this.writeInt});

  final int? Function(String key) readInt;
  final bool Function(String key, int value) writeInt;

  static const buildKey = 'msx_check_version_last_alert_build';
  static const timestampKey = 'msx_check_version_last_alert_timestamp';
  static const _remindInterval = Duration(days: 7);

  bool shouldShow(int build, {required DateTime now}) {
    // build 或时间戳缺失时视为首次提醒；同一 build 七天内不重复提醒。
    final lastBuild = readInt(buildKey);
    final lastTimestamp = readInt(timestampKey);

    if (lastBuild == null || lastTimestamp == null || lastBuild != build) {
      return true;
    }
    return now.millisecondsSinceEpoch - lastTimestamp >=
        _remindInterval.inMilliseconds;
  }

  void record(int build, {required DateTime now}) {
    writeInt(buildKey, build);
    writeInt(timestampKey, now.millisecondsSinceEpoch);
  }
}
