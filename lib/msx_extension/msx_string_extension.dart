import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

import 'package:msx/msx_common/msx_common_export.dart';

extension MSXJCStringEx on String {
  /// md5 加密
  String md5String() {
    return md5.convert(utf8.encode(this)).toString();
  }

  String omitAddress() {
    int length = this.length;
    if (length <= 10) {
      return "";
    }
    int start = 5;
    int end = length - 5;
    String prefix = substring(0, start); // 获取前三个字符
    String suffix = substring(end, length); // 获取后三个字符
    String stars = "*" * 3; // 生成中间的星号字符串
    String result = prefix + stars + suffix; // 拼接字符串
    return result;
  }

  /// 价格大于等于 10 时, 截断，保留 2 位小数； 例：12.3456 显示：12.34
  /// 如果价格 大于等于1，小于 10 时,截断，保留 4 位小数； 例：1.23456 显示：1.2345
  /// 当价格小于 1 时，保留6位有效数字。前导0数量大于等于4时，前导0缩写； 例：0.0000067 显示：0.0{5}67
  String onChainPriceFormat({
    int precision = 2,
    bool trimTrailZero = true,
  }) {
    if (_isAlreadyTBMKFormat()) {
      return this;
    }
    double? value = toDoubleOrNull();
    if (value != null) {
      if (value >= 10) {
        return toDecimalString(
                minDigits: 2, scale: 2, mode: MSXRoundingMode.truncate) ??
            this;
      } else if (value >= 1) {
        return toDecimalString(
                minDigits: 2, scale: 4, mode: MSXRoundingMode.truncate) ??
            this;
      } else {
        String number = value.toStringAsFixed(20);
        if (!number.contains('.')) return this;
        List<String> parts = number.split('.');
        String integerPart = parts[0];
        String decimalPart = parts[1];

        // 找到第一个非0的位置
        int firstNonZeroIndex = decimalPart.indexOf(RegExp(r'[1-9]'));
        if (firstNonZeroIndex == -1) {
          // 全部是0，不处理
          return '$integerPart';
        }

        if (firstNonZeroIndex >= 4) {
          // 截取保留的有效数字
          int end =
              (firstNonZeroIndex + precision).clamp(0, decimalPart.length);
          String keptDecimal = decimalPart.substring(0, end);

          if (trimTrailZero) {
            // 去除末尾多余的0
            keptDecimal = keptDecimal.replaceFirst(RegExp(r'0+$'), '');
          }
          return '$integerPart.0{$firstNonZeroIndex}${keptDecimal.substring(firstNonZeroIndex)}';
        } else {
          decimalPart = decimalPart.substring(0, 6);
          if (trimTrailZero) {
            // 去除末尾多余的0
            decimalPart = decimalPart.replaceFirst(RegExp(r'0+$'), '');
          }
          return '$integerPart.${decimalPart}';
        }
      }
    }
    return this;
  }

  /// 大于万亿用T缩写，保留两位小数
  /// 大于10亿用B缩写，保留两位小数
  /// 大于100万用M缩写，保留两位小数
  /// 大于1千用K缩写，保留两位小数
  /// 如果小于1千则规则与 onChainPriceFormat 相同
  String onChainQuantityFormat({
    bool showK = true,
    int precision = 2,
    bool trimTrailZero = true,
  }) {
    if (_isAlreadyTBMKFormat()) {
      return this;
    }
    double? value = toDoubleOrNull();
    if (value != null) {
      if (value >= 1000000000000) {
        // T
        var str = (value / 1000000000000).toDecimalString(
            minDigits: 2, scale: 2, mode: MSXRoundingMode.truncate);
        if (str != null)
          return "${str}T";
        else
          return this;
      } else if (value >= 1000000000) {
        // B
        var str = (value / 1000000000).toDecimalString(
            minDigits: 2, scale: 2, mode: MSXRoundingMode.truncate);
        if (str != null)
          return "${str}B";
        else
          return this;
      } else if (value >= 1000000) {
        //M
        var str = (value / 1000000).toDecimalString(
            minDigits: 2, scale: 2, mode: MSXRoundingMode.truncate);
        if (str != null)
          return "${str}M";
        else
          return this;
      } else if (showK && value >= 1000) {
        //K
        var str = (value / 1000).toDecimalString(
            minDigits: 2, scale: 2, mode: MSXRoundingMode.truncate);
        if (str != null)
          return "${str}K";
        else
          return this;
      } else
        return onChainPriceFormat(
            precision: precision, trimTrailZero: trimTrailZero);
    }
    return this;
  }

  /// 是否已经是 TBMK 格式字符串
  bool _isAlreadyTBMKFormat() {
    if (this.isEmpty) {
      return false;
    }
    String lastChar = this[this.length - 1];
    return ['T', 'B', 'M', 'K'].contains(lastChar.toUpperCase());
  }
}
