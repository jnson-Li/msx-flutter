/// 防钓鱼码合规示例（4–20 位字母或数字）
const String kAntiPhishingExampleCode = 'MSX387462';

final RegExp _antiPhishingCharsetRegex = RegExp(r'^[A-Za-z0-9]+$');

/// 校验防钓鱼码长度（4–20 个字符）
bool isAntiPhishingLengthValid(String value) =>
    value.length >= 4 && value.length <= 20;

/// 校验防钓鱼码字符集（仅英文或数字 A–Z, a–z, 0–9）
bool isAntiPhishingCharsetValid(String value) =>
    value.isNotEmpty && _antiPhishingCharsetRegex.hasMatch(value);

/// 校验防钓鱼码是否完全合规
bool isAntiPhishingCodeValid(String value) =>
    isAntiPhishingLengthValid(value) && isAntiPhishingCharsetValid(value);

/// 前端遮罩展示：保留首位 + 4 个星号（如 `w****`）
String maskAntiPhishingCode(String code) {
  final trimmed = code.trim();
  if (trimmed.isEmpty) return '';
  return '${trimmed.substring(0, 1)}****';
}
