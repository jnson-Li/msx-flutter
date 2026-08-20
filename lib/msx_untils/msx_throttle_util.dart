
// 防止重复点击方法
import 'dart:async';
import 'package:flutter/widgets.dart';

class MSXJCThrottleUtil {
  static const Duration _KDelay = Duration(milliseconds: 500);
  var enable = true;

  Function onPressed( Function func, {
    Duration delay = _KDelay,
    Function? invalidFunc,
  }) {
    return () {
      if (enable) {
        func();
        enable = false;
        Future.delayed(delay, () {
          enable = true;
        });
      } else {
        invalidFunc!();
      }
    };
  }

  GestureTapCallback onTapCallback(GestureTapCallback onTap, {
    Duration delay = _KDelay,
    GestureTapCallback? invalidTap
  }) {
    return () {
      if (enable) {
        onTap();
        enable = false;
        Future.delayed(delay, () {
          enable = true;
        });
      } else {
        invalidTap?.call();
      }
    };
  }

}
