/// 仅用于页面性能命名；不改变导航、鉴权或全局日志脱敏。
const msxWebPerformanceLocales = {
  'zh-CN', 'zh-TW', 'zh-HK', 'zh-cn', 'zh-tw', 'zh_CN', 'zh_TW',
  'en', 'es', 'id', 'ja', 'ko', 'ms', 'th', 'tr', 'vi', 'hi', 'pt',
  'zh', 'cn', 'tw', 'en-us', 'en-001', 'id-id', 'ko-kr', 'ja-jp',
  'es-us', 'vi-vn', 'ms-my',
};

// 从 App 固定 H5 入口整理的完整路由结构。:id 无条件脱敏，:rest 的
// 所有剩余段都脱敏，即便其原文恰好是其他页面名，也不按静态词放行。
// 具体入口见 common_url、社区、合伙人、股票开户、名人持仓及帮助中心。
const _routeTemplates = [
  'community', 'community/post/:id',
  'affiliate/application', 'affiliate/console', 'bd/backend',
  'msx-privileges-page', 'accounts/equity/open-account', 'accounts/register',
  'market/chance-list', 'market/chance-details/:id',
  'benefit-center', 'preipo', 'preipo/list', 'preipo/detail', 'preipo/detail/:id',
  'activity/coupon', 'futures/hash-rate', 'rate', 'deposit-guide',
  'about', 'about-us', 'dsAuth', 'jupay-bindcard', 'jupay-order',
  'help-center', 'help_center', 'help-center/announcement/:rest',
  'agent-h5', 'help/forgot-password', 'search/click', 'launchpad', 'app',
  'research', 'research/:rest',
  'agreements/rwa-futures-service/en.html',
  'agreements/rwa-futures-service/zh.html',
  'agreements/futures-service/en.html', 'agreements/futures-service/zh.html',
  'privacy-protection', 'privacy', 'term-service', 'terms', 'agreement',
  'contact-us', 'game', 'games', 'open-api', 'open-api-dev',
];

/// 匹配完整路由模板；只允许语言位或模板中的固定结构保留原文。
/// 包装目录与 hash 路由有独立边界，不能从任意路径中间截取业务名。
List<String>? _matchRoute(List<String> segments) {
  final prefix = <String>[];
  var rest = segments;
  if (rest.isNotEmpty && msxWebPerformanceLocales.contains(rest.first)) {
    prefix.add(rest.first);
    rest = rest.sublist(1);
  }
  if (rest.isEmpty) return prefix;
  // Zendesk 的文章/栏目标识包括标题，全部作为动态值，不枚举公开文章 ID。
  if (rest.length >= 4 && rest[0] == 'hc' &&
      msxWebPerformanceLocales.contains(rest[1]) &&
      const ['articles', 'sections', 'categories'].contains(rest[2])) {
    return [...prefix, ...rest.take(3), ...rest.skip(3).map((_) => ':id')];
  }
  for (final template in _routeTemplates) {
    final parts = template.split('/');
    final tail = parts.last == ':rest';
    if (tail ? rest.length < parts.length : rest.length != parts.length) continue;
    var matches = true;
    final safe = <String>[];
    for (var i = 0; i < rest.length; i++) {
      final part = parts[i < parts.length ? i : parts.length - 1];
      if (part == ':id' || part == ':rest') {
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

/// 不上传域名、凭证、query 或锚点。未知完整路由固定归为 /unknown，
/// 不再因某个动态值恰好命中业务词而泄露该值。畸形 URL 固定为 /_invalid。
String msxSanitizedWebPerformancePath(String? url) {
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
        final matched = _matchRoute(clean(route.pathSegments));
        if (shell && matched != null) safe = [...path, '_hash', ...matched];
      }
    } else {
      safe = _matchRoute(path);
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
