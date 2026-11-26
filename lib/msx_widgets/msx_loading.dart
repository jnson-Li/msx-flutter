import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

class MSXLoading {
  MSXLoading._internal();
  static bool _canDismissByUser = true;

  /// 阻止触摸时使用透明遮罩，并保持 loading 到业务主动关闭。
  ///
  /// [showBackground] 为 true 时，在 Logo 动画下方叠加圆角底框（深浅色自适应），
  /// 用于深色表单页等背景下，避免描边动画与页面内容混在一起难以辨认。
  static show({
    String text = "",
    bool? dismissOnTap,
    bool blockTouches = false,
    bool showBackground = false,
  }) {
    final dismissOnTouch = blockTouches ? false : dismissOnTap;
    _canDismissByUser =
        dismissOnTouch ?? EasyLoading.instance.dismissOnTap ?? true;
    BackButtonInterceptor.add(interceptor);
    EasyLoading.show(
      status: text.isEmpty ? null : text,
      // 默认沿用全局无底框动画；仅在显式要求时替换为带底框的版本。
      indicator: showBackground ? const MSXLogoLoadingBox() : null,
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

  static dismiss({bool animation = true}) {
    _canDismissByUser = true;
    if (EasyLoading.isShow) {
      EasyLoading.dismiss(animation: animation);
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
