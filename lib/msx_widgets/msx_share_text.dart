/// 构造邀请码单行文案：中文环境下使用全角冒号加空格 "邀请码： CODE"，非中文环境使用 "Code: CODE"
String buildShareInviteCodeLine({
  required String codeLabel,
  required String? code,
  bool isZh = false,
}) {
  final cleanCode = code ?? '';
  final colon = isZh ? '： ' : ': ';
  return '$codeLabel$colon$cleanCode';
}

/// 兼容别名
String buildInviteCodeLine({
  required String codeLabel,
  required String? code,
  bool isZh = false,
}) =>
    buildShareInviteCodeLine(codeLabel: codeLabel, code: code, isZh: isZh);

/// 生成 Telegram / X / 复制使用的完整分享文案：宣传语 + 邀请码（有才展示）+ 分享链接。
///
/// [title] 为宣传语，支持保留换行；[codeLabel] 为"邀请码"本地化标签，[code] 为空或空字符串时
/// 不展示邀请码行，[url] 为已经拼好的分享链接，[isZh] 为是否是中文语言。
String buildShareTextWithInviteCode({
  required String title,
  required String codeLabel,
  required String? code,
  required String url,
  bool isZh = false,
}) {
  if (code != null && code.isNotEmpty) {
    final codeLine =
        buildShareInviteCodeLine(codeLabel: codeLabel, code: code, isZh: isZh);
    return '$title\n$codeLine\n$url';
  }
  return '$title\n$url';
}

/// 构造 Telegram 前半段文本（宣传语 + 邀请码行，由 Telegram 追加 url 形成完整邀请文案）
String buildTelegramShareTextWithInviteCode({
  required String title,
  required String codeLabel,
  required String? code,
  bool isZh = false,
}) {
  if (code != null && code.isNotEmpty) {
    final codeLine =
        buildShareInviteCodeLine(codeLabel: codeLabel, code: code, isZh: isZh);
    return '$title\n$codeLine';
  }
  return title;
}

/// 兼容方法：保留宣传语（不替换换行）
String buildTelegramShareText(String title) => title;

/// 麦点文章详情分享默认宣传语（中文全角逗号加空格 "前往MSX， 发现更多精彩内容"）
String buildNewsPointShareSlogan({bool isZh = true}) {
  return isZh
      ? '前往MSX， 发现更多精彩内容'
      : 'Go to MSX and discover more exciting content';
}

/// 麦点文章详情分享文案：宣传语 + 文章 URL
/// 如：
/// 前往MSX， 发现更多精彩内容
/// {文章URL}
String buildNewsPointShareText({
  required String url,
  String? slogan,
  bool isZh = true,
}) {
  final effectiveSlogan = (slogan != null && slogan.trim().isNotEmpty)
      ? slogan.trim()
      : buildNewsPointShareSlogan(isZh: isZh);
  final cleanUrl = url.trim();
  if (cleanUrl.isEmpty) {
    return effectiveSlogan;
  }
  return '$effectiveSlogan\n$cleanUrl';
}
