import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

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
      // 全局 loading 统一使用无底框的 Logo 描边动画（动画随亮/暗色切换配色，
      // 36x36），不再按平台区分 ring / wave 样式。EasyLoading 自身背景保持透明，
      // 因此页面上只会看到动画本身。
      ..indicatorWidget = const MSXLogoLoadingIndicator()
      ..loadingStyle = EasyLoadingStyle.custom
      ..indicatorSize = MSXLogoLoadingIndicator.defaultSize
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
