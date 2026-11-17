import 'dart:convert';

import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_router/msx_route_navigator.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_web_share_sheet.dart';

class MSXWebViewBridge extends JavaScriptNamespaceInterface {
  String kJsBridgeVersion = "4.23.0";
  final BuildContext context;

  final MSXWebViewController controller;

  /// 是否向页面暴露平台 token；第三方页面为 false，不注册 token 方法。
  /// 通过初始化形参赋值，保证父类构造函数调用 register() 时已可读取。
  final bool injectPlatformCredential;

  bool _scanPending = false;

  MSXWebViewBridge({
    required this.context,
    required this.controller,
    this.injectPlatformCredential = true,
  });

  bool get _active => context.mounted && !controller.isClosed;

  @override
  void register() {
    registerFunction(track);

    if (injectPlatformCredential) {
      registerFunction(userToken);
      registerFunction(appToken);
    }
    registerFunction(userId);
    registerFunction(userAssistCoin);

    registerFunction(webClose);
    registerFunction(handleBack);
    registerFunction(refreshNavState);
    registerFunction(hidNav);
    registerFunction(share);
    registerFunction(shareV2);
    registerFunction(downloadImg);

    registerFunction(appRoute);
    registerFunction(appVersion);
    registerFunction(jsBridgeVersion);
    registerFunction(appPlatform);
    registerFunction(appLang);
    registerFunction(appTheme);
    registerFunction(deniedRestrictedAlert);
    registerFunction(msxPayFunction);

    registerFunction(requestOuterH5ScanResult);
    registerFunction(OuterH5DownloadImg);
  }

  /// 埋点事件
  @pragma('vm:entry-point')
  void track(dynamic arg) {}

  /// 获取用户 token
  @pragma('vm:entry-point')
  String userToken(dynamic arg) {
    if (!injectPlatformCredential) return "";
    var token = MSXUserInfoManager().getUserInfo()?.token ?? "";
    return token;
  }

  /// 获取用户 userId
  @pragma('vm:entry-point')
  String userId(dynamic arg) {
    var userId = MSXUserInfoManager().getUserInfo()?.userId.toString() ?? "";
    return userId;
  }

  /// 获取用户辅助币种
  @pragma('vm:entry-point')
  String userAssistCoin(dynamic arg) {
    var userAssistCoin = MSXAppInfoManager().appInfo?.currency ?? "";
    return userAssistCoin;
  }

  /// 关闭当前webview 所在的vc
  @pragma('vm:entry-point')
  void webClose(dynamic arg) {
    if (_active && ModalRoute.of(context)?.isCurrent == true) {
      context.popHybrid();
    }
  }

  /// 查看页面是否可以返回，如果可以
  @pragma('vm:entry-point')
  void handleBack(dynamic arg) {
    if (!_active) return;
    final webViewController = controller.webViewController;
    webViewController.canGoBack().then((canBack) {
      if (_active && canBack) {
        webViewController.goBack();
      }
    });
  }

  /// SPA 路由变化上报：由 routeChangeObserverJs 注入脚本通过 dsbridge 原始协议
  /// （prompt('_dsbridge=refreshNavState', '{"data":"<当前 href>"}')）调用，
  /// 不依赖 H5 引入 dsbridge SDK，也不依赖 jc_h5 JavaScriptChannel。
  /// arg 为解析后的当前页面 URL，按 hidNav 三态决策更新导航栏显隐。
  @pragma('vm:entry-point')
  void refreshNavState(dynamic arg) {
    if (_active && arg is String) {
      controller.applyHidNavDecision(arg, source: 'dsbridge');
    }
  }

  /// 导航栏显隐声明：H5 可通过标准 dsbridge SDK 调用
  /// dsBridge.call('hidNav', true/false)，适用于 URL 无法携带 hidNav 参数的页面
  /// （如 SPA 内部组件切换、弹层等不改变 URL 的场景）。
  @pragma('vm:entry-point')
  void hidNav(dynamic arg) {
    // 兼容 SDK 传布尔或字符串：true / 'true' / '1' 均视为隐藏，其余视为显示
    final hidden = arg == true || (arg is String && arg.toBool());
    if (_active) controller.needHideNav.value = hidden;
  }

  /// 分享图片
  @pragma('vm:entry-point')
  void share(dynamic arg, CompletionHandler handler) {
    final map = arg as Map<String, dynamic>;
    String? img = map["imageBase64"];
    MSXHostAppRepository()
        .hostAppInfoApi
        .shareSocial(2, null, img, 1)
        .then((success) {
      if (success == true) {
        handler.complete("");
      } else {
        handler.setProgressData("");
      }
    });
  }

  /// shareV2: 支持分享文案与图片，具备明确语义（success / error）与全局互斥
  @pragma('vm:entry-point')
  Future<void> shareV2(dynamic arg, CompletionHandler handler) async {
    final coordinator = MSXWebShareCoordinator();
    final sessionId = coordinator.tryAcquireSession(context);
    if (sessionId == null) {
      handler.complete('error');
      return;
    }

    void hostClosed() => coordinator.disposeHost(context);
    controller.addWebShareHostCloseListener(hostClosed);
    coordinator.bindHostDisposal(sessionId,
        () => controller.removeWebShareHostCloseListener(hostClosed));

    bool hasCompleted = false;
    void completeOnce(String result) {
      if (!hasCompleted) {
        hasCompleted = true;
        handler.complete(result);
      }
    }

    try {
      if (!_active) {
        completeOnce('error');
        coordinator.releaseSession(sessionId);
        return;
      }

      final payload = await MSXWebShareValidator.validate(arg);
      if (payload == null) {
        completeOnce('error');
        coordinator.releaseSession(sessionId);
        return;
      }

      if (!context.mounted ||
          !_active ||
          !coordinator.isHostActiveAndVisible(context) ||
          !coordinator.isSessionValid(sessionId)) {
        completeOnce('error');
        coordinator.releaseSession(sessionId);
        return;
      }

      await showMSXWebShareSheet(
        context: context,
        payload: payload,
        sessionId: sessionId,
        onFirstFrame: () {
          if (_active && coordinator.canUpdateSheet(sessionId)) {
            completeOnce('success');
          } else {
            completeOnce('error');
            coordinator.closeSheet(sessionId, immediate: true);
          }
        },
        onDismissed: () {
          // 会话生命周期已在 coordinator 内部闭环维护
        },
      );

      completeOnce('error');
    } catch (_) {
      completeOnce('error');
      coordinator.releaseSession(sessionId);
    }
  }

  /// 下载图片
  @pragma('vm:entry-point')
  void downloadImg(dynamic arg, CompletionHandler handler) {
    final map = arg as Map<String, dynamic>;
    String? img = map["imageBase64"];
    MSXHostAppRepository().hostAppInfoApi.downloadImg(img).then((success) {
      if (success == true) {
        handler.complete("");
      } else {
        handler.setProgressData("");
      }
    });
  }

  //外部h5保存图片
  @pragma('vm:entry-point')
  void OuterH5DownloadImg(dynamic arg, CompletionHandler handler) {
    final map = arg as Map<String, dynamic>;
    String? img = map["imageBase64"];
    try {
      MSXHostAppRepository().hostAppInfoApi.downloadImg(img).then((success) {
        if (success == true) {
          handler.complete("success");
        } else {
          handler.setProgressData("error");
        }
      });
    } catch (e) {
      handler.setProgressData("error");
    }
  }

  /// 调用 app 内部路由跳转
  /// TODO router 处理 @Jeffdong.D-App
  @pragma('vm:entry-point')
  void appRoute(dynamic arg) {
    final map = arg as Map<String, dynamic>;
    String? path = map["path"];
    if (path?.isNotEmpty == true) {
      var url = "${MSXRouteScheme.baseUri}$path";
      String? params = map["params"];
      if (params?.isNotEmpty == true) {
        url = "${url}?${params}";
      }
      MSXRouteNavigator.pushWithUri(url);
    }
  }

  /// 获取 app 版本号
  @pragma('vm:entry-point')
  String appVersion(dynamic arg) {
    var version = MSXAppInfoManager().versionCode ?? "";
    return version;
  }

  /// 获取 app token
  @pragma('vm:entry-point')
  String appToken(dynamic arg) {
    if (!injectPlatformCredential) return "";
    var token = MSXUserInfoManager().getUserInfo()?.token ?? "";
    return token;
  }

  // 获取 app js版本号
  @pragma('vm:entry-point')
  String jsBridgeVersion(dynamic arg) {
    return kJsBridgeVersion;
  }

  // 获取 app 系统
  @pragma('vm:entry-point')
  String appPlatform(dynamic arg) {
    var os = MSXAppInfoManager().appInfo?.os ?? "Flutter";
    return os;
  }

  // 获取 app 语言
  @pragma('vm:entry-point')
  String appLang(dynamic arg) {
    var lang = MSXAppInfoManager().getJCLang();
    return lang;
  }

  ///获取 app 主题
  @pragma('vm:entry-point')
  String appTheme(dynamic arg) {
    var theme = MSXAppInfoManager().appInfo?.themeMode ?? "light";
    return theme;
  }

  /// 兼容旧 H5 调用，已退役的支付操作直接返回原协议的错误值。
  @pragma('vm:entry-point')
  void msxPayFunction(dynamic arg, CompletionHandler handler) {
    handler.complete('error');
  }

  // 旧 H5 协议：有效码完成回调，无效码发送 progress error。
  // 取消或重复打开扫码时保持原协议，不回传结果。
  @pragma('vm:entry-point')
  Future<void> requestOuterH5ScanResult(
    dynamic arg,
    CompletionHandler handler,
  ) async {
    if (!_active) return;
    if (_scanPending) return;
    _scanPending = true;
    String? response;
    try {
      final value = await context.push<Object>(MSXRouterManifest.scanQrPage);
      if (!_active) return;
      if (value is String) {
        final decoded = jsonDecode(value);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Invalid scan payload');
        }
        response = jsonEncode({
          'UID': decoded.containsKey('UID') ? decoded['UID'] : '',
          'amount': decoded.containsKey('amount') ? decoded['amount'] : '',
        });
      }
    } catch (error) {
      debugPrint('[WebViewScan] failed: ${error.runtimeType}');
      if (_active) handler.setProgressData('error');
    } finally {
      _scanPending = false;
    }
    if (_active && response != null) handler.complete(response);
  }

  @pragma('vm:entry-point')
  void deniedRestrictedAlert(dynamic arg) {}

  /// jc_h5 旧版通道消息处理。
  ///
  /// 除旧协议 webClose 外，还承载两类导航栏控制消息：
  /// - refreshNavState：SPA 路由变化上报（由 routeChangeObserverJs 注入脚本发出），
  ///   原生按上报 URL 的 hidNav 参数三态决策更新导航栏显隐；
  /// - hidNav：H5 主动声明导航栏显隐（value: true/false），适用于
  ///   URL 无法携带 hidNav 参数的页面。
  void handleOldVersionJs(dynamic arg) {
    if (!_active || arg is! String) return;
    final Object? message;
    try {
      message = jsonDecode(arg);
    } on FormatException {
      return;
    }
    if (message is! Map<String, dynamic>) return;
    switch (message['type']) {
      case 'webClose':
        webClose(null);
        break;
      case 'refreshNavState':
        final url = message['url'];
        if (url is String) {
          controller.applyHidNavDecision(url, source: 'routeReport');
        }
        break;
      case 'hidNav':
        final value = message['value'];
        if (value is bool) hidNav(value);
        break;
    }
  }
}
