import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_env_config.dart';

import 'msx_page_performance.dart';
import 'msx_web_load_history.dart';
import 'msx_web_performance_path.dart';

/// 通用 WebView 与 WebGame 统一按脱敏路径分组；保留 webGame 参数兼容调用方。
String msxWebPerformancePage(String? url, {bool webGame = false}) =>
    msxSanitizedWebPerformancePath(url);

/// 两种 WebView 共用的主文档计时。重定向保持同一次计时，晚到的旧 URL 回调丢弃。
/// 不把 document finished 等同于 SPA 核心数据就绪；SPA 内部切页不伪造加载数据。
class MSXWebLoadTracker {
  MSXWebLoadTracker({
    MSXPagePerformance? performance,
    this.webGame = false,
    String? entryUrl,
    Iterable<String> Function()? trustedOrigins,
  })  : performance = performance ?? MSXPagePerformance.instance,
        _trustedOrigins = trustedOrigins ?? (() => const <String>[]) {
    setEntryUrl(entryUrl);
  }
  final MSXPagePerformance performance;
  final bool webGame;
  final Iterable<String> Function() _trustedOrigins;
  MSXPageLoad? _load;
  String? _currentUrl;
  MapEntry<String, int>? _domReady;
  MSXWebLoadSample? _historySample;
  bool _closed = false;
  Uri? _entry;
  String? _entryPage;

  /// 容器传入原始入口；仅从路由模板取得业务名，不采信标题或任意字符串。
  /// 入口只在内存中用于同源判断，绝不作为属性上报。重试不丢失该上下文。
  void setEntryUrl(String? url) {
    if (_closed) return;
    final page = msxSanitizedWebPerformancePath(url);
    _entry = page == '/_invalid' ? null : Uri.tryParse(url ?? '');
    _entryPage =
        page == '/unknown' || page == '/_invalid' || page == '/' ? null : page;
  }

  String _pageFor(String url, Uri uri) {
    final entry = _entry;
    if (entry != null && uri.origin != entry.origin) return '/external';
    final page = msxWebPerformancePage(url, webGame: webGame);
    if (page != '/unknown') return page;
    // 入口相同不等于受信任。只读取 App 自有站点配置，第三方 URL 不自行授信。
    var trusted = false;
    try {
      trusted = uri.scheme == 'https' &&
          _trustedOrigins().any((value) {
            final configured = Uri.tryParse(value);
            return configured != null &&
                configured.scheme == 'https' &&
                configured.hasAuthority &&
                configured.userInfo.isEmpty &&
                configured.host.isNotEmpty &&
                configured.origin == uri.origin;
          });
    } catch (error) {
      // 统计配置不可用时降级，不让监控阻断主文档回调或输出配置中的 URL。
      MSXPagePerformance.reportFailure(error);
    }
    if (trusted) {
      final fallback =
          msxSanitizedWebPerformancePath(url, allowUrlFallback: true);
      if (fallback != '/unknown' && fallback != '/_invalid') return fallback;
    }
    return _entryPage ?? (webGame ? '/web-game' : '/unknown');
  }

  void started(String? url) {
    final uri = Uri.tryParse(url ?? '');
    if (_closed ||
        uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        !uri.hasAuthority ||
        uri.host.isEmpty) {
      return;
    }
    if (_currentUrl != url) _domReady = null;
    _currentUrl = url;
    if (_load == null || _load!.isFinished) {
      _domReady = null;
      _historySample = null;
      final page = _pageFor(url!, uri);
      final environment = jcEnv;
      _load = performance.begin(
        page,
        kind: 'web',
        onFinished: MSXDevToolConfig.isEnabled
            ? (elapsedMs, outcome) {
                if (!MSXDevToolConfig.isEnabled) return;
                _historySample = MSXWebLoadHistory.instance.record(
                  page: page,
                  webGame: webGame,
                  environment: environment,
                  elapsedMs: elapsedMs,
                  outcome: outcome,
                  domReadyMs: _domReady?.value,
                );
              }
            : null,
      );
    }
  }

  int? get elapsedMilliseconds {
    final load = _load;
    return load == null || load.isFinished ? null : load.elapsedMilliseconds;
  }

  void domReady(String url, int elapsedMs) {
    if (!webGame && MSXDevToolConfig.isEnabled && elapsedMilliseconds != null) {
      if (_domReady?.key != url) _domReady = MapEntry(url, elapsedMs);
    }
  }

  MSXWebLoadSample? finished(
    String? url, {
    bool confirmedRedirect = false,
    int? elapsedMs,
  }) {
    final load = _load;
    if (_closed ||
        load == null ||
        load.isFinished ||
        (url != _currentUrl && !confirmedRedirect)) {
      return null;
    }
    if (confirmedRedirect && _domReady?.key != url) _domReady = null;
    load.finish(MSXLoadOutcome.success, elapsedMs: elapsedMs);
    return _historySample;
  }

  /// webview_flutter 的 HTTP 错误没有 main-frame 标记，只接受当前主文档 URL。
  void httpFailed(String? url) {
    if (url != null && url == _currentUrl) {
      failed(url: url, mainFrame: true);
    }
  }

  void failed({String? url, required bool mainFrame, bool cancelled = false}) {
    if (_closed || !mainFrame || (url != null && url != _currentUrl)) return;
    // iOS -999 是导航取消，不能把它当成目标页面加载失败。
    if (cancelled) return;
    _load?.finish(MSXLoadOutcome.error);
  }

  void restart() {
    _load?.finish(MSXLoadOutcome.cancelled);
    _load = null;
    _currentUrl = null;
    _domReady = null;
    _historySample = null;
  }

  void dispose() {
    _closed = true;
    restart();
  }
}
