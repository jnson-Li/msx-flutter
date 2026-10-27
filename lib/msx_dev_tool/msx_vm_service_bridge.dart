import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 将 Flutter Debug 的 VM Service URI 转发给 iOS 模拟器上的宿主机辅助服务。
class MSXVMServiceBridge {
  static const MethodChannel _channel = MethodChannel('msx_vm_service_bridge');
  static bool _started = false;

  static void start() {
    if (!shouldStart(
      isDebug: kDebugMode,
      platform: defaultTargetPlatform,
      launchedFromXcode: Platform.environment['MSX_XCODE_LAUNCH'] == '1',
    )) {
      return;
    }
    if (_started) {
      return;
    }
    _started = true;
    unawaited(_publishWithRetry());
  }

  @visibleForTesting
  static bool shouldStart({
    required bool isDebug,
    required TargetPlatform platform,
    required bool launchedFromXcode,
  }) {
    return isDebug && platform == TargetPlatform.iOS && launchedFromXcode;
  }

  static Future<void> _publishWithRetry() async {
    for (var attempt = 0; attempt < 20; attempt++) {
      try {
        final info = await developer.Service.getInfo();
        final uri = info.serverUri;
        if (uri != null) {
          debugPrint(
              '[vm-service] URI ready on port ${uri.port}; publishing to iOS bridge');
          await _channel.invokeMethod<void>('publishVMServiceUri', {
            'serviceUri': uri.toString(),
          });
          return;
        }
      } catch (error) {
        if (error is MissingPluginException) {
          // VS Code 启动的 Flutter Runner 没有注册 Xcode 宿主桥，直接结束重试。
          return;
        }
        // VM Service 尚未启动时重试；开发辅助链路不能影响 App 启动。
        debugPrint('[vm-service] publish attempt failed: ${error.runtimeType}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    debugPrint(
        '[vm-service] URI unavailable after retry; skipping attach sync');
  }
}
