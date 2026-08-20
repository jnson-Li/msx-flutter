import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
// import 'package:sensors_plus/sensors_plus.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';

class MSXShakeEnvSwitcher {
  static StreamSubscription? _subscription;
  static int _shakeCount = 0;
  static Timer? _resetTimer;
  static const int _requiredShakes = 3;
  static const double _shakeThreshold = 20.0;
  static const Duration _window = Duration(seconds: 3);
  static int _lastShakeTime = 0;
  static BuildContext? _context;

  static GlobalKey<NavigatorState>? _navigatorKey;

  static void setOnShakeCallback(VoidCallback cb) {
    _onShakeCallback = cb;
  }

  static VoidCallback? _onShakeCallback;

  static void init() {
    if (kDebugMode || kEnableDevTool) return; // 只在debug模式下生效
    // _subscription ??= accelerometerEvents.listen(_onAccelerometerEvent);
  }

  // static void _onAccelerometerEvent(AccelerometerEvent event) {
  //   double acceleration = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
  //   int now = DateTime
  //       .now()
  //       .millisecondsSinceEpoch;
  //   if (acceleration > _shakeThreshold && event.x > 30) {
  //     _shakeCount++;
  //     _resetTimer?.cancel();
  //     _resetTimer = Timer(_window, () {
  //       _shakeCount = 0;
  //     });
  //     if (_shakeCount >= _requiredShakes && (now - _lastShakeTime) > 3000) {
  //       _shakeCount = 0;
  //       _lastShakeTime = now;
  //       _onShakeCallback?.call();
  //       MSXDevToolConfig.devOpen = true;
  //       XCMToast.success("JCDev Tool 已开启");
  //     }
  //   }
  // }

  static void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _resetTimer?.cancel();
    _resetTimer = null;
    _shakeCount = 0;
  }
}