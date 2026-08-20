import 'package:msx/msx_common/msx_dateformat.dart';

extension MSXThousandsSeparatorExtension on String? {
  /// 为数字字符串添加千分号。
  /// - 仅处理整数部分；
  /// - 保留小数部分；
  /// - 支持负号；
  /// - 支持 null 和空字符串；
  /// - 可自定义分隔符（默认 ,）。
  String? asThousandsSeparator({String separator = ','}) {
    final s = this;

    if (s == null || s.isEmpty) return null;

    return s.toDecimalString(isNeedSign: true);

    // 处理负号
    String sign = '';
    String numStr = s;
    if (numStr.startsWith('-')) {
      sign = '-';
      numStr = numStr.substring(1);
    }

    // 拆分整数与小数部分
    final parts = numStr.split('.');
    String intPart = parts[0];
    String decimalPart = parts.length > 1 ? '.${parts[1]}' : '';

    // 过滤掉非数字（防止传入带空格或符号的情况）
    intPart = intPart.replaceAll(RegExp(r'[^0-9]'), '');

    // 从右往左加分隔符
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      int indexFromRight = intPart.length - i;
      buffer.write(intPart[i]);
      if (indexFromRight > 1 && indexFromRight % 3 == 1) {
        buffer.write(separator);
      }
    }

    return '$sign${buffer.toString()}$decimalPart';
  }
}
