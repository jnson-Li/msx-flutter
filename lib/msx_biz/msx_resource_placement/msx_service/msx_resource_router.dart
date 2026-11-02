import 'package:msx/main.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';

/// 内部路由、WebView 与登录页跳转执行器签名（支持测试替换验证跳转目标）
typedef MSXResourceInternalRouteHandler = Future<bool> Function(String uri);
typedef MSXResourceWebViewHandler = Future<bool> Function(String url);
typedef MSXResourceLoginHandler = Future<bool> Function();

/// 资源位点击跳转路由器：
/// 统一校验并归一化新平台后台配置的 `msxpro://` 原生深链与 `http(s)://` 活动链接，
/// 支持未登录点击需要登录资源位时引导至登录页并在登录完成后继续跳转目标页。
class MSXResourceRouter {
  static final MSXResourceRouter instance = MSXResourceRouter();

  final MSXResourceInternalRouteHandler _internalHandler;
  final MSXResourceWebViewHandler _webViewHandler;
  final MSXResourceLoginHandler _loginHandler;
  String? _pendingPostLoginUrl;

  MSXResourceRouter({
    MSXResourceInternalRouteHandler? internalHandler,
    MSXResourceWebViewHandler? webViewHandler,
    MSXResourceLoginHandler? loginHandler,
  })  : _internalHandler = internalHandler ??
            ((String uri) => MSXUriRouterBridge.handleInternalUri(uri, false)),
        _webViewHandler = webViewHandler ?? _defaultOpenWebView,
        _loginHandler = loginHandler ?? _defaultOpenLogin;

  /// 校验并归一化后台配置的跳转链接：
  /// 1. `msxpro://app.com/path?query` 原样保留；
  /// 2. `msxpro:///path` 或运营漏填 `app.com` 写成 `msxpro://spot/trade` 自动补齐为 `msxpro://app.com/...`；
  /// 3. `https://` 与 `http://` 要求合法非空域名；
  /// 4. 空链接、`javascript:`、`file:` 等非法协议一律返回 null 静默拦截。
  static String? normalizeTargetUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.isEmpty) return null;

    final scheme = uri.scheme.toLowerCase();
    if (scheme == MSXRouteScheme.scheme) {
      final host = uri.host.trim();
      String normalizedPath;
      if (host.toLowerCase() == MSXRouteScheme.authority) {
        normalizedPath = uri.path.isEmpty ? '/' : uri.path;
      } else if (host.isEmpty) {
        if (uri.path.isEmpty || uri.path == '/') return null;
        normalizedPath = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
      } else {
        // 兼容后台误填为 msxpro://spot/trade（将首段路径放在了 host 位置）
        final suffix = uri.path.isEmpty
            ? ''
            : (uri.path.startsWith('/') ? uri.path : '/${uri.path}');
        normalizedPath = '/$host$suffix';
      }

      final rebuilt = Uri(
        scheme: MSXRouteScheme.scheme,
        host: MSXRouteScheme.authority,
        path: normalizedPath,
        query: uri.hasQuery ? uri.query : null,
        fragment: uri.hasFragment ? uri.fragment : null,
      );
      return rebuilt.toString();
    }

    if (scheme == 'https' || scheme == 'http') {
      if (uri.host.trim().isEmpty) return null;
      return trimmed;
    }

    return null;
  }

  /// 执行资源位点击跳转：
  /// 1. 若资源勾选了需要登录（requiresLogin=true）且当前未登录（isLoggedIn=false），暂存目标地址并引导至登录页；
  /// 2. 已登录或无需登录时直接跳转目标页，空链接或非法链接安全返回 false。
  Future<bool> openUrl(
    String? rawUrl, {
    bool requiresLogin = false,
    bool isLoggedIn = true,
  }) async {
    final normalized = normalizeTargetUrl(rawUrl);
    if (normalized == null) {
      if (requiresLogin && !isLoggedIn) {
        _pendingPostLoginUrl = null;
        return await _loginHandler();
      }
      return false;
    }

    if (requiresLogin && !isLoggedIn) {
      _pendingPostLoginUrl = normalized;
      return await _loginHandler();
    }

    _pendingPostLoginUrl = null;
    try {
      final parsed = Uri.parse(normalized);
      if (MSXRouteScheme.isInternalUri(parsed)) {
        return await _internalHandler(normalized);
      }
      return await _webViewHandler(normalized);
    } catch (error) {
      logger.w(
        '[MSXResourceRouter] openUrl failed: type=${error.runtimeType}',
      );
      return false;
    }
  }

  /// 在用户完成登录后消费并跳转登录前点击的受保护资源位目标链接
  Future<bool> consumePendingPostLoginUrl() async {
    final pending = _pendingPostLoginUrl;
    _pendingPostLoginUrl = null;
    if (pending == null || pending.isEmpty) {
      return false;
    }
    return await openUrl(
      pending,
      requiresLogin: false,
      isLoggedIn: true,
    );
  }

  /// 清理未消费的登录后待跳转链接（例如退出登录时）
  void clearPendingPostLoginUrl() {
    _pendingPostLoginUrl = null;
  }

  static Future<bool> _defaultOpenWebView(String url) async {
    if (Global.navigatorKey.currentState == null) {
      return false;
    }
    pushToWebView(url: url);
    return true;
  }

  static Future<bool> _defaultOpenLogin() async {
    if (Global.navigatorKey.currentState == null) {
      return false;
    }
    pushToLogin();
    return true;
  }
}
