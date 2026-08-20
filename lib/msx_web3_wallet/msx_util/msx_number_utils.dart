//数字转换
import 'dart:math';
import 'dart:math' as math;

import 'package:intl/intl.dart';

class MSXNumberUtils {
  //这是整数全部显示，小数最多18位
  static String formatNumberWithFullInt(dynamic number,
      {int maxDecimals = 18}) {
    num? parsedNumber;
    if (number is num) {
      parsedNumber = number;
    } else if (number is String) {
      parsedNumber = num.tryParse(number);
    }

    if (parsedNumber == null) return '--';

    // 分离整数和小数部分
    final isNegative = parsedNumber < 0;
    final absNumber = parsedNumber.abs();
    final intPart = absNumber.truncate();
    final decimalPart = absNumber - intPart;

    // 处理小数部分（向下取整 + 限制位数）
    String decimalStr = '';
    if (maxDecimals > 0 && decimalPart > 0) {
      final multiplier = pow(10, maxDecimals);
      final truncatedDecimal =
          (decimalPart * multiplier).truncate() / multiplier;
      decimalStr = truncatedDecimal.toString().split('.').last;
      decimalStr =
          decimalStr.padRight(maxDecimals, '0').substring(0, maxDecimals);
    }

    // 组合结果
    final sign = isNegative ? '-' : '';
    return decimalStr.isEmpty
        ? '$sign$intPart'
        : (decimalStr.replaceAll(RegExp(r'0+$'), '').isEmpty
            ? '$sign$intPart'
            : '$sign$intPart.${decimalStr.replaceAll(RegExp(r'0+$'), '')}');
  }

  static String formatBigNumber(dynamic number, {int maxDecimals = 6}) {
    num? parsedNumber;
    if (number is num) {
      parsedNumber = number;
    } else if (number is String) {
      parsedNumber = num.tryParse(number);
    }

    if (parsedNumber == null) return '----';

    // 负数的情况也考虑下
    final absNumber = parsedNumber.abs();
    final isNegative = parsedNumber < 0;

    // 单位计算
    String suffix;
    num divisor;
    if (absNumber >= 1e12) {
      suffix = 'T';
      divisor = 1e12;
    } else if (absNumber >= 1e9) {
      suffix = 'B';
      divisor = 1e9;
    } else if (absNumber >= 1e6) {
      suffix = 'M';
      divisor = 1e6;
    }
    // else if (absNumber >= 1e3) {
    //   suffix = 'K';
    //   divisor = 1e3;
    // }*/
    else {
      return _formatSmallNumber(parsedNumber, maxDecimals, isNegative);
    }

    // 大数字格式化
    final divided = parsedNumber / divisor;
    final fixed = _floorDecimal(divided, maxDecimals);
    return '${isNegative ? '-' : ''}$fixed$suffix';
  }

  static String formatBigNumberToMbt(dynamic number,
      {int maxDecimals = 6, int mbtMaxDecimals = 2}) {
    num? parsedNumber;
    if (number is num) {
      parsedNumber = number;
    } else if (number is String) {
      parsedNumber = num.tryParse(number);
    }

    if (parsedNumber == null) return '----';

    // 负数的情况也考虑下
    final absNumber = parsedNumber.abs();
    final isNegative = parsedNumber < 0;

    // 单位计算
    String suffix;
    num divisor;
    if (absNumber >= 1e12) {
      suffix = 'T';
      divisor = 1e12;
    } else if (absNumber >= 1e9) {
      suffix = 'B';
      divisor = 1e9;
    } else if (absNumber >= 1e6) {
      suffix = 'M';
      divisor = 1e6;
    }
    // else if (absNumber >= 1e3) {
    //   suffix = 'K';
    //   divisor = 1e3;
    // }*/
    else {
      return _formatSmallNumber(parsedNumber, maxDecimals, isNegative);
    }

    // 大数字格式化
    final divided = parsedNumber / divisor;
    final fixed = _floorDecimal(divided, mbtMaxDecimals);
    return '${isNegative ? '-' : ''}$fixed$suffix';
  }

  // 处理小于1000的数字
  static String _formatSmallNumber(
      num number, int maxDecimals, bool isNegative) {
    final fixed = _floorDecimal(number, maxDecimals);
    return isNegative ? '-$fixed' : fixed;
  }

  // 向下取整核心逻辑
  static String _floorDecimal(num value, int maxDecimals) {
    final multiplier = pow(10, maxDecimals);
    final truncated = (value * multiplier).truncate() / multiplier;
    return truncated
        .toStringAsFixed(maxDecimals)
        .replaceAll(RegExp(r'\.?0+$'), '');
  }

  static String formatFullNumber(
    dynamic input, {
    int? maxDecimalDigits, // 不传则显示所有小数位
    String nullPlaceholder = '--',
  }) {
    // 处理null/空字符串
    if (input == null || (input is String && input.trim().isEmpty)) {
      return nullPlaceholder;
    }

    // 统一转为字符串处理（避免double精度丢失）
    String numStr;
    if (input is num) {
      numStr = input.toString();
    } else if (input is String) {
      numStr = input.replaceAll(',', ''); // 清理千分位
    } else {
      return nullPlaceholder;
    }

    // 分离整数和小数部分
    final parts = numStr.split('.');
    final intPart = parts[0];
    String decimalPart = parts.length > 1 ? parts[1] : '';

    // 处理小数位数限制
    if (maxDecimalDigits != null &&
        decimalPart.length > maxDecimalDigits) {
      decimalPart = decimalPart.substring(0, maxDecimalDigits);
    }

    // 组合结果
    return decimalPart.isEmpty ? intPart : '$intPart.$decimalPart';
  }

  static String formatFullNumberWithSeparator(dynamic input,
      {String locale = 'en_US', int? maxDecimalDigits}) {
    final raw =
        formatFullNumber(input, maxDecimalDigits: maxDecimalDigits);
    if (raw == '--') return raw;

    final parts = raw.split('.');
    final intPart =
        NumberFormat.decimalPattern(locale).format(int.parse(parts[0]));
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  ///资产的文字样式
  @Deprecated("暂时废弃")
  static String formatNumberCustom({
    required dynamic input,
    int decimalDigits = 6, // 默认6位小数
    bool ceilDecimal = true, // 是否向上取整
  }) {
    assert(decimalDigits >= 0, '小数位数不能为负数');

    final numStr = input.toString().trim();

    if (!RegExp(r'^-?\d+\.?\d*([eE][-+]?\d+)?$').hasMatch(numStr)) {
      return '----';
    }

    // 分离符号、整数、小数部分
    final isNegative = numStr.startsWith('-');
    final absStr = isNegative ? numStr.substring(1) : numStr;

    var parts = absStr.split('.');
    var integerStr = parts[0];
    var decimalStr = parts.length > 1 ? parts[1] : '0';

    if (absStr.contains('e') || absStr.contains('E')) {
      final numValue = double.tryParse(numStr) ?? 0;
      return formatNumberCustom(
        input: numValue.toString(),
        decimalDigits: decimalDigits,
        ceilDecimal: ceilDecimal,
      );
    }

    // 格式化整数部分（千分位逗号）
    final integerNum = int.tryParse(integerStr) ?? 0;
    final formattedInteger = NumberFormat('#,###').format(integerNum);

    // 处理小数部分
    String finalDecimal;
    if (decimalDigits > 0) {
      if (decimalStr.isNotEmpty) {
        // 截取/补全到目标位数
        final effectiveDecimal = decimalStr.length > decimalDigits
            ? decimalStr.substring(0, decimalDigits)
            : decimalStr.padRight(decimalDigits, '0');

        final decimalNum = int.parse(effectiveDecimal);
        final decimalValue = decimalNum / pow(10, effectiveDecimal.length);

        // 向上取整或四舍五入
        final multiplier = pow(10, decimalDigits);
        final processedValue = ceilDecimal
            ? (decimalValue * multiplier).ceil()
            : (decimalValue * multiplier).round();

        // 处理进位
        if (processedValue >= multiplier) {
          integerStr = (integerNum + 1).toString();
          finalDecimal = '.${'0' * decimalDigits}';
        } else {
          finalDecimal =
              '.${processedValue.toString().padLeft(decimalDigits, '0')}';
        }
      } else {
        finalDecimal = '.${'0' * decimalDigits}';
      }
    } else {
      // 不保留小数时直接取整
      final roundedInteger = ceilDecimal
          ? integerNum + (decimalStr != '0' ? 1 : 0)
          : integerNum;
      return '${isNegative ? '-' : ''}${NumberFormat('#,###').format(roundedInteger)}';
    }

    return '${isNegative ? '-' : ''}$formattedInteger$finalDecimal';
  }

  ///总资产的判断
  static String totalAsset(
    dynamic input, {
    int decimalDigits = 2,
  }) {
    final num? value = _parseNumber(input);
    if (value == null) return "0.00";
    if (value < 0.01 && value > 0) {
      return "<\$0.01";
    } else if (value == 0) {
      return "\$0.00";
    }
    return commonFormatNumber(input: input, decimalDigits: decimalDigits);
  }

  static bool visSymbol(
    dynamic input,
  ) {
    final num? value = _parseNumber(input);
    if (value == null) return true;
    if (value < 0.01) {
      return false;
    }
    return true;
  }

  ///判断资产变动
  static String assetChange(dynamic input,
      {int decimalDigits = 2, bool needSymbol = false}) {
    final num? value = _parseNumber(input);
    if (value == null) return "0.00";

    if (value >= 0.01) {
      return commonFormatNumber(
          input: input,
          decimalDigits: decimalDigits,
          needSymbol: needSymbol);
    } else if (value > 0 && value < 0.01) {
      return "<${getSymbol(input)}\$0.01";
    } else if (value < 0 && value > -0.01) {
      return ">${getSymbol(input)}\$0.01";
    } else if (value <= -0.01) {
      return commonFormatNumber(
          input: input,
          decimalDigits: decimalDigits,
          needSymbol: needSymbol);
    } else {
      return "0.00";
    }
  }

  static String getSymbol(dynamic input) {
    if (input is String) {
      if (input.contains("+")) {
        return "+";
      } else if (input.contains("--")) {
        return "--";
      } else if (input.contains("-")) {
        return "-";
      } else {
        return "";
      }
    }
    return "";
  }

  ///资产变化率
  static String assetChangeRate(dynamic input,
      {int decimalDigits = 2, bool needSymbol = false}) {
    final num? value = _parseNumber(input);
    if (value == null) return "0.00";

    if (value >= 0.01 || value <= -0.01) {
      return commonFormatNumber(
          input: input,
          decimalDigits: decimalDigits,
          needSymbol: needSymbol);
    } else {
      return "0.00";
    }
  }

  ///
  static String otherRate(dynamic input,
      {int decimalDigits = 2, bool needSymbol = false}) {
    final num? value = _parseNumber(input);
    if (value == null) return "0.00";

    if (value != 0) {
      return commonFormatNumber(
          input: input,
          decimalDigits: decimalDigits,
          needSymbol: needSymbol);
    } else {
      return "0.00";
    }
  }

  static num? _parseNumber(dynamic input) {
    if (input == null) return null;
    if (input is num) return input;
    if (input is String) {
      final cleaned = input.replaceAll(",", "").trim();
      return num.tryParse(cleaned);
    }
    return null;
  }

  ///公共的展示逻辑
  static String commonFormatNumber({
    dynamic input,
    int decimalDigits = 2, // 默认保留2位小数
    bool needSymbol = false,
  }) {
    // 1. 输入校验和转换为字符串
    String numStr;
    try {
      if (input == null) {
        return "--";
      }
      numStr = input is String ? input : input.toString();
      if (numStr.isEmpty) {
        return "--";
      }
    } catch (e) {
      return "--";
    }

    bool isNegative = false;
    bool isPositive = false;
    // 处理正负号
    if (numStr.startsWith("+")) {
      isPositive = true;
      numStr = numStr.replaceAll('+', '');
    } else if (numStr.startsWith('-')) {
      isNegative = true;
      numStr = numStr.replaceAll('-', '');
    }

    // 2. 尝试解析为数字
    final numValue = num.tryParse(numStr) ?? 0;

    // 3. 格式化为固定小数位数（强制保留两位小数）
    String result;
    if (numValue % 1 == 0) {
      // 如果是整数，强制补 .00
      result = '${numValue.toInt()}.${'0' * decimalDigits}';
    } else {
      // 非整数，按原逻辑处理
      List<String> parts = numStr.split('.');
      String integerPart = parts[0];
      String decimalPart = parts.length > 1 ? parts[1] : '';

      // 截断小数部分
      if (decimalDigits > 0 && decimalPart.length > decimalDigits) {
        decimalPart = decimalPart.substring(0, decimalDigits);
      } else if (decimalPart.length < decimalDigits) {
        // 不足位数补零
        decimalPart = decimalPart.padRight(decimalDigits, '0');
      }

      // 添加千分位分隔符
      String formattedInteger = _addThousandSeparator(integerPart);
      result = decimalPart.isEmpty
          ? formattedInteger
          : '$formattedInteger.$decimalPart';
      result = result.replaceAll(RegExp(r'\.$'), ''); // 移除多余的小数点
    }

    // 4. 处理单位（如 m/b）
    if (numValue >= 1000000000) {
      result =
          '${_divideAndFormat(numValue.toDouble(), 1000000000, decimalDigits)}b';
    } else if (numValue >= 10000000) {
      result =
          '${_divideAndFormat(numValue.toDouble(), 1000000, decimalDigits)}m';
    }

    // 5. 添加符号
    return needSymbol
        ? isPositive
            ? '+$result'
            : isNegative
                ? '-$result'
                : result
        : result;
  }

  ///展示数量
  static String commonAmountFormatNumber({
    dynamic input,
    int decimalDigits = 2, // 默认保留2位小数
  }) {
    // 1. 输入校验和转换为字符串
    String numStr;
    try {
      if (input == null) {
        return "--";
      }
      numStr = input is String ? input : input.toString();
      if (numStr.isEmpty) {
        return "--";
      }
    } catch (e) {
      return "--";
    }

    bool isNegative = false;
    bool isPositive = false;
    // 处理正负号
    if (numStr.startsWith("+")) {
      isPositive = true;
      numStr = numStr.replaceAll('+', '');
    } else if (numStr.startsWith('-')) {
      isNegative = true;
      numStr = numStr.replaceAll('-', '');
    }

    // 2. 尝试解析为数字
    final numValue = num.tryParse(numStr) ?? 0;

    // 3. 格式化为固定小数位数（不再强制补零）
    String result;
    if (numValue == 0) {
      // 直接返回 "0"
      result = "0";
    } else if (numValue % 1 == 0) {
      // 如果是整数且不为0，直接显示整数部分
      result = numValue.toInt().toString();
    } else {
      // 非整数，按原逻辑处理小数部分
      List<String> parts = numStr.split('.');
      String integerPart = parts[0];
      String decimalPart = parts.length > 1 ? parts[1] : '';

      // 截断小数部分
      if (decimalDigits > 0 && decimalPart.length > decimalDigits) {
        decimalPart = decimalPart.substring(0, decimalDigits);
      }

      // 添加千分位分隔符
      String formattedInteger = _addThousandSeparator(integerPart);
      result = decimalPart.isEmpty
          ? formattedInteger
          : '$formattedInteger.$decimalPart';
      result = result.replaceAll(RegExp(r'\.$'), ''); // 移除多余的小数点
    }

    // 4. 处理单位（如 m/b）
    if (numValue >= 1000000000) {
      result =
          '${_divideAndFormat(numValue.toDouble(), 1000000000, decimalDigits)}b';
    } else if (numValue >= 10000000) {
      result =
          '${_divideAndFormat(numValue.toDouble(), 1000000, decimalDigits)}m';
    }

    // 5. 添加符号
    return isPositive
        ? '+$result'
        : isNegative
            ? '-$result'
            : result;
  }

// 添加千分位分隔符（纯字符串操作）
  static String _addThousandSeparator(String number) {
    String result = '';
    int count = 0;
    for (int i = number.length - 1; i >= 0; i--) {
      result = number[i] + result;
      count++;
      if (count % 3 == 0 && i != 0) {
        result = ',$result';
      }
    }
    return result;
  }

// 处理大数除法并格式化
  static String _divideAndFormat(
      double value, int divisor, int maxDecimalDigits) {
    String result = (value / divisor).toString();
    List<String> parts = result.split('.');
    String integerPart = parts[0];
    String decimalPart = parts.length > 1 ? parts[1] : '';

    if (maxDecimalDigits > 0 && decimalPart.length > maxDecimalDigits) {
      decimalPart = decimalPart.substring(0, maxDecimalDigits);
    }

    String formattedInteger = _addThousandSeparator(integerPart);

    return decimalPart.isEmpty
        ? formattedInteger
        : '$formattedInteger.${decimalPart.replaceAll(RegExp(r'0+$'), '')}';
  }

  //保留几位有效非零数字
  static String truncateFractionDigits(
      {dynamic value, int nonZeroDigits = 2}) {
    num? parsedNumber;
    if (value is num) {
      parsedNumber = value;
    } else if (value is String) {
      parsedNumber = num.tryParse(value);
    }
    if (parsedNumber == null) return '--';
    String s = value.toString();
    if (!s.contains('.')) return s;

    int dotIndex = s.indexOf('.');
    int count = 0;
    int end = s.length;

    for (int i = dotIndex + 1; i < s.length; i++) {
      if (s[i] != '0') {
        count++;
        if (count == nonZeroDigits) {
          end = i + 1;
          break;
        }
      }
    }

    return s.substring(0, end);
  }

  static String formatPriceAmount(dynamic input) {
    final num? amount = _parseNumber(input);
    if (amount == null) return "0.00";
    if (amount >= 1) {
      // 情况1: >=1 取两位小数，向下取整
      final truncated = (amount * 100).truncate() / 100;
      // 格式化，强制显示两位小数
      final formatter = truncated >= 1000
          ? NumberFormat("#,##0.00", "en_US") // 有千分位
          : NumberFormat("0.00", "en_US"); // 无千分位

      return formatter.format(truncated);
    } else if (amount > 0.0001) {
      // 情况2: >0.00001且<1 取四位有效数字，向下取整，不保留末尾的0
      final power = amount
          .toStringAsFixed(20)
          .split('.')[1]
          .indexOf(RegExp(r'[1-9]'));
      final scale = power + 4;
      final truncated =
          (amount * math.pow(10, scale)).truncate() / math.pow(10, scale);
      final str = truncated.toStringAsFixed(scale);

      // 移除末尾的0和小数点后的无意义0
      final regex = RegExp(r'([.]*0+)(?!.*\d)');
      return str.replaceAll(regex, '');
    } else if (amount <= 0.0001 && amount > 0) {
      // 情况3: <=0.00001 保留2位有效数字，使用缩写样式
      final scientific = amount.toStringAsExponential(2);
      final parts = scientific.split('e-');
      if (parts.length == 2) {
        final exponent = parts[1];
        final digits = parts[0].replaceAll('.', '');
        final leadingZeroCount = (int.parse(exponent) - 1).toString();

        return '0.0${_toSubscript(leadingZeroCount)}${digits.substring(0, 2)}';
      }
      return amount.toString();
    } else {
      return "0.00";
    }
  }

  /// 数字转下标字符映射表
  static const Map<String, String> _subscriptDigits = {
    '0': '₀',
    '1': '₁',
    '2': '₂',
    '3': '₃',
    '4': '₄',
    '5': '₅',
    '6': '₆',
    '7': '₇',
    '8': '₈',
    '9': '₉',
  };
  /// 将数字字符串转换为下标格式
  static String _toSubscript(String numberStr) {
    return numberStr.split('').map((c) => _subscriptDigits[c] ?? c).join();
  }

}
