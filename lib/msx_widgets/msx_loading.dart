import 'dart:io';

import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class MSXLoading {
  MSXLoading._internal();

  static show({String text = ""}) {
    BackButtonInterceptor.add(interceptor);
    EasyLoading.show(status: text.isEmpty ? null : text);
  }

  static bool interceptor(bool stopEvent, RouteInfo info) {
    if (EasyLoading.isShow) {
      EasyLoading.dismiss();
      return true;
    }
    return false;
  }

  static dismiss() {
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
