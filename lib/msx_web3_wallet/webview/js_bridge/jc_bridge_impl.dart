import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:get/get.dart';

const String tag1 = "ActivityBridge";

typedef HandleActivityMethod = void Function(
  BuildContext context,
  int id,
  String name,
  Map<String, dynamic>? object,
  InAppWebViewController controller,
);

typedef OnWebViewSetAppBar = void Function(String? title, List<String>? actions);
typedef OnWebViewSetSkeleton = void Function(bool show);

class JcBridge {
  /// 注释的暂不支持，走统一的弹窗
  static final Map<String, HandleActivityMethod> _methodMap = {
    "jc_refreshState": _handleRefreshState,
  };

  static void handleMethod(
    BuildContext context,
    InAppWebViewController controller,
    Map<String, dynamic> data, {
    OnWebViewSetAppBar? onWebViewSetAppBar,
    OnWebViewSetSkeleton? onWebViewSetSkeleton,
  }) async {
    String name = data['name'];
    int id = data['id'];
    var obj = data['object'];
    Map<String, dynamic>? objects;
    if (obj is Map && obj.isNotEmpty) objects = obj.cast<String, dynamic>();

    // 刷新状态栏不需要白名单，是通用方法
    if (name == 'jc_refreshState') {
      _handleRefreshState.call(
        context,
        id,
        name,
        objects,
        controller,
      );
      return;
    }
  }

// ----------------------- 签名相关 -----------------------

  static int lastRefreshTime = 0;

  // 刷新状态栏
  // HTML5 history.pushState()和history.replaceState()
  // 方法会在不刷新界面的情况下重置url
  static void _handleRefreshState(
    BuildContext context,
    int id,
    String name,
    Map<String, dynamic>? object,
    InAppWebViewController controller,
  ) async {
    int now = DateTime.now().millisecondsSinceEpoch;
    // 有的网页可能会多次调用，因此加上时间限制
    if (now - lastRefreshTime > 50) {
      lastRefreshTime = now;
      var dapp = Get.find<DappController>();
      dapp.refreshWebViewNav.value++;
    }
  }

  /// 发送结果
  static void sendResult(
    InAppWebViewController controller,
    int id,
    Map<String, dynamic> message,
  ) {
    message['id'] = id;
    message['fromKC'] = true;
    String script = "window.postMessage('${jsonEncode(message)}')";
    if (!kReleaseMode) {
    }
    controller.evaluateJavascript(source: script);
  }
}
