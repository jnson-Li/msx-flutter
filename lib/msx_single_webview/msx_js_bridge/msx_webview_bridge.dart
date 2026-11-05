import 'dart:convert';

import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_web/msx_pay_js_bridge.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_router/msx_route_navigator.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

class MSXWebViewBridge extends JavaScriptNamespaceInterface {
  String kJsBridgeVersion = "4.23.0";
  final BuildContext context;

  MSXWebViewBridge({required this.context});

  @override
  void register() {
    registerFunction(track);

    registerFunction(userToken);
    registerFunction(userId);
    registerFunction(userAssistCoin);

    registerFunction(webClose);
    registerFunction(handleBack);
    registerFunction(refreshNavState);
    registerFunction(hidNav);
    registerFunction(share);
    registerFunction(downloadImg);

    registerFunction(appRoute);
    registerFunction(appVersion);
    registerFunction(appToken);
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
    context.popHybrid();
  }

  /// 查看页面是否可以返回，如果可以
  @pragma('vm:entry-point')
  void handleBack(dynamic arg) {
    final webViewController =
        Get.find<MSXWebViewController>().webViewController;
    webViewController.canGoBack().then((canBack) {
      if (canBack) {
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
    Get.find<MSXWebViewController>()
        .applyHidNavDecision(arg is String ? arg : null, source: 'dsbridge');
  }

  /// 导航栏显隐声明：H5 可通过标准 dsbridge SDK 调用
  /// dsBridge.call('hidNav', true/false)，适用于 URL 无法携带 hidNav 参数的页面
  /// （如 SPA 内部组件切换、弹层等不改变 URL 的场景）。
  @pragma('vm:entry-point')
  void hidNav(dynamic arg) {
    // 兼容 SDK 传布尔或字符串：true / 'true' / '1' 均视为隐藏，其余视为显示
    final hidden = arg == true || (arg is String && arg.toBool());
    Get.find<MSXWebViewController>().needHideNav.value = hidden;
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

  /// jupay h5 function
  @pragma('vm:entry-point')
  void msxPayFunction(dynamic arg, CompletionHandler handler) {
    msxPayHandlerH5Js(context, arg).then((value) {
      handler.complete(value);
    });
  }

  //h5 获取相册相机扫描结果
  @pragma('vm:entry-point')
  void requestOuterH5ScanResult(dynamic arg, CompletionHandler handler) {
    context.push(MSXRouterManifest.scanQrPage).then((value) {
      if (value is String) {
        try {
          Map<String, dynamic> jsonMap = json.decode(value);
          Map<String, dynamic> resultMap = {
            'UID': jsonMap.containsKey('UID') ? jsonMap['UID'] : '',
            'amount': jsonMap.containsKey('amount') ? jsonMap['amount'] : '',
          };

          String resultString = json.encode(resultMap);
          handler.complete(resultString);
        } catch (e) {
          handler.setProgressData("error");
        }
      }
    });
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
    Map<String, dynamic> json;
    try {
      json = jsonDecode(arg);
    } catch (e) {
      // 旧通道消息由 H5 自由拼接，可能为非法 JSON，按安全默认行为忽略
      return;
    }
    final type = json["type"] as String?;
    switch (type) {
      case "webClose":
        {
          webClose({});
          break;
        }
      case "refreshNavState":
        {
          final url = json["url"] as String?;
          Get.find<MSXWebViewController>()
              .applyHidNavDecision(url, source: 'routeReport');
          break;
        }
      case "hidNav":
        {
          Get.find<MSXWebViewController>().needHideNav.value =
              json["value"] == true;
          break;
        }
    }
  }
}
