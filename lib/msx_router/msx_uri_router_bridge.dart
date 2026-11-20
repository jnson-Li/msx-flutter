import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

/// URI 路由桥接器
/// 处理 msxpro://app.com/ 格式的 URI
class MSXUriRouterBridge {
  static const MethodChannel _channel = MethodChannel('uri_router_bridge');
  
  /// 初始化桥接器
  /// 
  /// 设置原生端调用 Flutter 的方法通道
  static Future<void> initialize() async {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'handlePushLink':
          return handlePushLink(call.arguments['uri'] as String?);
        case 'handleInternalUri':
          final String uri = call.arguments['uri'] as String;
          final bool isPresent = call.arguments['isPresent'] as bool? ?? false;
          return await handleInternalUri(uri, isPresent);
        default:
          throw PlatformException(
            code: 'Unimplemented',
            details: 'Method ${call.method} not implemented',
          );
      }
    });
    // Android 原生收到冷启动通知时缓存 URI；监听就绪后再触发已有鉴权路由。
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod<void>('ready');
      } catch (error) {
        logger.e('Push route readiness handshake failed: ${error.runtimeType}');
      }
    }
  }
  
  /// 推送的 click_link 仅接受内部路由和 HTTP(S)，非法链接不触发页面跳转。
  static String? validPushLink(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    if (MSXRouteScheme.isInternalUri(uri)) {
      return value;
    }
    if (uri.scheme == 'https' || uri.scheme == 'http') return value;
    return null;
  }

  static Future<bool> handlePushLink(
    String? value, {
    int retryCount = 0,
  }) async {
    final link = validPushLink(value);
    if (link == null) return false;
    // 所有内部 scheme 均进入统一鉴权路由，不能将新 scheme 当作网页打开。
    if (MSXRouteScheme.isInternalUri(Uri.parse(link))) {
      return handleInternalUri(link, false);
    }
    if (Global.navigatorKey.currentState == null) {
      // 冷启动时导航器可能尚未完成首帧挂载，短暂延后重试避免丢失外部推送链接。
      if (retryCount >= 10) return false;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      return handlePushLink(link, retryCount: retryCount + 1);
    }
    pushToWebView(url: link);
    return true;
  }

  /// 处理内部 URI
  /// 
  /// [uri] 完整的 URI 字符串
  /// [isPresent] 是否使用 present 模式（iOS 特有）
  static Future<bool> handleInternalUri(String uri, bool isPresent) async {
    try {
      final parsedUri = Uri.tryParse(uri);
      if (parsedUri == null || !MSXRouteScheme.isInternalUri(parsedUri)) {
        return false;
      }
      final baseUrl = '${parsedUri.scheme}://${MSXRouteScheme.authority}';
      
      // 获取正确的上下文
      final navigatorState = Global.navigatorKey.currentState;
      if (navigatorState == null) {
        return false;
      }
      
      final context = navigatorState.context;
      // 验证 GoRouter 是否可用
      try {
        GoRouter.of(context);
      } catch (e) {
        return false;
      }
      if (uri == '$baseUrl/help') {
        pushToIntercom();
        return true;
      }
      // 使用 MSXNativeRouteHandler 处理 URI
      MSXNativeRouteHandler.handleNativeUri(context, uri);
      return true;
    } catch (e) {
      return false;
    }
  }
}
