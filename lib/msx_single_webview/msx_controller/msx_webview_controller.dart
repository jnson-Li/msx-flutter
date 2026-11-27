import 'package:msx/msx_performance/msx_web_load_history.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_web_performance_origins.dart';
import 'dart:async';
import 'dart:io';

import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_untils/msx_image_picker_util.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_dev_tool/msx_business_web_host.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:msx/msx_untils/msx_help_center.dart';
import 'package:msx/msx_common/msx_base/msx_base_controller.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'package:msx/msx_single_webview/msx_common/msx_Constants.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_dom_timing.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_itrace.dart';

/// 解析 WebView 页导航栏标题。
///
/// 业务规则：入口配置了标题且当前页面 host 与入口 host 一致时，优先展示配置标题；
/// 否则回退为 H5 的 document.title。host 校验是为了防止 H5 跳转到第三方站点后
/// 仍展示入口标题造成误导。
String resolveWebViewTitle({
  String? configuredTitle,
  String? initUrl,
  String? currentUrl,
  String? documentTitle,
}) {
  if (configuredTitle != null && configuredTitle.isNotEmpty) {
    final initHost = Uri.tryParse(initUrl ?? '')?.host;
    final currentHost = Uri.tryParse(currentUrl ?? '')?.host;
    if (initHost != null && initHost.isNotEmpty && initHost == currentHost) {
      return configuredTitle;
    }
  }
  return documentTitle ?? '';
}

/// 从 URL 中解析 H5 对导航栏显隐的 hidNav 声明。
///
/// 返回 true/false 表示 H5 显式声明（显隐导航栏）；返回 null 表示未声明，
/// 调用方应保持导航栏当前状态（sticky），避免重定向丢失参数导致原生栏闪现。
///
/// 兼容两类 SPA URL 形态：
/// - 常规 query：`https://h5.x.com/preipo/detail?hidNav=true`
/// - hash 路由：`https://h5.x.com/preipo#/detail?hidNav=true`（参数位于 fragment 内，
///   Uri.queryParameters 解析不到，需单独处理）
bool? parseHidNavFromUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  if (uri.queryParameters.containsKey('hidNav')) {
    return uri.queryParameters['hidNav']!.toBool();
  }
  // hash 路由：query 位于 fragment 内，如 /detail?hidNav=true
  final fragment = uri.fragment;
  final queryIndex = fragment.indexOf('?');
  if (queryIndex >= 0 && queryIndex + 1 < fragment.length) {
    final fragmentParams =
        Uri.splitQueryString(fragment.substring(queryIndex + 1));
    if (fragmentParams.containsKey('hidNav')) {
      return fragmentParams['hidNav']!.toBool();
    }
  }
  return null;
}

/// hidNav 三态决策：H5 显式声明（declared 非 null）时生效；
/// 未声明时继承当前状态（sticky），保证入口页与自绘头部子页之间的平稳过渡。
bool resolveHidNavDecision({required bool? declared, required bool current}) {
  return declared ?? current;
}

/// 只提供暗黑主题、未适配日间模式的 H5 页面路径段。
const Set<String> _darkOnlyWebViewPathSegments = {'benefit-center'};

/// 入口 URL 是否为仅暗黑主题的 H5 页面（如福利中心）。
///
/// 这类页面在日间模式下仍按暗黑主题绘制，原生容器的背景和状态栏需要跟随暗黑主题，
/// 否则隐藏原生导航栏后，状态栏区域会露出日间背景色。
bool isDarkOnlyWebViewUrl(String? url) {
  if (url == null || url.isEmpty) return false;
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return uri.pathSegments.any(
    (segment) => _darkOnlyWebViewPathSegments.contains(segment.toLowerCase()),
  );
}

/// 是否需要临时把状态栏内容强制为浅色（白字）。
///
/// 只在日间模式下、仅暗黑主题 H5 隐藏原生导航栏时生效：此时状态栏区域由页面深色背景填充。
/// 原生导航栏显示时由 AppBar 按 App 主题绘制状态栏；暗黑模式本身就是浅色内容，无需覆盖。
bool shouldForceLightStatusBar({
  required bool darkOnlyPage,
  required bool hideNav,
  required bool appDarkMode,
}) {
  return darkOnlyPage && hideNav && !appDarkMode;
}

/// 仅将目标应用支持的内部 URI 交给 Flutter 路由，不把它加载进 WebView。
bool isSupportedInternalWebViewUri(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && MSXRouteScheme.isInternalUri(uri);
}

/// 登录事件到达时 WebView 需要重新加载的地址。
///
/// 仅“登录成功”需要刷新：H5 的 token 只在 loadUrl 时写入 Cookie，
/// 未登录进入 H5 后再去 App 登录页登录，H5 不重载就一直是未登录态。
/// 优先重载当前页面（保留用户所在位置），没有当前地址时回退到入口地址；
/// 退出登录或无可用地址返回 null，不触发重载。
String? resolveWebViewReloadUrlOnLogin({
  required bool isLogin,
  String? currentUrl,
  String? sourceUrl,
}) {
  if (!isLogin) return null;
  if (currentUrl != null && currentUrl.isNotEmpty) return currentUrl;
  if (sourceUrl != null && sourceUrl.isNotEmpty) return sourceUrl;
  return null;
}

/// 登录事件到达时的重载计划。
class MSXWebViewLoginReloadPlan {
  const MSXWebViewLoginReloadPlan({required this.url, required this.immediate});

  /// 需要重载的地址。
  final String url;

  /// true 表示页面已可见，立即重载；false 表示等页面重新可见后再重载。
  final bool immediate;
}

/// 决定登录事件到达时 WebView 何时重载。
///
/// 事件总线异步派发，而登录收尾（loginPop）在 fire 之后同步退栈：Android 上登录页
/// 退栈、WebView 收到 visible 可能先于登录事件到达控制器，此时再等 visible 会一直
/// 等不到，H5 保持未登录。因此页面已可见时立即重载；仍被登录页覆盖时才等待 visible，
/// 避免与退栈抢占导航。退出登录或无可用地址返回 null。
MSXWebViewLoginReloadPlan? resolveWebViewLoginReload({
  required bool isLogin,
  required bool pageVisible,
  String? currentUrl,
  String? sourceUrl,
}) {
  final url = resolveWebViewReloadUrlOnLogin(
    isLogin: isLogin,
    currentUrl: currentUrl,
    sourceUrl: sourceUrl,
  );
  if (url == null) return null;
  return MSXWebViewLoginReloadPlan(url: url, immediate: pageVisible);
}

/// 计算加载 WebView 前需要写入的 Cookie（name → value）。
///
/// 业务规则：语言、主题始终写入；平台 token 仅在允许注入平台凭据时写入，
/// 第三方页面（如 XCard 代理商 H5）关闭注入，避免平台 JWT 随 Cookie 发往第三方域名。
/// token、主题为空时不写对应 Cookie，保持原有行为。
Map<String, String> resolveWebViewCookies({
  required bool injectPlatformCredential,
  required String lang,
  String? token,
  String? theme,
}) {
  return {
    if (injectPlatformCredential && token != null) 'token': token,
    if (theme != null) 'theme': theme,
    'lang': lang,
  };
}

/// 判断加载错误是否应显示整页重试界面。
bool shouldShowWebViewErrorPage(
  WebResourceError? error, {
  required bool isIOS,
}) {
  if (error == null ||
      error.isForMainFrame == false ||
      (isIOS && error.errorCode == -999)) {
    return false;
  }
  if (error.isForMainFrame == true) return true;
  // 缺少帧信息时沿用已知导航错误的兜底判断，避免把子资源失败当成整页失败。
  var type = error.errorType;
  var code = error.errorCode;
  if (isIOS) {
    return (code == -1000 ||
        code == -1001 ||
        code == -1002 ||
        code == -1003 ||
        code == -1004 ||
        code == -1005 ||
        code == -1006 ||
        code == -1007 ||
        code == -1008 ||
        code == -1009 ||
        code == -1012 ||
        code == -1200);
  } else {
    return (type == WebResourceErrorType.badUrl ||
        type == WebResourceErrorType.connect ||
        type == WebResourceErrorType.failedSslHandshake ||
        type == WebResourceErrorType.timeout ||
        type == WebResourceErrorType.hostLookup ||
        type == WebResourceErrorType.fileNotFound ||
        type == WebResourceErrorType.unsupportedScheme ||
        type == WebResourceErrorType.io);
  }
}

class MSXWebViewController extends MSXBaseController {
  late DWebViewController webViewController;
  final bool _hasPlatformView;
  Future<void>? _iTraceInstallation;
  Future<void>? _domTimingInstallation;
  final MSXWebLoadTracker pageLoadTracker;
  bool _navigationClosed = false;
  int _navigationVersion = 0;
  final _nativeBackTimeout = Rxn<Timer>();
  int? _nativeBackDocumentVersion;
  String? _nativeBackOrigin;
  String? _lastSpaUrl;
  int _sessionVersion = 0;
  bool _sessionLoggedOut = false;
  Uri? _pendingNavigation;

  /// 登录态订阅：登录成功后把最新 token 写入 Cookie 并重载 H5，onClose 时取消。
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;
  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  Rx<int> loadProgress = 0.obs;
  final _documentFinished = false.obs;
  final _navigationPreparationFailed = false.obs;
  final _documentHttpError = false.obs;
  final _unattributedHttpError = false.obs;
  int _documentVersion = 0;
  int _startedNavigationVersion = 0;
  int? _requestedNavigationStartedAtMs;
  MapEntry<String, int>? _pendingDomReady;

  bool get showLoadingOverlay =>
      needHideNav.value ? !_documentFinished.value : loadProgress.value < 100;

  bool get showNativeClose =>
      needHideNav.value &&
      (!_documentFinished.value || hasPageLoadError || hasUnattributedHttpError);

  bool get hasUnattributedHttpError => _unattributedHttpError.value;

  void _handleHttpError(HttpResponseError error) {
    final statusCode = error.response?.statusCode;
    if (_navigationClosed ||
        _documentVersion == 0 ||
        _startedNavigationVersion != _navigationVersion ||
        _pendingNavigation != null ||
        (statusCode != null && statusCode < 400)) {
      return;
    }

    final errorUri = error.request?.uri ?? error.response?.uri;
    if (errorUri == null) {
      // 当前 WKWebView 插件丢弃帧和 URL 信息。遇到加载中的 HTTP 错误时保留
      // 原生退出入口，避免把可能来自 iframe 的响应当作整页失败。
      if (statusCode != null && !_documentFinished.value) {
        _unattributedHttpError.value = true;
      }
      return;
    }

    final currentUrl = currentProcessUri.value;
    final documentUri = Uri.tryParse(currentUrl ?? '')?.removeFragment();
    if (errorUri.removeFragment() != documentUri) return;
    pageLoadTracker.httpFailed(currentUrl);
    _documentHttpError.value = true;
    _finishNativeBackAfterDocumentChange();
  }

  void _clearHttpErrors() {
    _documentHttpError.value = false;
    _unattributedHttpError.value = false;
  }

  bool get _hasActiveDocument =>
      !_navigationClosed &&
      _documentVersion != 0 &&
      _startedNavigationVersion == _navigationVersion &&
      _pendingNavigation == null &&
      !hasPageLoadError;

  Future<void> _withCurrentDocument(
    String url,
    void Function(bool redirected) onConfirmed,
  ) async {
    if (!_hasActiveDocument) return;
    if (url == currentProcessUri.value) {
      onConfirmed(false);
      return;
    }
    // 部分平台在重定向后只回调最终 URL，核对它是否为 WebView 当前页面。
    final version = _documentVersion;
    final navigation = _navigationVersion;
    final String? visibleUrl;
    try {
      visibleUrl = await webViewController.currentUrl();
    } catch (error) {
      debugPrint('WebView 文档 URL 校验失败: ${error.runtimeType}');
      return;
    }
    if (url == visibleUrl &&
        _hasActiveDocument &&
        version == _documentVersion &&
        navigation == _navigationVersion) {
      onConfirmed(true);
    }
  }

  Future<void> _finishDocument(String url) {
    final elapsedMs = pageLoadTracker.elapsedMilliseconds;
    final finishedAt = DateTime.now().millisecondsSinceEpoch;
    return _withCurrentDocument(url, (redirected) {
      final dom = _pendingDomReady;
      if (dom != null && dom.key == url) {
        pageLoadTracker.domReady(url, dom.value);
      }
      final sample = pageLoadTracker.finished(
        url,
        confirmedRedirect: redirected,
        elapsedMs: elapsedMs,
      );
      _documentFinished.value = true;
      _finishNativeBackAfterDocumentChange();
      if (sample != null &&
          sample.domReadyMs == null &&
          MSXDevToolConfig.isEnabled) {
        unawaited(_backfillDomTiming(url, sample, finishedAt));
      }
    });
  }

  Future<void> _backfillDomTiming(
    String url,
    MSXWebLoadSample sample,
    int finishedAt,
  ) async {
    final document = _documentVersion;
    final navigation = _navigationVersion;
    final requestedAt = _requestedNavigationStartedAtMs;
    try {
      final timing = await MSXWebViewDomTiming.read(webViewController)
          .timeout(const Duration(seconds: 1));
      if (timing == null ||
          (timing.url != url && timing.navigationUrl != url) ||
          !_hasActiveDocument ||
          document != _documentVersion ||
          navigation != _navigationVersion ||
          !MSXDevToolConfig.isEnabled) {
        return;
      }
      final elapsedAtDom = timing.elapsedAtReady(
        elapsedMs: sample.elapsedMs,
        measuredAt: finishedAt,
        requestedAt: requestedAt,
      );
      if (elapsedAtDom != null) {
        MSXWebLoadHistory.instance.backfillDomReady(sample, elapsedAtDom);
      }
    } catch (error) {
      debugPrint('WebView DOM 计时补读失败: ${error.runtimeType}');
    }
  }

  @visibleForTesting
  Future<void> handleDomTiming(JavaScriptMessage message) async {
    if (!MSXDevToolConfig.isEnabled || !_hasActiveDocument) return;
    final timing = MSXWebViewDomTiming.parse(message.message);
    final elapsed = pageLoadTracker.elapsedMilliseconds;
    if (timing == null || elapsed == null) return;
    // 用 DOM 事件发生的时间，避免把消息排队和 URL 校验的耗时算进去。
    final elapsedAtDom = timing.elapsedAtReady(
      elapsedMs: elapsed,
      measuredAt: DateTime.now().millisecondsSinceEpoch,
      requestedAt: _requestedNavigationStartedAtMs,
    );
    if (elapsedAtDom == null) return;
    if (timing.url != currentProcessUri.value) {
      // 完成回调可能跟在 DOM 消息之后到达，先保留候选，由当前文档校验后写入。
      _pendingDomReady = MapEntry(timing.url, elapsedAtDom);
    }
    await _withCurrentDocument(timing.url, (_) {
      pageLoadTracker.domReady(timing.url, elapsedAtDom);
    });
  }

  bool get hasPageLoadError =>
      _navigationPreparationFailed.value ||
      _documentHttpError.value ||
      shouldShowWebViewErrorPage(currentProcessUriRespError.value,
          isIOS: Platform.isIOS);

  /// 导航栏当前展示的标题（配置标题或 H5 document.title），页面加载完成后刷新。
  /// 若调用方传入了 configuredTitle，构造时直接预填，避免加载期间标题空白闪烁；
  /// onPageFinished 后 _refreshTitle() 会做 host 校验并更新为最终值。
  RxString currentTitle = ''.obs;

  /// 即将加载的uri， 也可能不加载(黑名单)
  Rx<String?> preProcessUri = Rx(null);

  /// 当前加载的uri，
  Rx<String?> currentProcessUri = Rx(null);
  Rx<String?> currentVisibleUri = Rx(null);
  Rx<WebResourceError?> currentProcessUriRespError = Rx(null);

  String? title;
  String? sourceUrl; // 源地址

  /// 是否向页面注入平台登录凭据，页面生命周期内固定；false 时不写 token Cookie。
  final bool injectPlatformCredential;
  final bool isDevToolPreview;

  RxBool canBack = true.obs;
  final _checkingWebHistory = false.obs;
  int _webHistoryRequest = 0;

  bool get _shouldCloseOnNativeBack => isBackToFinish.value || showNativeClose;

  bool get canPopAppRoute =>
      _nativeBackTimeout.value == null &&
      (_shouldCloseOnNativeBack ||
          (!_checkingWebHistory.value && canBack.value));

  RxBool isEnableShare = false.obs;
  RxBool needFullScreen = false.obs;
  RxBool needHideNav = false.obs;
  RxBool safeArea = true.obs;
  RxBool isBackToFinish = false.obs;

  /// 入口是否为仅暗黑主题的 H5 页面，页面生命周期内按入口 URL 固定。
  final bool isDarkOnlyPage;

  MSXWebViewController(
      {this.title, this.sourceUrl, this.injectPlatformCredential = true,
      this.isDevToolPreview = false,
      MSXWebLoadTracker? pageLoadTracker,
      PlatformWebViewControllerCreationParams? platformCreationParams})
      : _hasPlatformView = true,
        pageLoadTracker = pageLoadTracker ?? MSXWebLoadTracker(
          entryUrl: sourceUrl, trustedOrigins: msxWebPerformanceTrustedOrigins),
        isDarkOnlyPage = isDarkOnlyWebViewUrl(sourceUrl) {
    // 问题1修复：若调用方已传入标题，提前预填 currentTitle，
    // 消除 onPageFinished 之前导航栏标题空白的闪烁。
    if (title != null && title!.isNotEmpty) {
      currentTitle.value = title!;
    }

    // 入口 URL 若显式声明 hidNav=true（H5 自绘头部），构造时即隐藏导航栏，
    // 避免等到 onPageStarted 才赋值导致首屏导航栏一闪而过。
    if (parseHidNavFromUrl(sourceUrl) == true) {
      needHideNav.value = true;
    }
    // #docregion platform_features
    late final PlatformWebViewControllerCreationParams params;
    if (platformCreationParams != null) {
      // 测试可隔离平台参数构造（Android 参数本身也会调用原生 WebStorage）。
      params = platformCreationParams;
    } else if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
      );
    } else {
      params = AndroidWebViewControllerCreationParams();
    }

    final DWebViewController controller =
        DWebViewController.fromPlatformCreationParams(params);
    unawaited(configureDebugging(controller));
    if (controller.platform is AndroidWebViewController) {
      var androidVC = controller.platform as AndroidWebViewController;
      androidVC.setUseWideViewPort(true);

      // Android文件选择器
      androidVC.setOnShowFileSelector((FileSelectorParams params) async {
        try {
          final File? image = await _imagePickerUtil.getImageFromGallery();

          if (image != null) {
            final File file = File(image.path);
            if (await file.exists()) {
              final String fileUri = Uri.file(image.path).toString();
              return [fileUri];
            } else {}
          }
          return [];
        } catch (e) {
          return [];
        }
      });
    } else if (controller.platform is WebKitWebViewController) {
      var iosVC = controller.platform as WebKitWebViewController;
      iosVC.setAllowsLinkPreview(false);
      iosVC.setAllowsBackForwardNavigationGestures(true);
    }

    var jcUserAgent = MSXAppInfoManager().appInfo?.userAgent;

    controller
      ..setUserAgent(jcUserAgent)
      // 隐藏原生层滚动指示条：Android 为 View 级滚动条、iOS 为 UIScrollView
      // 指示器，均由原生绘制，H5 的 CSS 无法覆盖，需通过平台 API 分别关闭
      // 横、纵向指示条，避免页面滚动时在内容右侧/底部出现灰色滚动条。
      ..setVerticalScrollBarEnabled(false)
      ..setHorizontalScrollBarEnabled(false)
      ..setNavigationDelegate(NavigationDelegate(onProgress: (progress) {
        if (progress == 100) {
          unawaited(refreshWebHistory());
        }
        if (isBadWebUrl()) {
          loadProgress.value = 0;
        } else {
          loadProgress.value = progress;
          if (loadProgress.value < 10) {
            loadProgress.value = 10;
          }
        }
      }, onPageStarted: (url) {
        _documentVersion++;
        _lastSpaUrl = null;
        _startedNavigationVersion = _navigationVersion;
        _pendingDomReady = null;
        _documentFinished.value = false;
        _clearHttpErrors();
        this.pageLoadTracker.started(url);
        currentProcessUri.value = url;
        preProcessUri.value = null;
        currentProcessUriRespError.value = null;
        Uri uri = Uri.parse(url);
        isEnableShare.value = MSXHelpCenter.isHelpCenterPage(uri);
        if (['http', 'https'].contains(uri.scheme)) {
          // hidNav 三态决策：显式声明生效，未声明继承当前态。
          // 作为 onNavigationRequest 之外的安全兜底（两者对同一 URL 决策一致）。
          applyHidNavDecision(url, source: 'onPageStarted');
        }
        loadProgress.value = 10;
      }, onPageFinished: (url) {
        loadProgress.value = 100;
        unawaited(_finishDocument(url));
        unawaited(refreshWebHistory());
        _refreshTitle();
        // 每个 document 加载完成后注入 SPA 路由监听（脚本内已做防重复安装），
        // 使 pushState/hash 路由变化也能驱动导航栏显隐更新。
        // 页面即将销毁或跳转时注入失败属预期场景，静默降级不影响页面加载：
        // 导航栏显隐仍可由 URL 参数与 hidNav 桥调用驱动。
        webViewController.runJavaScript(routeChangeObserverJs).catchError((e) {
          // 忽略注入失败，无需中断页面加载流程
        });
      }, onHttpError: _handleHttpError, onWebResourceError: (error) {
        if (_navigationClosed) return;
        final cancelled = Platform.isIOS && error.errorCode == -999;
        this.pageLoadTracker.failed(
          url: error.url,
          mainFrame: error.isForMainFrame == true,
          cancelled: cancelled,
        );
        if (cancelled) {
          webViewController.scrollTo(0, 1);
          return;
        }
        // 保留当前文档已经确认的错误，子资源或取消回调不能覆盖它。
        if (!shouldShowWebViewErrorPage(error, isIOS: Platform.isIOS)) return;
        currentProcessUriRespError.value = error;
        _finishNativeBackAfterDocumentChange();
        overrideErrorUI();
        loadProgress.value = 0;
      }, onNavigationRequest: (req) async {
        return onRequest(req.url);
      }));
    webViewController = controller;
    needFullScreen.listen((data) {
      if (data) {
        MSXHostAppRepository()
            .hostAppInfoApi
            .setApplicationRotation(true)
            .then((value) => SystemChrome.setPreferredOrientations([
                  Platform.isAndroid
                      ? DeviceOrientation.landscapeLeft
                      : DeviceOrientation.landscapeRight
                ]));
      } else {
        MSXHostAppRepository()
            .hostAppInfoApi
            .setApplicationRotation(false)
            .then((value) => SystemChrome.setPreferredOrientations(
                [DeviceOrientation.portraitUp]));
      }
    });
  }

  @visibleForTesting
  static Future<void> configureDebugging(
    WebViewController controller, {
    bool debugMode = kDebugMode,
  }) async {
    // 两个平台共用构建模式策略，测试可注入非 Debug 模式验证关闭行为。
    // Android 设置作用于进程，iOS 设置作用于实例，均显式传入开关值。
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await AndroidWebViewController.enableDebugging(debugMode);
    } else if (platform is WebKitWebViewController) {
      await platform.setInspectable(debugMode);
    }
  }

  @visibleForTesting
  MSXWebViewController.withoutPlatformView(
      {this.sourceUrl, this.injectPlatformCredential = true,
      this.isDevToolPreview = false,
      MSXWebLoadTracker? pageLoadTracker})
      : _hasPlatformView = false,
        pageLoadTracker = pageLoadTracker ?? MSXWebLoadTracker(entryUrl: sourceUrl),
        isDarkOnlyPage = isDarkOnlyWebViewUrl(sourceUrl);

  @override
  void onInit() {
    super.onInit();
    // H5 点击需要登录的功能时会跳转 App 登录页，登录成功后返回当前 WebView，
    // 这里监听登录事件，刷新 Cookie 中的 token 并重载，使 H5 进入已登录态。
    // 页面仍被登录页覆盖时只记录“待重载”，等重新可见后再执行（见 reloadIfLoginPending）；
    // 页面已可见（登录页已先退栈）则立即重载，见 resolveWebViewLoginReload。
    _loginSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin) {
        _sessionVersion++;
        _sessionLoggedOut = true;
        _pendingLoginReload = false;
        final target = _pendingNavigation ??
            Uri.tryParse(currentProcessUri.value ?? '');
        if (target != null && _usesBusinessSession(target)) {
          loadUrl(target.toString());
        }
        return;
      }
      _sessionLoggedOut = false;
      _sessionVersion++;
      final plan = resolveWebViewLoginReload(
        isLogin: event.isLogin,
        pageVisible: isPageVisible,
        currentUrl: _pendingNavigation?.toString() ?? currentProcessUri.value,
        sourceUrl: sourceUrl,
      );
      if (plan == null) return;
      if (plan.immediate) {
        _pendingLoginReload = false;
        loadUrl(plan.url);
      } else {
        _pendingLoginReload = true;
      }
    });
  }

  @protected
  Future<void> waitForWebViewSessionCleanup() =>
      MSXUserInfoManager.webViewSessionCleanup;

  /// 页面当前是否对用户可见，由页面的生命周期事件同步。
  bool isPageVisible = false;

  /// 登录期间 WebView 被登录页覆盖，登录成功后等页面重新可见再重载。
  bool _pendingLoginReload = false;

  /// 页面重新可见时调用：若期间发生过登录，则刷新 Cookie 中的 token 并重载。
  void reloadIfLoginPending() {
    if (!_pendingLoginReload) return;
    _pendingLoginReload = false;
    final url = resolveWebViewReloadUrlOnLogin(
      isLogin: true,
      currentUrl: preProcessUri.value ?? currentProcessUri.value,
      sourceUrl: sourceUrl,
    );
    if (url != null) {
      loadUrl(url);
    }
  }

  final Set<VoidCallback> _webShareHostCloseListeners = {};

  void addWebShareHostCloseListener(VoidCallback listener) =>
      _webShareHostCloseListeners.add(listener);

  void removeWebShareHostCloseListener(VoidCallback listener) =>
      _webShareHostCloseListeners.remove(listener);

  void _closeWebShareHost() {
    for (final listener in _webShareHostCloseListeners.toList()) {
      listener();
    }
    _webShareHostCloseListeners.clear();
  }

  @override
  void onClose() {
    pageLoadTracker.dispose();
    _navigationClosed = true;
    _releaseNativeBack();
    _closeWebShareHost();
    _pendingLoginReload = false;
    _loginSubscription?.cancel();
    _loginSubscription = null;
    super.onClose();
  }

  bool _isShowingLaunchDialog = false;

  Future<void> handleNativeBack({
    required bool fromSystem,
    required bool Function() isCurrent,
    required VoidCallback close,
  }) async {
    if (!_hasPlatformView ||
        _navigationClosed ||
        _nativeBackTimeout.value != null ||
        !isCurrent()) {
      return;
    }
    // 跨过平台 goBack 返回的时刻，等目标网页完成导航才恢复按钮。
    // 部分平台或相同 URL 的历史记录可能没有可识别回调，超时后允许重试。
    final timeout = Timer(const Duration(seconds: 3), _releaseNativeBack);
    _nativeBackTimeout.value = timeout;
    var waitingForNavigation = false;
    try {
      if (_shouldCloseOnNativeBack) {
        close();
        return;
      }
      final canGoBack = fromSystem
          ? await refreshWebHistory()
          : await webViewController.canGoBack();
      if (!identical(_nativeBackTimeout.value, timeout) ||
          !isCurrent() ||
          canGoBack == null) {
        return;
      }
      if (_shouldCloseOnNativeBack || !canGoBack) {
        close();
        return;
      }
      _nativeBackDocumentVersion = _documentVersion;
      _nativeBackOrigin = _lastSpaUrl ?? currentProcessUri.value;
      final back = webViewController.goBack();
      needFullScreen.value = false;
      resetHidNavOnGoBack();
      safeArea.value = !fromSystem;
      await back;
      waitingForNavigation = true;
    } catch (error) {
      if (!_navigationClosed) {
        debugPrint('WebView 原生返回失败: ${error.runtimeType}');
      }
    } finally {
      if (!waitingForNavigation && identical(_nativeBackTimeout.value, timeout)) {
        _releaseNativeBack();
      }
    }
  }

  void _releaseNativeBack() {
    _nativeBackTimeout.value?.cancel();
    _nativeBackTimeout.value = null;
    _nativeBackDocumentVersion = null;
    _nativeBackOrigin = null;
  }

  void _finishNativeBackAfterDocumentChange() {
    final originVersion = _nativeBackDocumentVersion;
    if (originVersion != null && _documentVersion > originVersion) {
      _releaseNativeBack();
    }
  }

  void reportSpaRoute(String url) {
    if (_navigationClosed) return;
    _lastSpaUrl = url;
    applyHidNavDecision(url, source: 'dsbridge');
    if (_nativeBackDocumentVersion == _documentVersion &&
        _nativeBackOrigin != url) {
      _releaseNativeBack();
    }
    unawaited(refreshWebHistory());
  }

  /// 查询期间暂缓退出 App 路由，避免用切页前的历史状态处理系统返回。
  Future<bool?> refreshWebHistory() async {
    if (!_hasPlatformView || _navigationClosed) return null;
    final request = ++_webHistoryRequest;
    _checkingWebHistory.value = true;
    try {
      final hasHistory = await webViewController.canGoBack();
      if (_navigationClosed || request != _webHistoryRequest) return null;
      canBack.value = !hasHistory;
      return hasHistory;
    } catch (error) {
      if (!_navigationClosed && request == _webHistoryRequest) {
        // 历史未知时，下一次系统返回重新查询，避免按旧状态关闭网页。
        canBack.value = false;
        debugPrint('WebView 查询返回历史失败: ${error.runtimeType}');
      }
      return null;
    } finally {
      if (!_navigationClosed && request == _webHistoryRequest) {
        _checkingWebHistory.value = false;
      }
    }
  }

  NavigationDecision onRequest(String url) {
    Uri uri = Uri.parse(url);
    unawaited(refreshWebHistory());
    if (isSupportedInternalWebViewUri(url)) {
      unawaited(MSXUriRouterBridge.handleInternalUri(url, false));
      return NavigationDecision.prevent;
    }
    // 25年9月，增加'about'判断
    // 场景：网页内部可能多次调用该方法，当 url=about:blank时，会多次走到else逻辑，多次打开跳转外部应用弹窗
    if (['http', 'https', 'about'].contains(uri.scheme)) {
      var params = uri.queryParameters;
      var externalBrowser = params["externalBrowser"] ?? "false";
      if (externalBrowser.toBool()) {
        goExternalBrowser(url, url, force: true);
        return NavigationDecision.prevent;
      }
      var shouldFullScreen = params["shouldFullScreen"] ?? "false";
      // hidNav 三态决策：显式声明生效，未声明继承当前态（sticky），
      // 避免重定向/回调丢失 hidNav 参数导致原生导航栏闪现、与 H5 自绘头部形成双头部。
      applyHidNavDecision(url, source: 'onRequest');
      needFullScreen.value = shouldFullScreen.toBool();
      safeArea.value = !(shouldFullScreen.toBool());
      return NavigationDecision.navigate;
    } else {
      // 防止重复弹窗
      if (_isShowingLaunchDialog) {
        return NavigationDecision.prevent;
      }
      goExternalBrowser(url, sourceUrl!);
      return NavigationDecision.prevent;
    }
  }

  /// 跳转站外
  void goExternalBrowser(String url, String externalUrl, {bool force = false}) {
    Uri uri = Uri.parse(url);
    canLaunchUrl(uri).then((can) {
      if (force) {
        externalBrowserDialog(can, uri, externalUrl);
        return;
      }
      if (!can && !_canlaunchWithSupportedScheme(url)) {
        /// 不在支持的 scheme 列表，不做任何处理。例如： bank:// 等
        return;
      }
      externalBrowserDialog(can, uri, externalUrl);
    });
  }

  void externalBrowserDialog(bool can, Uri uri, String externalUrl) {
    BuildContext? context = Global.navigatorKey.currentState?.context;
    context?.let((self) {
      if (_isShowingLaunchDialog) return;

      _isShowingLaunchDialog = true;
      showCustomBottomSheet(
        context,
        title: context.l10n().webview_launch_url_title,
        isShowCancel: true,
        isShowConfirm: true,
        onConfirm: () {
          try {
            if (can) {
              launchUrl(uri);
            } else {
              /// 降级处理，打开原来链接
              launchUrl(Uri.parse(externalUrl),
                  mode: LaunchMode.externalApplication);
            }
          } catch (e) {}
        },
        customWidgets: [],
      ).whenComplete(() {
        _isShowingLaunchDialog = false;
      });
    });
  }

  Future<String?> getCurrentUrl() async {
    return webViewController.currentUrl();
  }

  Future<String?> getCurrentTitle() async {
    var curUrl = await webViewController.currentUrl();
    var docTitle = await webViewController.getTitle();
    // 标题解析规则抽到纯函数 resolveWebViewTitle，便于单测覆盖；
    // 入口 URL 必须用构造时的 sourceUrl：preProcessUri 在 onPageStarted 会被置 null，
    // onPageFinished 时拿它做 host 校验会恒失败，导致配置 title 永远不生效
    return resolveWebViewTitle(
      configuredTitle: title,
      initUrl: sourceUrl,
      currentUrl: curUrl,
      documentTitle: docTitle,
    );
  }

  /// 页面加载完成后刷新导航栏标题，驱动 AppBar 的 Obx 更新
  void _refreshTitle() {
    getCurrentTitle().then((value) {
      // 页面可能已销毁，避免异步返回后继续写已释放的状态
      if (isClosed) return;
      currentTitle.value = value ?? '';
    });
  }

  /// WebView 内部 goBack() 时，将 hidNav 状态重置回入口 URL 的声明值。
  ///
  /// 设计原则：
  /// - 导航栏显隐统一由 URL 的 hidNav 参数三态决策（见 applyHidNavDecision）；
  /// - goBack() 在部分平台不一定触发 onNavigationRequest/onPageStarted，
  ///   因此显式按入口 URL（sourceUrl）的 hidNav 声明重置，作为兜底校正。
  ///
  /// 场景举例：
  /// - 入口未声明 hidNav → 内部跳转到 hidNav=true 子页 → goBack：
  ///   按入口声明（null → false）重置，导航栏正确恢复。
  /// - 入口 hidNav=true（H5 全自绘）→ 内部多页跳转 → goBack：
  ///   按入口声明（true）重置，导航栏正确保持隐藏。
  void resetHidNavOnGoBack() {
    if (isClosed) return;
    needHideNav.value = parseHidNavFromUrl(sourceUrl) ?? false;
  }

  /// 按 hidNav 三态语义更新导航栏显隐：URL 显式声明 true/false 时生效，
  /// 未声明时保持当前状态（sticky）。
  ///
  /// 适用三类来源：
  /// - 完整页面导航（onNavigationRequest / onPageStarted）；
  /// - SPA 路由变化上报（pushState/replaceState/hashchange，经 jc_h5 通道）；
  /// - goBack 后的重置（resetHidNavOnGoBack）。
  void applyHidNavDecision(String? url, {String source = 'navigation'}) {
    // 页面可能已销毁，避免异步上报继续写已释放的状态
    if (isClosed) return;
    final declared = parseHidNavFromUrl(url);
    final next =
        resolveHidNavDecision(declared: declared, current: needHideNav.value);
    needHideNav.value = next;
  }

  /// SPA 路由变化监听脚本：包装 history.pushState/replaceState，
  /// 并监听 hashchange/popstate。同文档路由变化不会触发原生导航回调，
  /// 由 JS 通过已有的 jc_h5 通道上报当前 URL，原生再按 hidNav 参数
  /// 更新导航栏显隐和系统返回使用的网页历史状态。
  String get routeChangeObserverJs => """
(function() {
  if (window.__msxRouteObserverInstalled) { return; }
  window.__msxRouteObserverInstalled = true;
  function reportRoute() {
    var url = window.location.href;
    try {
      // dsbridge 原始协议：prompt 第一参为 _dsbridge=方法名，第二参为参数 JSON，
      // 由原生 setOnJavaScriptTextInputDialog 拦截分发到 MSXWebViewBridge.refreshNavState，
      // 不依赖 H5 引入 dsbridge SDK，也不依赖 jc_h5 JavaScriptChannel
      prompt('_dsbridge=refreshNavState', JSON.stringify({'data': url}));
    } catch (e) {}
    try {
      // 旧版 jc_h5 通道兜底，与 dsbridge 通道双保险（决策幂等，重复上报无副作用）
      window.jc_h5.postMessage(JSON.stringify({
        'type': 'refreshNavState',
        'url': url
      }));
    } catch (e) {}
  }
  function wrap(nativeFn) {
    return function() {
      var result = nativeFn.apply(this, arguments);
      reportRoute();
      return result;
    };
  }
  history.pushState = wrap(history.pushState);
  history.replaceState = wrap(history.replaceState);
  window.addEventListener('hashchange', reportRoute);
  window.addEventListener('popstate', reportRoute);
  // 安装完成立即上报一次当前 URL：既覆盖"SPA 启动时提前改写路由"的场景，
  // 也用于在原生日志中确认监听脚本与 jc_h5 通道是否正常工作
  reportRoute();
})();
""";

  bool isBadWebUrl() {
    final error = currentProcessUriRespError.value;
    if (Platform.isIOS && error?.errorCode == -999) {
      webViewController.scrollTo(0, 1);
    }
    return hasPageLoadError;
  }

  void loadUrl(String? uri, {bool ignoreBlack = false}) async {
    if (_navigationClosed || uri == null) return;
    final target = Uri.tryParse(uri);
    if (target == null || !target.hasScheme) return;

    preProcessUri.value = uri;
    if (!_allowWebUri(uri, ignoreBlack: ignoreBlack)) return;

    final version = ++_navigationVersion;
    final session = _sessionVersion;
    final accountSession = MSXUserInfoCase().sessionGeneration;
    final usesBusinessSession = _usesBusinessSession(target);
    final sessionHost = _sessionCookieHost(target);
    final token = sessionHost == null ? null : _sessionToken;
    _pendingNavigation = target;
    _documentFinished.value = false;
    _navigationPreparationFailed.value = false;
    _clearHttpErrors();
    try {
      if (usesBusinessSession) {
        await waitForWebViewSessionCleanup();
        if (_navigationClosed ||
            version != _navigationVersion ||
            session != _sessionVersion ||
            accountSession != MSXUserInfoCase().sessionGeneration) {
          return;
        }
      }
      await initCookie(uri);
      // 非正式包在可信线路首次导航前注册文档启动脚本，失败时继续导航。
      if (MSXWebViewITrace.enabled &&
          _hasPlatformView &&
          !_navigationClosed &&
          version == _navigationVersion) {
        final line = MSXLineSwitchManager();
        final monitor = MSXWebViewITrace([line.h5BaseUrl, line.appBaseUrl]);
        if (monitor.matches(target)) {
          await (_iTraceInstallation ??= _installITrace(monitor, target));
        }
      }
      if (_navigationClosed || version != _navigationVersion) return;
      if (MSXDevToolConfig.isEnabled && _hasPlatformView) {
        await (_domTimingInstallation ??= _installDomTiming());
        if (_navigationClosed || version != _navigationVersion) return;
      }
      if (usesBusinessSession &&
          (session != _sessionVersion ||
              accountSession != MSXUserInfoCase().sessionGeneration)) {
        return;
      }
      if (sessionHost != null &&
          (sessionHost != _sessionCookieHost(target) || token != _sessionToken)) {
        return;
      }
      currentProcessUri.value = uri;
      handlerUrl(target);
      _pendingDomReady = null;
      _requestedNavigationStartedAtMs = DateTime.now().millisecondsSinceEpoch;
      pageLoadTracker.restart();
      pageLoadTracker.started(uri);
      navigateWebView(target);
    } catch (error) {
      if (!_navigationClosed && version == _navigationVersion) {
        _navigationPreparationFailed.value = true;
      }
      debugPrint('WebView 导航准备失败: ${error.runtimeType}');
    } finally {
      if (version == _navigationVersion) _pendingNavigation = null;
    }
  }

  @protected
  void navigateWebView(Uri uri) {
    webViewController.loadRequest(uri);
  }

  Future<void> _installDomTiming() async {
    try {
      await MSXWebViewDomTiming.install(webViewController, handleDomTiming)
          .timeout(const Duration(seconds: 1));
    } catch (error) {
      debugPrint('WebView DOM 计时初始化失败: ${error.runtimeType}');
    }
  }

  Future<void> _installITrace(MSXWebViewITrace monitor, Uri target) async {
    try {
      final platform = webViewController.platform;
      final int identifier;
      if (platform is AndroidWebViewController) {
        identifier = platform.webViewIdentifier;
      } else if (platform is WebKitWebViewController) {
        identifier = platform.webViewIdentifier;
      } else {
        return;
      }
      final installed = await monitor.install(identifier, target)
          .timeout(const Duration(seconds: 1));
      debugPrint('[WebView iTrace] document-start installed=$installed');
    } catch (error) {
      debugPrint('[WebView iTrace] install failed: ${error.runtimeType}');
    }
  }

  void handlerUrl(Uri uri) {
    var params = uri.queryParameters;
    var isBackFinished = params[WEBVIEW_IS_BACK_FINISHED] ?? "false";
    isBackToFinish.value = isBackFinished.toBool();
  }

  /// uri是否允许访问
  bool _allowWebUri(String? uri, {bool ignoreBlack = false}) {
    return true;
  }

  String? getDomain(String? url) {
    String? domainName;
    if (url != null) {
      var uri = Uri.parse(url);
      var hostName = uri.host;
      if (isDevToolWebSessionUri(uri)) return hostName;
      if (hostName.isNotEmpty) {
        var subStrings = hostName.split(".");
        var count = subStrings.length;
        if (count > 2) {
          domainName = ".${subStrings[count - 2]}.${subStrings[count - 1]}";
        } else if (count == 2) {
          domainName = ".${hostName}";
        }
      }
    }
    return domainName;
  }

  @protected
  Future<void> writeWebViewCookie(String name, String value, String domain) {
    return WebViewCookieManager().setCookie(
      WebViewCookie(name: name, value: value, domain: domain),
    );
  }

  String? get _sessionToken =>
      _sessionLoggedOut ? null : MSXUserInfoManager().getUserInfo()?.token;

  String? get bridgeSessionToken {
    if (!injectPlatformCredential || _navigationClosed) return null;
    final entry = Uri.tryParse(sourceUrl ?? '');
    final current = Uri.tryParse(currentProcessUri.value ?? sourceUrl ?? '');
    if (isDevToolPreview ||
        (entry != null && devToolWebSessionHosts.contains(entry.host))) {
      if (!MSXDevToolConfig.isEnabled ||
          entry == null ||
          sessionCookieHost(entry) == null ||
          current == null ||
          sessionCookieHost(current) == null ||
          current.origin != entry.origin) {
        return null;
      }
    } else if (current != null &&
        devToolWebSessionHosts.contains(current.host) &&
        (!MSXDevToolConfig.isEnabled || !isDevToolWebSessionUri(current))) {
      return null;
    }
    return _sessionToken;
  }

  bool _usesBusinessSession(Uri target) {
    if (_sessionCookieHost(target) != null) return true;
    if (target.scheme != 'https' || target.host.isEmpty) return false;
    final wallet = Uri.tryParse(MSXLineSwitchManager().webWalletBaseUrl);
    return isBusinessWebStorageHost(target.host) ||
        (wallet?.scheme == 'https' &&
            wallet?.host == target.host &&
            wallet?.port == target.port);
  }

  static String? sessionCookieHost(Uri target) {
    if (target.authority.contains('@')) return null;
    if (devToolWebSessionHosts.contains(target.host)) {
      return MSXDevToolConfig.isEnabled && isDevToolWebSessionUri(target)
          ? target.host
          : null;
    }
    if (target.scheme != 'https' || target.host.isEmpty) return null;
    final line = MSXLineSwitchManager();
    for (final address in [line.h5BaseUrl, line.appBaseUrl]) {
      final trusted = Uri.tryParse(address);
      if (trusted != null &&
          trusted.scheme == 'https' &&
          trusted.host == target.host &&
          trusted.port == target.port) {
        return target.host;
      }
    }
    return null;
  }

  String? _sessionCookieHost(Uri target) {
    final host = sessionCookieHost(target);
    if (host == null || !isDevToolPreview) return host;
    final entry = Uri.tryParse(sourceUrl ?? '');
    return MSXDevToolConfig.isEnabled &&
            entry != null &&
            sessionCookieHost(entry) != null &&
            entry.origin == target.origin
        ? host
        : null;
  }

  Future<void> initCookie(String? url) async {
    if (url == null) return;
    final target = Uri.tryParse(url);
    if (target == null) return;
    final sessionHost = _sessionCookieHost(target);
    final domain = getDomain(url);
    if (sessionHost != null && injectPlatformCredential) {
      final token = _sessionToken;
      if (token != null && token.isNotEmpty) {
        final session = _sessionVersion;
        final accountSession = MSXUserInfoCase().sessionGeneration;
        await MSXUserInfoManager.queueWebViewSessionCookie(() async {
          if (_navigationClosed ||
              session != _sessionVersion ||
              accountSession != MSXUserInfoCase().sessionGeneration ||
              token != _sessionToken ||
              sessionHost != _sessionCookieHost(target)) {
            return;
          }
          await writeWebViewCookie('token', token, sessionHost);
        });
      }
    }
    if (domain == null) return;
    final theme = MSXAppInfoManager().appInfo?.themeMode;
    if (theme != null) await writeWebViewCookie('theme', theme, domain);
    await writeWebViewCookie('lang', MSXAppInfoManager().getJCLang(), domain);
  }

  @override
  void dispose() {
    _navigationClosed = true;
    _releaseNativeBack();
    _closeWebShareHost();
    preProcessUri.value = null;
    currentProcessUri.value = null;
    currentVisibleUri.value = null;
    currentProcessUriRespError.value = null;
    loadProgress.value = 0;
    currentTitle.value = '';
    super.dispose();
  }

  /// 遮盖webview中显示的错误页面
  void overrideErrorUI() {
    webViewController.runJavaScript("""
      function _overrideBody() {
        if (document.body == null || document.body.append == null) {
            setTimeout(_showErrorUI, 5);
            return;
        }

        function overrideFloatContainer() {
            let mask = document.createElement('div')
            mask.style.width = window.innerWidth + 'px'
            mask.style.height = window.innerHeight + 'px'
            mask.style.position = 'fixed'
            mask.style.left = '0'
            mask.style.top = '0'
            return mask;
        }

        document.body.append(overrideFloatContainer())
    }
    _overrideBody();      
      """);
  }

  // 拦截history.pushState和history.replaceState方法
  // 因为这两个方法会在不刷新界面的情况下改变url
  // 导致无法刷新canGoForward和canGoBack的状态
  String get jsRefreshNavState => Platform.isIOS
      ? """
        function _track (fn, handler) { 
          return function interceptor() { 
            handler.apply(this, arguments) 
            return fn.apply(this, arguments) 
          } 
        } 
        history.pushState = _track(history.pushState, function (state, title, url) { 
            coinvex_bridge_.postMessage({"name" : "coinvex_refreshState" , "id" : 999});
        }) 
        history.replaceState = _track(history.replaceState, function (state, title, url) { 
            coinvex_bridge_.postMessage({"name" : "coinvex_refreshState" , "id" : 999});
        }) 
        """
      : "";

  // 支持的 scheme 列表
  static const List<String> _supportedSchemes = [
    'weixin',
    'weixinULAPI',
    'wemeet',
    'tencent-meeting',
  ];

  /// 使用支持的 scheme 启动 URL
  bool _canlaunchWithSupportedScheme(String url) {
    try {
      final uri = Uri.parse(url);
      return _supportedSchemes.contains(uri.scheme);
    } catch (e) {}
    return false;
  }
}
