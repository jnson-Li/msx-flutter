import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_web_performance_origins.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_base/msx_base_controller.dart';

import 'msx_open_platform_repository.dart';
import 'msx_web_game_bridge.dart';
import 'msx_web_game_domain_selector.dart';
import 'msx_web_game_link_policy.dart';
import 'msx_web_game_models.dart';
import 'msx_web_game_oauth_controller.dart';
import 'msx_web_game_texts.dart';
import 'msx_web_game_transfer_controller.dart';
import 'msx_web_game_url.dart';

/// 打开页面前的加载错误，对应 RN 页面的 errorKey。
enum MSXWebGameLoadError { missingAppId, missingH5Url, loadAppFailed }

/// 容器状态：校验授权域名中 / 可加载 / 被域名白名单拦截。
enum MSXWebGameLoadState { checking, ready, blocked }

/// 被拦截时的原因。
class MSXWebGameBlockError {
  const MSXWebGameBlockError(this.error, {this.hostname});

  final MSXWebAuthDomainError error;
  final String? hostname;
}

/// WebGame 页面控制器，合并 RN 的 `WebGameIndex`（加载应用信息、解析地址与主题）
/// 与 `GameWebView`（域名校验、JSBridge 分发）两层逻辑。
///
/// 打开流程：拉取应用详情 → 解析 H5 地址（路由 uri 优先，其次 extraInfo）→
/// 正式环境镜像改写 → 追加 language/theme/t → 按 `webAuthDomain` 校验域名 → 加载 WebView。
/// RN 里页面和容器各请求一次应用详情，这里共用同一份详情，只请求一次。
class MSXWebGameController extends MSXBaseController {
  MSXWebGameController({
    required this.appId,
    this.paramUri,
    this.paramTitle,
    this.paramTheme,
    required this.texts,
    required this.repository,
    MSXWebGameDomainSelector? domainSelector,
    required this.languageId,
    required this.appUserTheme,
    required this.getSession,
    this.onClosePage,
    MSXWebLoadTracker? pageLoadTracker,
  })  : pageLoadTracker = pageLoadTracker ??
            MSXWebLoadTracker(
                webGame: true, trustedOrigins: msxWebPerformanceTrustedOrigins),
        domainSelector = domainSelector ?? MSXWebGameDomainSelector.shared {
    oauth = MSXWebGameOAuthController(
      repository: repository,
      getSession: getSession,
      getAppInfo: _fetchOAuthAppInfo,
      texts: texts,
      runScript: _runScript,
      onCancelled: onClosePage,
    );
    transfer = MSXWebGameTransferController(
      repository: repository,
      getSession: getSession,
      getAppInfo: () => appInfo.value,
      texts: texts,
      runScript: _runScript,
    );
  }

  final String appId;
  final String? paramUri;
  final String? paramTitle;
  final String? paramTheme;
  final MSXWebGameTexts texts;
  final MSXOpenPlatformRepository repository;
  final MSXWebGameDomainSelector domainSelector;

  /// 当前 App 语言对应的开放平台语言码。
  final String Function() languageId;

  /// 当前 App 主题（dark / light）。
  final String? Function() appUserTheme;
  final String Function() getSession;

  /// OAuth 被用户取消后关闭页面。
  final void Function()? onClosePage;

  late final MSXWebGameOAuthController oauth;
  late final MSXWebGameTransferController transfer;

  final RxBool loading = false.obs;
  final Rxn<MSXWebGameLoadError> loadError = Rxn<MSXWebGameLoadError>();
  final Rxn<String> h5Uri = Rxn<String>();
  final RxString title = ''.obs;
  final RxString iconUrl = ''.obs;
  final Rxn<String> appTheme = Rxn<String>();
  final RxBool preferAppTheme = kWebGamePreferAppTheme.obs;
  final Rx<MSXWebGameLoadState> loadState = MSXWebGameLoadState.checking.obs;
  final Rxn<MSXWebGameBlockError> blockError = Rxn<MSXWebGameBlockError>();
  final Rxn<MSXWebGameAppInfo> appInfo = Rxn<MSXWebGameAppInfo>();

  /// 首屏就绪或首次加载结束后，H5 内部跳转不再显示遮罩。
  final RxBool webLoading = true.obs;
  final RxBool initialLoadDone = false.obs;

  /// 由页面注入：在 WebView 中执行脚本。
  Future<void> Function(String script)? scriptRunner;

  /// 由页面注入：处理 H5 的保存图片请求。
  Future<void> Function(MSXSaveImageParams params)? saveImageHandler;

  bool _closed = false;
  int _loadVersion = 0;
  int _documentVersion = 0;
  bool _documentStarted = false;

  /// 免翻墙镜像改写后的 host；仅当原始地址已通过 `webAuthDomain` 校验时才记录。
  String? _approvedMirrorHost;

  /// 当前展示主题。
  String get displayTheme => resolveDisplayTheme(
        preferAppTheme: preferAppTheme.value,
        appUserTheme: appUserTheme(),
        appTheme: appTheme.value,
        paramTheme: paramTheme,
      );

  /// 应用的网页授权域名配置。
  String? get webAuthDomain => getWebAuthDomain(appInfo.value?.extraInfo);

  /// WebView 内导航的域名边界，与 RN 一致：以应用配置的 `webAuthDomain` 为准，
  /// 未配置时返回 null（不限制，所有 http(s) 链接留在 WebView）。
  String? get navigationAuthDomain {
    final configured = webAuthDomain;
    if (configured == null) return null;
    // 已通过白名单校验的免翻墙镜像与原域名等价，镜像内的跳转同样留在 WebView。
    final mirror = _approvedMirrorHost;
    return mirror == null ? configured : '$configured,$mirror';
  }

  /// 主框架加载失败后重新加载：丢弃已缓存的镜像选择并重新拉取详情、重新选镜像，
  /// 避免一直重试已经失效的镜像。
  Future<void> reloadAfterFailure() {
    _documentVersion++;
    _documentStarted = false;
    pageLoadTracker.restart();
    domainSelector.resetSelection();
    initialLoadDone.value = false;
    webLoading.value = true;
    return load();
  }

  /// 页面是否应显示加载遮罩。
  bool get showLoading =>
      loadState.value == MSXWebGameLoadState.checking ||
      (webLoading.value && !initialLoadDone.value);

  Future<void> _runScript(String script) async {
    final runner = scriptRunner;
    if (runner == null || _closed) return;
    try {
      await runner(script);
    } catch (error) {
      // 页面销毁或 WebView 未就绪时回调失败不影响业务状态，只记录异常类型。
      debugPrint('[WebGame] 回调脚本执行失败: ${error.runtimeType}');
    }
  }

  /// OAuth 弹窗需要的应用详情：只返回给授权流程并补充权限说明，
  /// 不写入页面的 [appInfo]——H5 可以为其他 appId 发起授权，不能覆盖当前打开的应用。
  Future<MSXWebGameAppInfo> _fetchOAuthAppInfo(String requestAppId) async {
    final detail = await repository.fetchAppDetail(requestAppId);
    return detail.copyWith(
      permissions: [texts.oauthPermOpenId, texts.oauthPermPrivacy],
    );
  }

  /// 加载应用详情并解析最终 H5 地址。
  Future<void> load() async {
    final version = ++_loadVersion;
    bool isStale() => _closed || version != _loadVersion;

    if (appId.isEmpty) {
      loadError.value = MSXWebGameLoadError.missingAppId;
      loading.value = false;
      return;
    }

    loading.value = true;
    loadError.value = null;
    // 主题以请求发起时的 App 主题为准，与 RN 的闭包取值一致。
    final userTheme = appUserTheme();

    try {
      final detail = await repository.fetchAppDetail(appId);
      if (isStale()) return;

      appInfo.value = detail;
      // 标题优先使用路由参数，其次是后台配置的应用名称。
      final routeTitle = paramTitle?.trim() ?? '';
      title.value = routeTitle.isNotEmpty ? routeTitle : detail.name;
      if (detail.iconUrl != null && detail.iconUrl!.isNotEmpty) {
        iconUrl.value = detail.iconUrl!;
      }

      final preferAppThemeValue = resolvePreferAppTheme(detail.extraInfo);
      preferAppTheme.value = preferAppThemeValue;
      final resolvedTheme = resolveAppTheme(detail.extraInfo);
      if (resolvedTheme != null) appTheme.value = resolvedTheme;

      // 路由参数 uri 优先，其次取开放平台 extraInfo 里配置的地址。
      final resolved = (paramUri != null && paramUri!.isNotEmpty)
          ? paramUri!
          : resolveH5Uri(detail.extraInfo);

      if (resolved == null) {
        loadError.value = MSXWebGameLoadError.missingH5Url;
      } else {
        final rewritten = await domainSelector.rewriteAccessibleH5Url(resolved);
        if (isStale()) return;
        final theme = resolveDisplayTheme(
          preferAppTheme: preferAppThemeValue,
          appUserTheme: userTheme,
          appTheme: resolvedTheme,
          paramTheme: paramTheme,
        );
        final finalUri = appendH5QueryParams(
          rewritten,
          language: languageId(),
          theme: theme,
        );
        // 白名单校验的是应用配置的原始地址：镜像是 App 内置的受信任池，
        // 改写后的 host 不在配置里，不能因此把合法应用拦截掉。
        _applyDomainValidation(resolved, detail);
        _approvedMirrorHost = loadState.value == MSXWebGameLoadState.ready &&
                rewritten != resolved
            ? extractHostname(rewritten)
            : null;
        pageLoadTracker.setEntryUrl(finalUri);
        h5Uri.value = finalUri;
      }
    } catch (error) {
      if (isStale()) return;
      // 只记录异常类型和应用 ID，不输出请求体或登录信息。
      debugPrint('[WebGame] 加载应用详情失败 appId=$appId: ${error.runtimeType}');
      loadError.value = MSXWebGameLoadError.loadAppFailed;
    } finally {
      if (!isStale()) loading.value = false;
    }
  }

  /// 按应用的 `webAuthDomain` 校验最终地址：不通过则拦截，不加载 WebView。
  void _applyDomainValidation(String uri, MSXWebGameAppInfo detail) {
    final check = validateUrlAgainstWebAuthDomain(
      uri,
      getWebAuthDomain(detail.extraInfo),
    );
    if (!check.ok) {
      blockError.value =
          MSXWebGameBlockError(check.error!, hostname: check.hostname);
      loadState.value = MSXWebGameLoadState.blocked;
      return;
    }
    blockError.value = null;
    loadState.value = MSXWebGameLoadState.ready;
  }

  final MSXWebLoadTracker pageLoadTracker;

  /// WebView 首次开始加载。
  void onWebLoadStart({String? url}) {
    _documentVersion++;
    _documentStarted = true;
    pageLoadTracker.started(url);
    if (!initialLoadDone.value) webLoading.value = true;
  }

  /// WebView 加载结束（成功或失败），之后 H5 内部跳转不再显示遮罩。
  void onWebLoadEnd({String? url}) {
    pageLoadTracker.finished(url);
    _hideInitialLoading();
  }

  void _hideInitialLoading() {
    webLoading.value = false;
    initialLoadDone.value = true;
  }

  Future<void> onBridgeMessage(
    String rawData, {
    Future<bool> Function(String script)? checkCurrentDocument,
  }) async {
    final document = parseFirstScreenReadyDocument(rawData);
    if (document != null) {
      if (!_canRevealFirstScreen || checkCurrentDocument == null) return;
      final version = _documentVersion;
      try {
        final matches =
            await checkCurrentDocument(makeFirstScreenDocumentCheck(document));
        if (matches && version == _documentVersion && _canRevealFirstScreen) {
          _hideInitialLoading();
        }
      } catch (error) {
        debugPrint('[WebGame] 首屏信号校验失败: ${error.runtimeType}');
      }
      return;
    }
    final saveParams = parseSaveImageMessage(rawData);
    if (saveParams != null) {
      await saveImageHandler?.call(saveParams);
      return;
    }
    oauth.handleBridgeMessage(rawData);
    transfer.handleBridgeMessage(rawData);
  }

  bool get _canRevealFirstScreen =>
      !_closed &&
      _documentStarted &&
      loadState.value == MSXWebGameLoadState.ready &&
      !initialLoadDone.value;

  @override
  void onClose() {
    pageLoadTracker.dispose();
    _closed = true;
    scriptRunner = null;
    saveImageHandler = null;
    oauth.onClose();
    transfer.onClose();
    loading.close();
    loadError.close();
    h5Uri.close();
    title.close();
    iconUrl.close();
    appTheme.close();
    preferAppTheme.close();
    loadState.close();
    blockError.close();
    appInfo.close();
    webLoading.close();
    initialLoadDone.close();
    super.onClose();
  }
}
