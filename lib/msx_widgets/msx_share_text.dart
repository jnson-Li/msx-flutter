/// 生成 X / 复制使用的完整分享文案：宣传语 + 邀请码（有才展示）+ 分享链接。
///
/// [title] 为宣传语，[codeLabel] 为"邀请码"本地化标签，[code] 为空或空字符串时
/// 不展示邀请码行，[url] 为已经拼好的分享链接。
String buildShareTextWithInviteCode({
  required String title,
  required String codeLabel,
  required String? code,
  required String url,
}) {
  if (code != null && code.isNotEmpty) {
    return '$title\n$codeLabel: $code\n$url';
  }
  return '$title\n$url';
}

/// Telegram 分享文案：宣传语中的换行合并为空格，保持单行
String buildTelegramShareText(String title) => title.replaceAll('\n', ' ');
