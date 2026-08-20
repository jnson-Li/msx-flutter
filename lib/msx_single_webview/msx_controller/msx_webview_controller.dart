import 'dart:async';
import 'dart:io';

import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'package:msx/msx_single_webview/msx_common/msx_Constants.dart';


class MSXWebViewController extends MSXBaseController {
  late DWebViewController webViewController;
  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  Rx<int> loadProgress = 0.obs;

  /// 即将加载的uri， 也可能不加载(黑名单)
  Rx<String?> preProcessUri = Rx(null);

  /// 当前加载的uri，
  Rx<String?> currentProcessUri = Rx(null);
  Rx<String?> currentVisibleUri = Rx(null);
  Rx<WebResourceError?> currentProcessUriRespError = Rx(null);

  String? title;
  String? sourceUrl; // 源地址

  RxBool canBack = true.obs;
  RxBool isEnableShare = false.obs;
  RxBool needFullScreen = false.obs;
  RxBool needHideNav = false.obs;
  RxBool safeArea = true.obs;
  RxBool isBackToFinish=false.obs;
  //网页强制隐藏导航栏
  bool? forceHideNav;

  MSXWebViewController({this.title, this.sourceUrl}) {
    // #docregion platform_features
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
      );
    } else {
      params = AndroidWebViewControllerCreationParams();
    }

    final DWebViewController controller =
        DWebViewController.fromPlatformCreationParams(params);
    if (controller.platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true); // Optional: for debugging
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
            } else {
            }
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
      iosVC.setInspectable(true);
    }

    var jcUserAgent = MSXAppInfoManager().appInfo?.userAgent;

    controller
      ..setUserAgent(jcUserAgent)
      ..clearCache()
      ..setNavigationDelegate(NavigationDelegate(onProgress: (progress) {
        if (progress == 100) {
          webViewController.canGoBack().then((canBack) {
            this.canBack.value = !canBack;
          });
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
        currentProcessUri.value = url;
        preProcessUri.value = null;
        currentProcessUriRespError.value = null;
        if (url.contains(MSXZendeskHelper.baseZendeskUrl)) {
          isEnableShare.value = true;
        } else {
          isEnableShare.value = false;
        }
        Uri uri = Uri.parse(url);
        if (['http', 'https'].contains(uri.scheme)) {
          var params = uri.queryParameters;
          var hidNav = params["hidNav"] ?? "false";
          ///状态栏高度
         if (hidNav.toBool() == true) {
            forceHideNav = true;
            needHideNav.value = hidNav.toBool();
          }
        }
        loadProgress.value = 10;
      }, onPageFinished: (url) {
        loadProgress.value = 100;
        webViewController.canGoBack().then((canBack) {
          this.canBack.value = !canBack;
        });
      }, onWebResourceError: (error) {
        currentProcessUriRespError.value = error;
        if (isBadWebUrl()) {
          overrideErrorUI();
        }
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
            .then((value) =>
            SystemChrome.setPreferredOrientations([
                  Platform.isAndroid
                      ? DeviceOrientation.landscapeLeft
                      : DeviceOrientation.landscapeRight
                ])
        );
      } else {
        MSXHostAppRepository().hostAppInfoApi.setApplicationRotation(false).then(
            (value) =>
                SystemChrome.setPreferredOrientations(
                [DeviceOrientation.portraitUp])
        );
      }
    });
  }

  bool _isShowingLaunchDialog = false;

  NavigationDecision onRequest(String url) {
    Uri uri = Uri.parse(url);
    webViewController.canGoBack().then((canBack) {
      this.canBack.value = !canBack;
    });
    // 25年9月，增加'about'判断
    // 场景：网页内部可能多次调用该方法，当 url=about:blank时，会多次走到else逻辑，多次打开跳转外部应用弹窗
    // eg：加载网页 https://support.jucoin.blog/hc/en-001/articles/50943688050329
    if (['http', 'https','about'].contains(uri.scheme)) {
      var params = uri.queryParameters;
      var externalBrowser = params["externalBrowser"] ?? "false";
      if (externalBrowser.toBool()) {
        goExternalBrowser(url, url, force: true);
        return NavigationDecision.prevent;
      }
      var hidNav = params["hidNav"] ?? "false";
      var shouldFullScreen = params["shouldFullScreen"] ?? "false";
      needHideNav.value = forceHideNav ?? hidNav.toBool();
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
          } catch (e) {
          }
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
    Uri? initURi = Uri.tryParse(preProcessUri.value ?? '');
    var curUrl = await webViewController.currentUrl();
    Uri? curUri = Uri.tryParse(curUrl ?? '');
    String? title;

    /// 优先使用配置的title
    if (initURi?.host == curUri?.host) {
      title = this.title;
      if (title != null) return title;
    }
    return await webViewController.getTitle();
  }

  bool isBadWebUrl() {
    var error = currentProcessUriRespError.value;
    if (error == null) return false;
    var type = error.errorType;
    var code = error.errorCode;
    if (Platform.isIOS) {
      if (error.errorCode == -999) {
        webViewController.scrollTo(0, 1);
        return false;
      }
      if (error.isForMainFrame == false) {
        return false;
      }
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
      if (error.isForMainFrame == false) {
        return false;
      }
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

  void loadUrl(String? uri, {bool ignoreBlack = false}) async {
    preProcessUri.value = uri;
    if (_allowWebUri(uri, ignoreBlack: ignoreBlack)) {
      await initCookie(uri);
      currentProcessUri.value = uri;
      var myUri = Uri.parse(uri!);
      handlerUrl(myUri);
      webViewController.loadRequest(myUri);
    }
  }

  void handlerUrl(Uri uri){
    var params = uri.queryParameters;
    var isBackFinished = params[WEBVIEW_IS_BACK_FINISHED] ?? "false";
    isBackToFinish.value=isBackFinished.toBool();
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

  Future initCookie(String? url) async {
    var cookieManager = WebViewCookieManager();
    var domain = getDomain(url);
    // set the cookie
    if (domain != null) {
      var lang = MSXAppInfoManager().getJCLang();
      var theme = MSXAppInfoManager().appInfo?.themeMode;
      var token = MSXUserInfoManager().getUserInfo()?.token;

      if (token != null) {
        var tokenCookie =
            WebViewCookie(name: "token", value: token, domain: domain);
        await cookieManager.setCookie(tokenCookie);
      }
      if (theme != null) {
        var themeCookie =
            WebViewCookie(name: "theme", value: theme, domain: domain);
        await cookieManager.setCookie(themeCookie);
      }
      var langCookie = WebViewCookie(name: "lang", value: lang, domain: domain);
      await cookieManager.setCookie(langCookie);
    }
  }

  void dispose() {
    preProcessUri.value = null;
    currentProcessUri.value = null;
    currentVisibleUri.value = null;
    currentProcessUriRespError.value = null;
    loadProgress.value = 0;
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
    } catch (e) {
    }
    return false;
  }
}
