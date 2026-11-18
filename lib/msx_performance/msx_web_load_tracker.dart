import 'msx_page_performance.dart';
import 'msx_web_performance_path.dart';

/// 通用 WebView 与 WebGame 统一按脱敏路径分组；保留 webGame 参数兼容调用方。
String msxWebPerformancePage(String? url, {bool webGame = false}) =>
    msxSanitizedWebPerformancePath(url);

/// 两种 WebView 共用的主文档计时。重定向保持同一次计时，晚到的旧 URL 回调丢弃。
/// 不把 document finished 等同于 SPA 核心数据就绪；SPA 内部切页不伪造加载数据。
class MSXWebLoadTracker {
  MSXWebLoadTracker({MSXPagePerformance? performance, this.webGame = false})
      : performance = performance ?? MSXPagePerformance.instance;
  final MSXPagePerformance performance;
  final bool webGame;
  MSXPageLoad? _load;
  String? _currentUrl;
  bool _closed = false;

  void started(String? url) {
    final uri = Uri.tryParse(url ?? '');
    if (_closed || uri == null || !['http', 'https'].contains(uri.scheme) ||
        !uri.hasAuthority || uri.host.isEmpty) {
      return;
    }
    _currentUrl = url;
    if (_load == null || _load!.isFinished) {
      _load = performance.begin(msxWebPerformancePage(url, webGame: webGame),
          kind: 'web');
    }
  }

  void finished(String? url) {
    if (!_closed && url == _currentUrl) _load?.finish(MSXLoadOutcome.success);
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
  }

  void dispose() {
    _closed = true;
    restart();
  }
}
