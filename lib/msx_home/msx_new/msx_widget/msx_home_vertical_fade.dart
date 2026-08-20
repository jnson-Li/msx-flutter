import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_theme_mode_controller.dart';

/// 顶部/底部 垂直方向渐变背景条
/// 白天：从 #FFFFFFFF 渐变到 #00FFFFFF
/// 黑夜：从 #FF151517 渐变到 #00151517
class MSXHomeVerticalFade extends StatelessWidget {
  final double height;
  final bool topToBottom;

  const MSXHomeVerticalFade({
    super.key,
    this.height = 16,
    this.topToBottom = true,
  });

  @override
  Widget build(BuildContext context) {
    final MSXThemeModeController themeController = Get.isRegistered<MSXThemeModeController>()
        ? Get.find<MSXThemeModeController>()
        : Get.put(MSXThemeModeController(), permanent: true);

    return Obx(() {
      final bool isDark = themeController.isDark.value;
      final Color start = isDark ? const Color(0xFF151517) : const Color(0xFFFFFFFF);
      final Color end = isDark ? const Color(0x00151517) : const Color(0x00FFFFFF);

      return Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: topToBottom ? Alignment.topCenter : Alignment.bottomCenter,
            end: topToBottom ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [start, end],
          ),
        ),
      );
    });
  }
}


