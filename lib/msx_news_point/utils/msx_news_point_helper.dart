/// 麦点资讯数据清洗与辅助处理工具
/// 包含 HTML 转义字符还原与静态图片 CDN 域名规范化替换
class MSXNewsPointHelper {
  MSXNewsPointHelper._();

  /// 需被替换的历史/不可达图片域名列表
  static const List<String> stockIconReplaceDomains = [
    'https://testv2.test9529.xyz',
    'https://mystonks.org',
  ];

  /// 目标加速 CDN 域名
  static const String stockIconTargetDomain =
      'https://app1.fdahuiugga2da9cc.com';

  /// 将后端下发的 Unicode 转义字符还原为 HTML 标签
  ///
  /// 部分接口序列化时会将 `<` 转义为 `\u003c`，导致富文本解析器将其当做普通文本处理，
  /// 此处通过正则替换还原为合法的 HTML 标签字符。
  static String decodeHtml(String html) {
    if (html.isEmpty) return '';
    return html
        .replaceAll(r'\u003c', '<')
        .replaceAll(r'\u003e', '>')
        .replaceAll(r'\u0026', '&');
  }

  /// 规范化封面图或单张图片链接
  ///
  /// 若图片以不可达的历史域名开头，则重写为客户端当前可访问的静态资源 CDN 域名。
  static String? normalizeImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return url;
    final trimmedUrl = url.trim();

    for (final domain in stockIconReplaceDomains) {
      if (trimmedUrl.startsWith(domain)) {
        return '$stockIconTargetDomain${trimmedUrl.substring(domain.length)}';
      }
    }
    return trimmedUrl;
  }

  /// 预处理文章富文本正文
  ///
  /// 组合执行 HTML 实体反转义与正文内嵌图片的域名全局替换，保证富文本组件可正确加载图片。
  static String normalizeContentHtml(String? html) {
    if (html == null || html.trim().isEmpty) return '';

    // 1. 还原转义标签
    var processedHtml = decodeHtml(html.trim());

    // 2. 遍历替换正文内的历史图片域名
    for (final domain in stockIconReplaceDomains) {
      if (processedHtml.contains(domain)) {
        processedHtml = processedHtml.replaceAll(domain, stockIconTargetDomain);
      }
    }

    return processedHtml;
  }

  /// 关联标的、富文本行情链接跳转 K 线时使用的 symbol（参考首页行情的 `xxx_usdt` 写法）
  ///
  /// 处理步骤：
  /// 1. 去掉首尾空格并全部转小写，如 `AAPL.M-USDT` → `aapl.m-usdt`；
  /// 2. 从第一个特殊符号（点 `.`、斜杠 `/`、短横线 `-`、下划线 `_`、空格等非字母数字字符）处截断，
  ///    去掉符号及其后缀，如 `aapl.m-usdt` → `aapl`、`sol_usdt` → `sol`、`btc/usdt` → `btc`；
  /// 3. 没有分隔符但以 `usdt` 结尾的合约代码（如 `ethusdt`）去掉末尾 `usdt`，避免拼成 `ethusdt_usdt`；
  /// 4. 拼接 `_usdt` 后缀，如 `aapl_usdt`、`eth_usdt`。
  ///
  /// 处理后为空（输入为空或以特殊符号开头）时返回空字符串，由调用方放弃跳转。
  static String klineSymbol(String raw) {
    var base = raw.trim().toLowerCase();
    final separator = RegExp(r'[^a-z0-9]').firstMatch(base);
    if (separator != null) base = base.substring(0, separator.start);
    if (base.length > 4 && base.endsWith('usdt')) {
      base = base.substring(0, base.length - 4);
    }
    return base.isEmpty ? '' : '${base}_usdt';
  }
}
