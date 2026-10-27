/// 新建/重置密码规则；已有账户登录仍接受原密码，不复用此处校验。
class MSXAuthPasswordPolicy {
  const MSXAuthPasswordPolicy(this.value);
  final String value;
  bool get lengthValid => value.runes.length >= 8 && value.runes.length <= 32;
  bool get hasNumber => RegExp(r'[0-9]').hasMatch(value);
  bool get hasLowercase => RegExp(r'[a-z]').hasMatch(value);
  bool get hasUppercase => RegExp(r'[A-Z]').hasMatch(value);

  /// 密码字符集限制：仅允许 ASCII 可见非空白字符（33~126，即 ! 到 ~）。
  /// 支持包含键盘常见英文特殊符号（如 !@#$%^&* 等），但排除空格、控制字符、中文及 Emoji 等非 ASCII 字符。
  bool get isAsciiPrintable =>
      value.isNotEmpty && RegExp(r'^[\x21-\x7E]+$').hasMatch(value);

  /// 是否包含中文字符（\u4e00-\u9fa5）
  bool get hasChinese => RegExp(r'[\u4e00-\u9fa5]').hasMatch(value);

  /// 是否包含非法字符（包括中文、Emoji、全角字符、控制字符或空格）
  bool get hasInvalidCharacters =>
      value.isNotEmpty && !RegExp(r'^[\x21-\x7E]+$').hasMatch(value);

  bool get valid =>
      lengthValid &&
      hasNumber &&
      hasLowercase &&
      hasUppercase &&
      isAsciiPrintable;
}
