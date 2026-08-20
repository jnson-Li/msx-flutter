import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_route_mapping.dart';

/// URI 路由桥接器
/// 处理 mxcmappinternal://app.com/ 格式的 URI
class MSXUriRouterBridge {
  static const MethodChannel _channel = MethodChannel('uri_router_bridge');
  
  /// 初始化桥接器
  /// 
  /// 设置原生端调用 Flutter 的方法通道
  static void initialize() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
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
  }
  
  /// 处理内部 URI
  /// 
  /// [uri] 完整的 URI 字符串
  /// [isPresent] 是否使用 present 模式（iOS 特有）
  static Future<bool> handleInternalUri(String uri, bool isPresent) async {
    try {
      const baseUrl = "mxcmappinternal://app.com";
      // 验证 URI 格式
      if (!uri.startsWith(baseUrl)) {
        return false;
      }
      
      // 获取正确的上下文
      final navigatorState = Global.navigatorKey.currentState;
      if (navigatorState == null) {
        return false;
      }
      
      final context = navigatorState.context;
      if (context == null) {
        return false;
      }
      
      // 验证 GoRouter 是否可用
      try {
        GoRouter.of(context);
      } catch (e) {
        return false;
      }
      if (uri == '$baseUrl/help') {
        pushToHelp();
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