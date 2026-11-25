import 'dart:io';
import 'package:google_api_availability/google_api_availability.dart';

/// Google服务检测工具类
class MSXGoogleServicesUtils {
  
  /// 检查设备是否支持Google服务
  /// 返回值：
  /// - true: 支持Google服务
  /// - false: 不支持Google服务
  static Future<bool> isGoogleServicesAvailable() async {
    final availability = await getGoogleServicesStatus();
    return availability == GooglePlayServicesAvailability.success;
  }

  /// 获取Google Play Services的详细状态
  /// 返回状态枚举值，可用于更详细的处理
  static Future<GooglePlayServicesAvailability?> getGoogleServicesStatus() async {
    try {
      if (!Platform.isAndroid) {
        return null;
      }

      const googlePlugin = GoogleApiAvailability.instance;
      return await googlePlugin.checkGooglePlayServicesAvailability();
    } catch (e) {
      return null;
    }
  }

  /// 检查Google Play Services状态并返回用户友好的描述
  static Future<String> getGoogleServicesStatusDescription() async {
    if (!Platform.isAndroid) {
      return 'iOS设备不需要Google Play Services';
    }

    final status = await getGoogleServicesStatus();
    
    switch (status) {
      case GooglePlayServicesAvailability.success:
        return 'Google Play Services可用';
      case GooglePlayServicesAvailability.serviceMissing:
        return 'Google Play Services未安装';
      case GooglePlayServicesAvailability.serviceVersionUpdateRequired:
        return 'Google Play Services需要更新';
      case GooglePlayServicesAvailability.serviceDisabled:
        return 'Google Play Services已禁用';
      case GooglePlayServicesAvailability.serviceInvalid:
        return 'Google Play Services无效';
      case null:
      default:
        return 'Google Play Services状态未知';
    }
  }

}
