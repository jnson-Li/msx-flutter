import 'dart:math';

import 'package:msx/msx_common/msx_app_info_manager.dart';

extension MSXJCDouble on double {
  // 0.00 转出 "0.00"
  // 荷兰转成 "0,00"
  String get scaleString {
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();
    final value = "$this".replaceAll(".", decimalSeparator);
    return value;
  }

  String get removeZero {
    return this % 1 == 0 ? this.toInt().toString() : this.toString();
  }

  // 截断处理
  double toPrecisionTruncate(int fractionDigits) {
    var mod = pow(
      10, fractionDigits.toDouble(),
    ).toDouble();
    return ((this * mod).truncate().toDouble() / mod);
  }
}
