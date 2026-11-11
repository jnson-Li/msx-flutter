/// 麦点链接解析结果类型
enum MSXNewsPointLinkType {
  /// 站内现货行情/K线页
  spot,

  /// 站内合约交易页
  contract,

  /// 普通外部/活动网页链接（使用 App 内 WebView 打开）
  web,

  /// 非法或不支持的链接协议（如 javascript: 等）
  invalid,
}

/// 麦点链接解析模型
class MSXNewsPointLinkResult {
  final MSXNewsPointLinkType type;
  final String? symbol;
  final String? rawUrl;

  const MSXNewsPointLinkResult._({
    required this.type,
    this.symbol,
    this.rawUrl,
  });

  factory MSXNewsPointLinkResult.spot(String symbol, String rawUrl) =>
      MSXNewsPointLinkResult._(
        type: MSXNewsPointLinkType.spot,
        symbol: symbol,
        rawUrl: rawUrl,
      );

  factory MSXNewsPointLinkResult.contract(String symbol, String rawUrl) =>
      MSXNewsPointLinkResult._(
        type: MSXNewsPointLinkType.contract,
        symbol: symbol,
        rawUrl: rawUrl,
      );

  factory MSXNewsPointLinkResult.web(String url) =>
      MSXNewsPointLinkResult._(type: MSXNewsPointLinkType.web, rawUrl: url);

  factory MSXNewsPointLinkResult.invalid() =>
      const MSXNewsPointLinkResult._(type: MSXNewsPointLinkType.invalid);
}

/// 麦点文章富文本超链接拦截器
/// 负责识别站内行情深度链接、外部链接及危险链接过滤
class MSXNewsPointUrlInterceptor {
  MSXNewsPointUrlInterceptor._();

  /// 站内行情链接的域名白名单
  static const Set<String> internalHosts = {
    'msx.com',
    'www.msx.com',
    'x.msx.com',
  };

  /// 现货行情路由匹配正则
  /// 兼容 `/trade/rwa/spot/SYMBOL` 与 `/stock-details/SYMBOL`
  static final RegExp _spotRegex = RegExp(
    r'^/(?:trade/rwa/spot|stock-details)/([^/?#]+)',
    caseSensitive: false,
  );

  /// 合约交易路由匹配正则
  /// 兼容 `/trade/rwa/contract/SYMBOL` 与 `/contract-trading/SYMBOL`
  static final RegExp _contractRegex = RegExp(
    r'^/(?:trade/rwa/contract|contract-trading)/([^/?#]+)',
    caseSensitive: false,
  );

  /// 解码链接路径里的 symbol
  ///
  /// 文章正文由运营编辑，可能出现不完整的百分号编码（如 `%E0%A4%A`），
  /// 此时 [Uri.decodeComponent] 会抛出 [FormatException]（非法 UTF-8）或 [ArgumentError]
  /// （百分号编码被截断）。解码失败返回 null，
  /// 调用方不把它当作行情内链，而是退回普通网页链接，避免点击链接时崩溃。
  static String? _decodeSymbol(String? raw) {
    if (raw == null) return null;
    try {
      return Uri.decodeComponent(raw).trim();
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  /// 解析超链接地址，判定目标跳转动作
  static MSXNewsPointLinkResult resolve(String? href) {
    if (href == null || href.trim().isEmpty) {
      return MSXNewsPointLinkResult.invalid();
    }

    final trimmedHref = href.trim();
    Uri uri;
    try {
      uri = Uri.parse(trimmedHref);
    } catch (_) {
      return MSXNewsPointLinkResult.invalid();
    }

    // 协议安全校验：仅允许 http 与 https 协议，拦截其他伪协议
    if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return MSXNewsPointLinkResult.invalid();
    }

    final host = uri.host.toLowerCase();

    // 判断是否命中自家域名集合
    if (internalHosts.contains(host)) {
      final path = uri.path;

      // 1. 匹配现货深度链接
      final spotMatch = _spotRegex.firstMatch(path);
      if (spotMatch != null && spotMatch.groupCount >= 1) {
        final symbol = _decodeSymbol(spotMatch.group(1));
        if (symbol != null && symbol.isNotEmpty) {
          return MSXNewsPointLinkResult.spot(symbol, trimmedHref);
        }
      }

      // 2. 匹配合约深度链接
      final contractMatch = _contractRegex.firstMatch(path);
      if (contractMatch != null && contractMatch.groupCount >= 1) {
        final symbol = _decodeSymbol(contractMatch.group(1));
        if (symbol != null && symbol.isNotEmpty) {
          return MSXNewsPointLinkResult.contract(symbol, trimmedHref);
        }
      }
    }

    // 非行情内链或外部普通地址，一律归为 web 类型（走应用内 WebView）
    return MSXNewsPointLinkResult.web(trimmedHref);
  }
}
