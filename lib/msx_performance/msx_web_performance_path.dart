/// 仅用于页面性能命名；不改变导航、鉴权或全局日志脱敏。
const msxWebPerformanceLocales = {
  'zh-CN', 'zh-TW', 'zh-HK', 'zh-cn', 'zh-tw', 'zh_CN', 'zh_TW',
  'en', 'es', 'id', 'ja', 'ko', 'ms', 'th', 'tr', 'vi', 'hi', 'pt',
  'zh', 'cn', 'tw', 'en-us', 'en-001', 'id-id', 'ko-kr', 'ja-jp',
  'es-us', 'vi-vn', 'ms-my',
};

final _performanceLocales = msxWebPerformanceLocales.map(RegExp.escape).join('|');
final _localePrefix = RegExp('^/(?:$_performanceLocales)(?=/|\$)');
final _hashLocalePrefix = RegExp('(/_hash)/(?:$_performanceLocales)(?=/|\$)');

/// 输入为已经脱敏的统计路径。仅移除路由的语言前缀。
String msxWebPerformancePathWithoutLocale(String path) {
  final route = path.replaceFirst(_localePrefix, '').replaceAllMapped(
      _hashLocalePrefix, (match) => match[1]!);
  return route.isEmpty ? '/' : route;
}

// 从 App 固定 H5 入口整理的完整路由结构。:publicNumber 保留公开详情的
// 纯数字编号，:articleNumber 也接受「编号-标题」。:id 和 :rest 保持脱敏。
// 具体入口见 common_url、社区、合伙人、股票开户、名人持仓及帮助中心。
const _routeTemplates = [
  'community', 'community/post/:publicNumber',
  'affiliate/application', 'affiliate/console', 'bd/backend',
  'msx-privileges-page', 'accounts/equity/open-account', 'accounts/register',
  'market/chance-list', 'market/chance-details/:publicNumber',
  'benefit-center', 'preipo', 'preipo/list', 'preipo/detail',
  'preipo/detail/:publicNumber',
  'activity/coupon', 'futures/hash-rate', 'rate', 'deposit-guide',
  'about', 'about-us', 'dsAuth', 'jupay-bindcard', 'jupay-order',
  'help-center', 'help_center', 'help-center/announcement/:rest',
  'agent-h5', 'help/forgot-password', 'search/click', 'launchpad', 'app',
  'research', 'research/:id/:articleNumber', 'research/:rest',
  'agreements/rwa-futures-service/en.html',
  'agreements/rwa-futures-service/zh.html',
  'agreements/futures-service/en.html', 'agreements/futures-service/zh.html',
  'privacy-protection', 'privacy', 'term-service', 'terms', 'agreement',
  'contact-us', 'game', 'games', 'open-api', 'open-api-dev',
];

final _publicNumber = RegExp(r'^[0-9]+$');
final _articleNumber = RegExp(r'^([0-9]+)(?:-.+)?$');

String _publicArticleNumber(String segment) =>
    _articleNumber.firstMatch(segment)?.group(1) ?? ':id';

/// 匹配完整路由模板；固定结构、语言位及明确的公开编号可以保留。
/// 包装目录与 hash 路由有独立边界，不能从任意路径中间截取业务名。
List<String>? _matchRoute(List<String> segments) {
  final prefix = <String>[];
  var rest = segments;
  if (rest.isNotEmpty && msxWebPerformanceLocales.contains(rest.first)) {
    prefix.add(rest.first);
    rest = rest.sublist(1);
  }
  if (rest.isEmpty) return prefix;
  // Zendesk 的文章和栏目链接允许数字编号带标题，标题及后续段仍脱敏。
  if (rest.length >= 4 && rest[0] == 'hc' &&
      msxWebPerformanceLocales.contains(rest[1]) &&
      const ['articles', 'sections', 'categories'].contains(rest[2])) {
    return [
      ...prefix,
      ...rest.take(3),
      _publicArticleNumber(rest[3]),
      ...rest.skip(4).map((_) => ':id'),
    ];
  }
  for (final template in _routeTemplates) {
    final parts = template.split('/');
    final tail = parts.last == ':rest';
    if (tail ? rest.length < parts.length : rest.length != parts.length) continue;
    var matches = true;
    final safe = <String>[];
    for (var i = 0; i < rest.length; i++) {
      final part = parts[i < parts.length ? i : parts.length - 1];
      if (part == ':publicNumber') {
        final segment = rest[i];
        safe.add(_publicNumber.hasMatch(segment) ? segment : ':id');
      } else if (part == ':articleNumber') {
        safe.add(_publicArticleNumber(rest[i]));
      } else if (part == ':id' || part == ':rest') {
        safe.add(':id');
      } else if (part == rest[i]) {
        safe.add(part);
      } else {
        matches = false;
        break;
      }
    }
    if (matches) return [...prefix, ...safe];
  }
  return null;
}

// 模板优先；仅由容器确认的业务站点可启用此启发式兜底。单词、混合大小写、
// 数字、地址和编码残留均不猜测为页面名；敏感字段起的整个尾部固定脱敏。
// 连字符短词仍可能是动态值，因此此规则不能代替服务端路由模板的确定性。
List<String>? _fallbackRoute(List<String> segments) {
  const sensitive = {
    'user', 'users', 'profile', 'token', 'session', 'signature', 'email',
    'phone', 'address', 'uid', 'invite', 'invitation', 'referral', 'ticket',
    'auth', 'sso', 'callback', 'password', 'secret', 'key', 'code',
  };
  final result = <String>[];
  var protectedTail = false;
  var hasPageName = false;
  var routeIndex = 0;
  for (var i = 0; i < segments.length; i++) {
    final segment = segments[i];
    if (i == 0 && msxWebPerformanceLocales.contains(segment)) {
      result.add(segment);
      continue;
    }
    protectedTail = protectedTail ||
        segment.toLowerCase().split('-').any(sensitive.contains);
    // 未登记的后续层级无法证明是 ID，只尝试识别业务首段，其余归为 unknown。
    final first = routeIndex++ == 0;
    final readable = first && !protectedTail && segment.length <= 32 &&
        RegExp(r'^[a-z]{2,}(?:-[a-z]{2,}){1,3}$').hasMatch(segment) &&
        !RegExp(r'^[a-f-]+$').hasMatch(segment);
    result.add(readable ? segment : 'unknown');
    hasPageName = hasPageName || readable;
  }
  return hasPageName ? result : null;
}

/// 默认仍只匹配模板；allowUrlFallback 必须来自容器的受信任源判断。
/// 不上传域名、凭证、query 或锚点，无法识别的路径固定为 /unknown。
String msxSanitizedWebPerformancePath(String? url,
    {bool allowUrlFallback = false}) {
  try {
    final uri = Uri.tryParse(url ?? '');
    if (uri == null || !['http', 'https'].contains(uri.scheme) ||
        !uri.hasAuthority || uri.host.isEmpty) {
      return '/_invalid';
    }
    List<String> clean(Iterable<String> parts) => parts
        .map((part) => part.split(';').first)
        .where((part) => part.isNotEmpty).toList();
    final path = clean(uri.pathSegments);
    final fragment = uri.fragment;
    List<String>? safe;
    if (fragment.startsWith('/') || fragment.startsWith('!/')) {
      final route = Uri.tryParse(
          fragment.startsWith('!') ? fragment.substring(1) : fragment);
      if (route != null && !route.hasAuthority && !route.hasScheme) {
        // 只接受已知的容器壳；未知主路径不能借合法 hash 页面名被放行。
        final shell = path.isEmpty || (path.length == 1 &&
            const ['app', 'h5', 'web', 'index.html', 'index.htm'].contains(path.first));
        final routeSegments = clean(route.pathSegments);
        final matched = _matchRoute(routeSegments) ??
            (allowUrlFallback ? _fallbackRoute(routeSegments) : null);
        if (shell && matched != null) safe = [...path, '_hash', ...matched];
      }
    } else {
      safe = _matchRoute(path) ??
          (allowUrlFallback ? _fallbackRoute(path) : null);
    }
    if (safe == null) return '/unknown';
    final bounded = <String>[];
    var length = 0;
    for (final segment in safe) {
      if (bounded.length >= 8 || length + segment.length + 1 > 90) {
        bounded.add('_more');
        break;
      }
      bounded.add(segment);
      length += segment.length + 1;
    }
    return '/${bounded.join('/')}';
  } on FormatException {
    return '/_invalid';
  }
}
