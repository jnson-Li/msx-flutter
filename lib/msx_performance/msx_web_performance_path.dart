/// 路径段必须是已确认的静态业务词。未知段不猜测为页面名，避免昵称、
/// 订单号、卡号、签名或第三方外链中的短 Token 被误当成静态路径上报。
/// 这里只维护路径结构，不限制 WebView 导航，也不读取用户/环境配置。
const _staticSegments = {
  'zh-CN',
  'zh-TW',
  'zh-cn',
  'zh-tw',
  'en',
  'es',
  'id',
  'ja',
  'ko',
  'ms',
  'th',
  'tr',
  'vi',
  'zh',
  'cn',
  'tw',
  'zh_CN',
  'zh_TW',
  'app',
  'h5',
  'web',
  'hc',
  'index.html',
  'index.htm',
  'home',
  'index',
  'benefit-center',
  'preipo',
  'activity',
  'coupon',
  'futures',
  'hash-rate',
  'rate',
  'deposit-guide',
  'about',
  'about-us',
  'dsAuth',
  'jupay-bindcard',
  'jupay-order',
  'help-center',
  'help_center',
  'agent-h5',
  'game',
  'games',
  'open-api',
  'agreements',
  'rwa-futures-service',
  'futures-service',
  'en.html',
  'zh.html',
  'privacy-protection',
  'privacy',
  'term-service',
  'terms',
  'agreement',
  'contact-us',
  'notification',
  'research',
  'market',
  'trade',
  'rwa',
  'spot',
  'detail',
  'details',
  'list',
  'overview',
  'account',
  'accounts',
  'user',
  'users',
  'profile',
  'wallet',
  'order',
  'orders',
  'openorder',
  'history',
  'transaction',
  'transactions',
  'deposit',
  'withdraw',
  'withdrawal',
  'transfer',
  'xcard',
  'card',
  'cards',
  'bind',
  'bindcard',
  'payment',
  'pay',
  'auth',
  'callback',
  'login',
  'register',
  'security-center',
  'setting',
  'verification',
  'referral',
  'invite',
  'invitation',
  'articles',
  'sections',
  'categories',
  'search',
  'faq',
  'token',
  'session',
  'signature',
  'email',
  'phone',
  'address',
  'uid',
};

// 这些段之后的值即便碰巧与静态词相同，也按身份/凭证处理。
const _valueParents = {
  'user',
  'users',
  'profile',
  'token',
  'session',
  'signature',
  'email',
  'phone',
  'address',
  'uid',
  'invite',
  'invitation',
  'referral',
};

/// 仅输出 HTTP(S) 的脱敏路径；移除主机、userinfo、query、普通 fragment。
/// hash 路由用 /_hash/ 与主路径分隔，避免 /a/b 与 /a#/b 合并。
/// 不对未知原文做 hash；最多八段、100 字符，超出部分用固定 /_more 归并。
String msxSanitizedWebPerformancePath(String? url) {
  try {
    final uri = Uri.tryParse(url ?? '');
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        !uri.hasAuthority ||
        uri.host.isEmpty) {
      return '/_invalid';
    }
    final result = <String>[];
    var redactNext = false;
    void append(Iterable<String> segments) {
      for (final decoded in segments) {
        // pathSegments 已解码一次；矩阵参数不属于页面结构，绝不上传。
        final segment = decoded.split(';').first;
        if (segment.isEmpty) continue;
        final safe =
            !redactNext && _staticSegments.contains(segment) ? segment : ':id';
        result.add(safe);
        redactNext = _valueParents.contains(safe);
      }
    }

    append(uri.pathSegments);
    final fragment = uri.fragment;
    if (fragment.startsWith('/') || fragment.startsWith('!/')) {
      final route = Uri.tryParse(
          fragment.startsWith('!') ? fragment.substring(1) : fragment);
      if (route != null && !route.hasAuthority && !route.hasScheme) {
        result.add('_hash');
        redactNext = false;
        append(route.pathSegments);
      }
    }
    final bounded = <String>[];
    var length = 0;
    for (final segment in result) {
      if (bounded.length >= 8 || length + segment.length + 1 > 90) {
        bounded.add('_more');
        break;
      }
      bounded.add(segment);
      length += segment.length + 1;
    }
    return '/${bounded.join('/')}';
  } on FormatException {
    // 畸形 URI/百分号编码只产生固定标识，不记录含原始 URL 的异常内容。
    return '/_invalid';
  }
}
