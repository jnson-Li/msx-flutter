import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import 'package:msx/msx_tracker/msx_user_tracker.dart';
///崩溃日志记录
class MSXErrorLogger {
  static final Logger _logger = Logger();
  static bool _isInitialized = false;
  static String? _serverUrl;
  static Map<String, String> _additionalHeaders = {};
  static Map<String, dynamic> _additionalData = {};

  /// 初始化错误捕获
  /// [serverUrl] 日志上报服务器地址
  /// [appVersion] 当前应用版本
  /// [deviceInfo] 设备信息
  static void initialize({
    String? serverUrl,
    Map<String, String>? headers,
    Map<String, dynamic>? additionalData,
  }) {
    if (_isInitialized) return;
    _isInitialized = true;
    _serverUrl = serverUrl;
    _additionalHeaders = headers ?? {};
    _additionalData = additionalData ?? {};

    // 捕获 Flutter 框架错误
    FlutterError.onError = (FlutterErrorDetails details) {
      _logFlutterError(details);
      _reportToServer(details.exception, details.stack ?? StackTrace.current);
    };

    // 捕获 Dart 层错误
    PlatformDispatcher.instance.onError = (error, stack) {
      _logDartError(error, stack);
      _reportToServer(error, stack);
      return true; // 阻止错误继续传播
    };
  }

  /// 记录 Flutter 框架错误
  static void _logFlutterError(FlutterErrorDetails details) {
    _logger.e(
      'Flutter Error: ${details.exception}',
      error: details.exception,
      stackTrace: details.stack,
    );
  }

  /// 记录 Dart 层错误
  static void _logDartError(Object error, StackTrace stack) {
    _logger.e(
      'Dart Error: $error',
      error: error,
      stackTrace: stack,
    );
  }

  /// 上报错误到服务器
  static Future<void> _reportToServer(
      Object error,
      StackTrace stack,
      ) async {

    try {
      ///这里改为用户行为上报
      MSXUserBehaviorTracker().setDartAndFlutterErrorEvent(error,stack);
    } catch (e) {
      _logger.e('Failed to report error to server: $e');
    }
  }

  /// 记录自定义日志
  static void logInfo(String message, [dynamic data]) {
    _logger.i(message, error: data);
    _recordLogToServer('INFO', message, data);
  }

  /// 记录警告
  static void logWarning(String message, [dynamic data]) {
    _logger.w(message, error: data);
    _recordLogToServer('WARNING', message, data);
  }

  /// 记录错误
  static void logError(String message, [dynamic error, StackTrace? stack]) {
    _logger.e(message, error: error, stackTrace: stack);
    if (error != null) {
      _reportToServer(error, stack ?? StackTrace.current);
    } else {
      _recordLogToServer('ERROR', message);
    }
  }

  /// 记录日志到服务器
  static Future<void> _recordLogToServer(
      String level,
      String message, [
        dynamic data,
      ]) async {
  }

  /// 设置附加数据
  static void setAdditionalData(Map<String, dynamic> data) {
    _additionalData = {..._additionalData, ...data};
  }

  /// 设置请求头
  static void setAdditionalHeaders(Map<String, String> headers) {
    _additionalHeaders = {..._additionalHeaders, ...headers};
  }
}


Future<void> runWithErrorHandling({
  String? serverUrl,
  Map<String, String>? headers,
  Map<String, dynamic>? additionalData,
  required Future<void> Function() appRunner,
}) async {

    MSXErrorLogger.initialize(
      serverUrl: serverUrl,
      headers: headers,
      additionalData: additionalData,
    );

  await runZonedGuarded<Future<void>>(
        () async {
      await appRunner();
    },
        (error, stackTrace) {
      MSXErrorLogger.logError('Uncaught error', error, stackTrace);
    },
  );
}