import 'package:intl/intl.dart';

extension MSXTimestampFormat on int {
  /// 自动判断是秒还是毫秒，并格式化为 yyyy-MM-dd HH:mm:ss
  String formatAsDateTime() {
    try {
      final isSeconds = this < 1000000000000;
      final dt = DateTime.fromMillisecondsSinceEpoch(
        isSeconds ? this * 1000 : this,
      ).toLocal();

      return DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);
    } catch (e) {
      return '';
    }
  }

  String formatHHss() {
    try {
      final m = (this ~/ 60).toString().padLeft(2, '0');
      final s = (this % 60).toString().padLeft(2, '0');
      return "$m:$s";
    } catch (e) {
      return '';
    }
  }
}

//
extension MSXTimestampFormatSupportNull on int? {
  /// 自动判断是秒还是毫秒，并格式化为 yyyy-MM-dd HH:mm:ss
  String? get formatAsDateTimeOrNull {
    if (this == null) return null;
    try {
      final isSeconds = this! < 1000000000000;
      final dt = DateTime.fromMillisecondsSinceEpoch(
        isSeconds ? this! * 1000 : this!,
      ).toLocal();

      return DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);
    } catch (e) {
      return '';
    }
  }

  /// 自动判断是秒还是毫秒，并格式化为 MM-dd HH:mm:ss
  String? get formatAsDateTimeWithoutYearOrNull {
    if (this == null) return null;
    try {
      final isSeconds = this! < 1000000000000;
      final dt = DateTime.fromMillisecondsSinceEpoch(
        isSeconds ? this! * 1000 : this!,
      ).toLocal();

      return DateFormat('MM-dd HH:mm:ss').format(dt);
    } catch (e) {
      return '';
    }
  }

  String? get formatHHssOrNull {
    if (this == null) return null;
    try {
      final m = (this! ~/ 60).toString().padLeft(2, '0');
      final s = (this! % 60).toString().padLeft(2, '0');
      return "$m:$s";
    } catch (e) {
      return '';
    }
  }
}
