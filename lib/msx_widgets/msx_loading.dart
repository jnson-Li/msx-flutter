import 'dart:io';

import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class MSXLoading {
  MSXLoading._internal();
  static bool _canDismissByUser = true;

  // 下单等请求可指定不可手动关闭，默认沿用全局配置，兼容其他入口。
  static show({String text = "", bool? dismissOnTap}) {
    _canDismissByUser = dismissOnTap ?? EasyLoading.instance.dismissOnTap ?? true;
    BackButtonInterceptor.add(interceptor);
    EasyLoading.show(status: text.isEmpty ? null : text, dismissOnTap: dismissOnTap);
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
      ..userInteractions = true
      ..dismissOnTap = true;
  }
}
