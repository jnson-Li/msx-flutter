import 'dart:io';

import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class MSXLoading {
  MSXLoading._internal();
  static bool _canDismissByUser = true;

  /// 阻止触摸时使用透明遮罩，并保持 loading 到业务主动关闭。
  static show({
    String text = "",
    bool? dismissOnTap,
    bool blockTouches = false,
  }) {
    final dismissOnTouch = blockTouches ? false : dismissOnTap;
    _canDismissByUser =
        dismissOnTouch ?? EasyLoading.instance.dismissOnTap ?? true;
    BackButtonInterceptor.add(interceptor);
    EasyLoading.show(
      status: text.isEmpty ? null : text,
      dismissOnTap: dismissOnTouch,
      maskType:
          blockTouches ? EasyLoadingMaskType.clear : EasyLoadingMaskType.none,
    );
  }

  static bool interceptor(bool stopEvent, RouteInfo info) {
    if (EasyLoading.isShow) {
      if (_canDismissByUser) EasyLoading.dismiss();
      return true;
    }
    return false;
  }

  static dismiss() {
    _canDismissByUser = true;
    if (EasyLoading.isShow) {
      EasyLoading.dismiss();
    }
    BackButtonInterceptor.remove(interceptor);
  }

  static config(bool isDark) {
    EasyLoading.instance
      ..boxShadow = [const BoxShadow(color: Colors.transparent)]
      ..displayDuration = const Duration(milliseconds: 2000)
      ..indicatorType = Platform.isIOS
          ? EasyLoadingIndicatorType.ring
          : EasyLoadingIndicatorType.wave
      ..loadingStyle = EasyLoadingStyle.custom
      ..indicatorSize = 24.0
      ..radius = 10.0
      ..progressColor = const Color(0xFFBCFF2F)
      ..backgroundColor = Colors.transparent
      ..indicatorColor = const Color(0xFFBCFF2F)
      ..textColor = const Color(0xFFBCFF2F)
      ..maskType = EasyLoadingMaskType.none
      // 让 EasyLoading 根据每次 show 的 maskType 决定是否拦截。
      ..userInteractions = null
      ..dismissOnTap = true;
  }
}
