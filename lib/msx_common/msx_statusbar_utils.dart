import 'dart:io';

import 'package:flutter/services.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';

class MSXStatusBarUtils {
  /// iOS: 状态栏内容为浅色（白字），适用于深色背景 / 夜间模式
  static Future<void> _setiOSStatusBarStyleLight() async {
    MSXHostAppRepository()
        .hostAppInfoApi
        .sendNotification(MSXNativeEventNames.StatusBarStyleEvent, {"isLight": "true"});
  }

  /// iOS: 状态栏内容为深色（黑字），适用于浅色背景 / 日间模式
  static Future<void> _setiOSStatusBarStyleDark() async {
    MSXHostAppRepository()
        .hostAppInfoApi
        .sendNotification(MSXNativeEventNames.StatusBarStyleEvent, {"isLight": "false"});
  }

  /// 按当前 App 主题恢复状态栏（页面退出时调用）
  static Future<void> setStatusBarStyleDefault() async {
    await syncWithThemeMode(MSXAppInfoManager().appInfo?.themeMode);
  }

  /// 按指定主题同步状态栏（全局主题切换入口请走 MSXHostAppRepository.syncNativeThemeAndStatusBar）
  static Future<void> syncWithThemeMode(String? themeMode) async {
    final isLight = themeMode != 'dark';
    if (Platform.isIOS) {
      // iOS 全局主题由 ThemeChangeEvent 驱动 MsxUI.theme + preferredStatusBarStyle
      MSXHostAppRepository().syncNativeThemeAndStatusBar(themeMode);
    } else {
      SystemChrome.setSystemUIOverlayStyle(
        SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: isLight ? Colors.white : Colors.black,
          systemNavigationBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
        ),
      );
    }
  }

  /// 页面需要浅色状态栏内容时调用（如沉浸式深色顶栏）；日间模式下才需覆盖
  static Future<void> setStatusBarStyleLight() async {
    final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    // 当前是深色模式，状态栏已经是白色字体了，直接return
    if (isDark) return;
    if (Platform.isIOS) {
      MSXStatusBarUtils._setiOSStatusBarStyleLight();
    } else {
      // 固定使用深色模式下的状态栏样式
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.black,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      );
    }
  }
}
