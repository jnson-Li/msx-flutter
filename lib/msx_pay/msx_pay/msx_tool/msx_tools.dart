/// 根据单次按键更新当前的输入字符串（只接受 '0'..'9', '.', DELETE_KEY）
/// 新增可选参数 [maxDecimalDigits]：若非 null，则限制小数部分最多允许多少位。
String getTextFromKeyword(String current, String key, {int? maxDecimalDigits}) {
  // 防御性：避免 null
  current = current ?? '';

  // 1) 删除键：删除最后一个字符（空串保持空串）
  if (key == "delete") {
    if (current.isEmpty) return '';
    return current.substring(0, current.length - 1);
  }

  // 2) 判断按键类型（只处理数字或小数点）
  final isDigit = RegExp(r'^[0-9]$').hasMatch(key);
  final isDot = key == '.';
  if (!isDigit && !isDot) return current; // 忽略其它按键（防卫）

  // 处理当 maxDecimalDigits == 0 的特殊情况（表示不允许小数）
  if (maxDecimalDigits != null && maxDecimalDigits == 0 && isDot) {
    // 不允许小数点，直接忽略
    return current;
  }

  // 3) 小数点处理
  if (isDot) {
    // 已有小数点则忽略
    if (current.contains('.')) return current;
    // 空串时按 '.' -> '0.' （若 maxDecimalDigits==0 已在上面被拦截）
    if (current.isEmpty) return '0.';
    // 否则直接追加 '.'
    return current + '.';
  }

  // 4) 数字处理
  // 4.1 当前为空：首位
  if (current.isEmpty) {
    // 首位按 '0' -> '0'
    if (key == '0') return '0';
    // 首位按 1..9 -> 直接返回该数字
    return key;
  }

  // 4.2 current 为单独 '0' 且没有小数点：按非 0 的数字应替换掉 '0'（避免 '05'）
  if (current == '0') {
    if (key == '0') return '0'; // '0' + '0' => '0'
    return key; // '0' + '5' => '5'
  }

  // 4.3 如果 current 以 '0' 开头但没有小数点（异常情况，例如 '00'），安全去掉前导零再追加
  if (!current.contains('.') && current.length > 1 && current.startsWith('0')) {
    final trimmed = current.replaceFirst(RegExp(r'^0+'), '');
    final base = trimmed.isEmpty ? '' : trimmed;
    return base + key;
  }

  // 4.4 有小数点或正常整数情况：在追加数字前若有小数点需要检查小数位是否已满
  if (current.contains('.')) {
    final parts = current.split('.');
    final frac = parts.length > 1 ? parts[1] : '';
    if (maxDecimalDigits != null && frac.length >= maxDecimalDigits) {
      // 小数部分已达到精度上限，忽略额外数字
      return current;
    }
    return current + key;
  }

  // 无小数点的普通整数追加
  return current + key;
}
