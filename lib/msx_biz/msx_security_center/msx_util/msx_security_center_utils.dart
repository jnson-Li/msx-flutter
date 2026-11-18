import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_api_availability/google_api_availability.dart';

import 'package:msx/msx_common/logger.dart';

/// 通行密钥全局启用开关：当前阶段暂不启用通行密钥功能，隐藏登录与安全中心设置等相关入口。
const bool kEnablePasskeysFeature = false;

/// 登录和安全中心使用同一能力检测；当前 Android 实现依赖 Google 凭证提供程序。
Future<bool> passkeysEnable() async {
  // 当前暂不启用通行密钥功能，直接返回 false 以隐藏设置与登录引导入口
  if (!kEnablePasskeysFeature) {
    return false;
  }
  try {
    return await passkeysDeviceSupported();
  } catch (error) {
    logger.w('Passkey capability check failed: ${error.runtimeType}');
    return false;
  }
}

/// 实际设备能力，独立于入口开关；检测异常交由展示状态作为未知处理。
Future<bool> passkeysDeviceSupported() async {
  if (Platform.isAndroid) {
    final info = await DeviceInfoPlugin().androidInfo;
    return info.version.sdkInt >= 28 && await GoogleApiAvailability.instance
        .checkGooglePlayServicesAvailability() == GooglePlayServicesAvailability.success;
  }
  if (Platform.isIOS) {
    final info = await DeviceInfoPlugin().iosInfo;
    return (int.tryParse(info.systemVersion.split('.').first) ?? 0) >= 16;
  }
  return false;
}

/// 获取设备的deviceId
// Future<String?> getDeviceId() async {
//   DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
//   if (Platform.isAndroid) {
//     AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
//     return androidInfo.id;
//   }else if(Platform.isIOS){
//     IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
//     return iosInfo.identifierForVendor;
//   }else{
//     return '';
//   }
// }

// ///获取厂商名称，（ps:ios暂时返回系统版本）
// Future<String> getManufacturer() async {
//   DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
//   if (Platform.isAndroid) {
//     AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
//     return androidInfo.manufacturer;
//   }else if(Platform.isIOS){
//     IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
//     return iosInfo.systemVersion;
//   }else{
//     return '';
//   }
// }
//
// ///获取设备型号model
// Future<String> getModel() async {
//   DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
//   if (Platform.isAndroid) {
//     AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
//     return androidInfo.model;
//   }else if(Platform.isIOS){
//     IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
//     return iosInfo.model;
//   }else{
//     return '';
//   }
// }