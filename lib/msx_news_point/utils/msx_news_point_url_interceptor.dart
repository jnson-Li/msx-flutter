import 'package:msx/msx_router/msx_route_scheme.dart';

/// 麦点链接解析结果类型
enum MSXNewsPointLinkType {
  /// 站内现货行情/K线页
  spot,

  /// 站内合约交易页
  contract,

  /// 站内麦点文章详情页（如 Banner 下发的 `/news-details/{id}`）
  article,

  /// 普通外部/活动网页链接（使用 App 内 WebView 打开）
  web,

  /// App 内链（`msxpro://app.com/...`，含旧版 `jcappinternal://jcapp.com/...`），交给 App 统一路由分发
  appRoute,

  /// 需要拦截、不做任何跳转的链接：危险或未知协议（javascript:、file: 等），
  /// 以及携带 `__token__` 等敏感占位符的站外链接（打开时会被替换成真实值发往站外）
  blocked,

  /// 空链接、无法解析或未识别的相对路径（如 `/about-us`、页内锚点 `#section`）
  invalid,
}

/// 麦点链接解析模型
class MSXNewsPointLinkResult {
  final MSXNewsPointLinkType type;
  final String? symbol;
  final String? rawUrl;

  /// 站内文章详情对应的文章 ID，仅 [MSXNewsPointLinkType.article] 有值
  final int? articleId;

  const MSXNewsPointLinkResult._({
    required this.type,
    this.symbol,
    this.rawUrl,
    this.articleId,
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

  factory MSXNewsPointLinkResult.article(int articleId, String rawUrl) =>
      MSXNewsPointLinkResult._(
        type: MSXNewsPointLinkType.article,
        articleId: articleId,
        rawUrl: rawUrl,
      );

  factory MSXNewsPointLinkResult.appRoute(String url) =>
      MSXNewsPointLinkResult._(
        type: MSXNewsPointLinkType.appRoute,
        rawUrl: url,
      );

  factory MSXNewsPointLinkResult.web(String url) =>
      MSXNewsPointLinkResult._(type: MSXNewsPointLinkType.web, rawUrl: url);

  factory MSXNewsPointLinkResult.invalid() =>
      const MSXNewsPointLinkResult._(type: MSXNewsPointLinkType.invalid);

  factory MSXNewsPointLinkResult.blocked() =>
      const MSXNewsPointLinkResult._(type: MSXNewsPointLinkType.blocked);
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

  /// WebView 打开前会被替换成当前线路域名的占位符（见 `handleWebViewUrl`），
  /// 链接域名直接写成这些占位符时，实际打开的是站内域名
  static const Set<String> hostPlaceholders = {
    '__jchost__',
    '__h5host__',
    '__financehost__',
  };

  /// WebView 打开前会被替换成用户敏感信息的占位符，不允许出现在站外链接中
  static const List<String> sensitivePlaceholders = ['__token__', '__userid__'];

  /// 把线路地址（`https://www.msx.com`、`www.msx.com:8443/path` 等）归一化为小写 host，
  /// 无法解析或为空时返回 null
  static String? normalizeHost(String? hostOrUrl) {
    final raw = hostOrUrl?.trim() ?? '';
    if (raw.isEmpty) return null;
    final withScheme = raw.contains('://') ? raw : 'https://$raw';
    final host = Uri.tryParse(withScheme)?.host.toLowerCase() ?? '';
    return host.isEmpty ? null : host;
  }

  /// 判断链接域名是否属于站内：固定白名单、调用方传入的当前线路域名，或域名占位符
  static bool _isInternalHost(
    Uri uri,
    String rawHref,
    Iterable<String> extraInternalHosts,
  ) {
    final host = uri.host.toLowerCase();
    if (internalHosts.contains(host)) return true;
    // 占位符替换按原始字符串区分大小写，必须原样出现才视为站内域名
    if (hostPlaceholders.contains(host) && rawHref.contains(host)) return true;
    return extraInternalHosts.any((item) => normalizeHost(item) == host);
  }

  /// 链接是否包含敏感占位符；同时检查原始串和 Uri 规范化结果，
  /// 避免 `%5F%5Ftoken%5F%5F` 这类编码写法绕过检查
  static bool _containsSensitivePlaceholder(String rawHref, Uri uri) {
    final normalized = uri.toString();
    return sensitivePlaceholders.any(
      (placeholder) =>
          rawHref.contains(placeholder) || normalized.contains(placeholder),
    );
  }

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

  /// 站内文章详情路由匹配正则
  /// Banner 下发的相对路径形如 `/news-details/23`
  static final RegExp _articleRegex = RegExp(
    r'^/news-details/([^/?#]+)',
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
  ///
  /// Banner 与富文本正文共用这一套规则：
  /// - 站内相对路径与站内域名按同一张路由表识别文章、现货、合约；
  /// - App 内链（`msxpro://app.com`，含旧版 `jcappinternal://jcapp.com`）交给 App 路由；
  /// - 其他 http/https 链接走应用内 WebView；
  /// - 危险或未知协议、带敏感占位符的站外链接一律拦截。
  ///
  /// [extraInternalHosts] 为当前线路及可切换线路的域名（可带 scheme、端口），
  /// 用于识别备用线路下的站内链接；不传时只按固定白名单识别。
  static MSXNewsPointLinkResult resolve(
    String? href, {
    Iterable<String> extraInternalHosts = const [],
  }) {
    if (href == null || href.trim().isEmpty) {
      return MSXNewsPointLinkResult.invalid();
    }

    final trimmedHref = href.trim();
    final uri = Uri.tryParse(trimmedHref);
    if (uri == null) {
      return MSXNewsPointLinkResult.invalid();
    }

    // 没有 scheme 的链接：仅站内相对路径（如 Banner 下发的 `/news-details/23`）按路由表识别。
    // `//host/path` 这类协议相对地址指向其他域名，不当作站内路径；未识别的相对路径保持 invalid。
    if (!uri.hasScheme) {
      if (uri.host.isNotEmpty) return MSXNewsPointLinkResult.invalid();
      return _matchInternalPath(uri.path, trimmedHref) ??
          MSXNewsPointLinkResult.invalid();
    }

    // http/https 以外的协议：只放行 App 内链，危险协议（javascript:、file: 等）与未知协议一律拦截。
    // App 内链可能再嵌套打开网页，带敏感占位符时无法确认最终域名，同样拦截。
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      if (_containsSensitivePlaceholder(trimmedHref, uri)) {
        return MSXNewsPointLinkResult.blocked();
      }
      if (_isAppRoute(trimmedHref)) {
        return MSXNewsPointLinkResult.appRoute(trimmedHref);
      }
      return MSXNewsPointLinkResult.blocked();
    }

    final isInternal = _isInternalHost(uri, trimmedHref, extraInternalHosts);

    // 站外链接带 __token__ 等占位符时，WebView 打开前会被替换成真实值并发往站外，直接拦截
    if (!isInternal && _containsSensitivePlaceholder(trimmedHref, uri)) {
      return MSXNewsPointLinkResult.blocked();
    }

    // 站内域名（固定白名单、当前线路域名或域名占位符）先按路由表识别原生页面
    if (isInternal) {
      final matched = _matchInternalPath(uri.path, trimmedHref);
      if (matched != null) return matched;
    }

    // 非行情内链或外部普通地址，一律归为 web 类型（走应用内 WebView）
    return MSXNewsPointLinkResult.web(trimmedHref);
  }

  /// 判断是否为 App 内链：旧版 `jcappinternal://jcapp.com` 先按全局规则转换，
  /// 再要求 scheme 与 host 都是 App 路由约定值，避免 `msxpro://其他host` 被误分发
  static bool _isAppRoute(String rawHref) {
    final normalized = MSXRouteScheme.normalizeLegacyUri(rawHref) ?? rawHref;
    final uri = Uri.tryParse(normalized);
    return uri != null && MSXRouteScheme.isInternalUri(uri);
  }

  /// 站内路由表：依次匹配文章详情、现货、合约；均未命中返回 null。
  /// 相对路径与站内域名绝对地址共用，保证两种写法跳转结果一致。
  static MSXNewsPointLinkResult? _matchInternalPath(
    String path,
    String rawHref,
  ) {
    // 1. 站内文章详情
    final articleId = _articleId(path);
    if (articleId != null) {
      return MSXNewsPointLinkResult.article(articleId, rawHref);
    }

    // 2. 现货深度链接
    final spotSymbol = _matchSymbol(_spotRegex, path);
    if (spotSymbol != null) {
      return MSXNewsPointLinkResult.spot(spotSymbol, rawHref);
    }

    // 3. 合约深度链接
    final contractSymbol = _matchSymbol(_contractRegex, path);
    if (contractSymbol != null) {
      return MSXNewsPointLinkResult.contract(contractSymbol, rawHref);
    }
    return null;
  }

  /// 按正则提取并解码 symbol，未命中、解码失败或为空时返回 null
  static String? _matchSymbol(RegExp regex, String path) {
    final symbol = _decodeSymbol(regex.firstMatch(path)?.group(1));
    return symbol != null && symbol.isNotEmpty ? symbol : null;
  }

  /// 从网页文章详情路径（`/news-details/{id}`）中解析文章 ID，
  /// 非文章详情路径或 ID 非法（缺失、非数字、非正数）时返回 null
  static int? articleIdFromPath(String path) => _articleId(path);

  /// 从路径中解析文章 ID，非文章详情路径或 ID 非法（缺失、非数字、非正数）时返回 null
  static int? _articleId(String path) {
    final match = _articleRegex.firstMatch(path);
    if (match == null) return null;
    final decoded = _decodeSymbol(match.group(1));
    if (decoded == null) return null;
    final id = int.tryParse(decoded);
    return id != null && id > 0 ? id : null;
  }
}
