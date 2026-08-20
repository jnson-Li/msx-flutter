class MSXVaultNumberUtils{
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

    bool hasExplicitPositive = false;
    bool hasExplicitNegative = false;

    // 处理显式的正负号
    if (numStr.startsWith("+")) {
      hasExplicitPositive = true;
      numStr = numStr.replaceAll('+', '');
    } else if (numStr.startsWith('-')) {
      hasExplicitNegative = true;
      numStr = numStr.replaceAll('-', '');
    }

    // 2. 尝试解析为数字
    final numValue = num.tryParse(numStr) ?? 0;

    // 3. 确定最终的正负号（新增逻辑）
    bool isPositive = false;
    bool isNegative = false;

    if (hasExplicitPositive) {
      isPositive = true; // 显式+号优先
    } else if (hasExplicitNegative) {
      isNegative = true; // 显式-号优先
    } else {
      // 根据数值大小自动判断正负
      if (numValue > 0) {
        isPositive = true;
      } else if (numValue < 0) {
        isNegative = true;
      }
      // numValue == 0 时不加符号
    }

    // 4. 格式化为固定小数位数
    String result;
    if (numValue == 0) {
      result = "0";
    } else if (numValue.abs() % 1 == 0) { // 使用绝对值判断整数
      result = numValue.abs().toInt().toString(); // 使用绝对值
    } else {
      // 处理小数部分（使用绝对值）
      String absNumStr = numValue.abs().toString();
      List<String> parts = absNumStr.split('.');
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
      result = result.replaceAll(RegExp(r'\.$'), '');
    }

    // 5. 处理单位（如 m/b）
    final absValue = numValue.abs(); // 使用绝对值计算单位
    if (absValue >= 1000000000) {
      result = '${_divideAndFormat(absValue.toDouble(), 1000000000, decimalDigits)}b';
    } else if (absValue >= 10000000) {
      result = '${_divideAndFormat(absValue.toDouble(), 1000000, decimalDigits)}m';
    }

    // 6. 添加符号（新增逻辑）
    if (isPositive) {
      return '+$result';
    } else if (isNegative) {
      return '-$result';
    } else {
      return result; // 0 或不需符号
    }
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
  static String _divideAndFormat(double value, int divisor, int maxDecimalDigits) {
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
}