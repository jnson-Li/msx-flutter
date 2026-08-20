import 'package:app_settings/app_settings.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 打开系统设置工具类
class MSXSystemSettingsUtil {
  ///打开应用详情设置页面
  static Future<bool> openAppDetailsSettings({
    bool showCallbackResult = false,
    Function(bool)? callback,
  }) async {
    try {

      await AppSettings.openAppSettings(type: AppSettingsType.settings);

      final result = true;
      if (callback != null) {
        callback(result);
      }

      if (showCallbackResult) {
      }

      return result;
    } catch (e) {

      final result = false;
      if (callback != null) {
        callback(result);
      }

      return result;
    }
  }


  /// 打开通知设置
  static Future<bool> openNotificationSettings() async {
    try {
      await AppSettings.openAppSettings(type: AppSettingsType.notification);
    } catch (e) {
      await AppSettings.openAppSettings();
    }
    return true;
  }

  /// 打开WIFI设置
  static Future<void> openWifiSettings() async {
    try {
      await AppSettings.openAppSettings(type: AppSettingsType.wifi);
    } catch (e) {
      await AppSettings.openAppSettings();
    }
  }

  /// 打开位置设置
  static Future<void> openLocationSettings() async {
    try {
      await AppSettings.openAppSettings(type: AppSettingsType.location);
    } catch (e) {
      await AppSettings.openAppSettings();
    }
  }
}