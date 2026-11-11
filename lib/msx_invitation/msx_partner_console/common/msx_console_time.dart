import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';

/// 设备时区相对 UTC 的小时数文案，与 Web getUtcHourLabel 一致：东八区为 +8，UTC 为 0。
/// [offset] 默认取设备当前时区。
String msxConsoleUtcHourLabel([Duration? offset]) {
  final minutes = (offset ?? DateTime.now().timeZoneOffset).inMinutes;
  final hours = (minutes / 60).round();
  return hours > 0 ? '+$hours' : '$hours';
}

/// 接口查询用的起止毫秒时间戳；全部时间时两者都为空。
class MSXConsoleTimeRange {
  const MSXConsoleTimeRange(this.start, this.end);

  const MSXConsoleTimeRange.none()
      : start = null,
        end = null;

  final int? start;
  final int? end;

  /// 列表筛选：按设备当地日期取开始日 00:00:00.000 至结束日 23:59:59.999，与 Web 端一致。
  factory MSXConsoleTimeRange.localDays(MSXConsoleDateRange range) {
    final start = range.start;
    final end = range.end;
    if (range.isAll || start == null || end == null) {
      return const MSXConsoleTimeRange.none();
    }
    return MSXConsoleTimeRange(
      DateTime(start.year, start.month, start.day).millisecondsSinceEpoch,
      DateTime(end.year, end.month, end.day + 1).millisecondsSinceEpoch - 1,
    );
  }

  /// 数据看板概览：所选日期按 UTC 自然日取起止，与 Web 端一致。
  factory MSXConsoleTimeRange.utcDays(MSXConsoleDateRange range) {
    final start = range.start;
    final end = range.end;
    if (range.isAll || start == null || end == null) {
      return const MSXConsoleTimeRange.none();
    }
    return MSXConsoleTimeRange(
      DateTime.utc(start.year, start.month, start.day).millisecondsSinceEpoch,
      DateTime.utc(end.year, end.month, end.day + 1).millisecondsSinceEpoch - 1,
    );
  }
}
