import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_api_availability/google_api_availability.dart';

import 'package:msx/msx_common/msx_string_extension.dart';

/// 通行密钥是否可用
Future<bool> passkeysEnable() async {
  // TODO: 本期先隐藏通行密钥
  return false;
  // try {
  //   if (Platform.isAndroid) {
  //     // 有谷歌服务 通行密钥可用
  //     const googlePlugin = GoogleApiAvailability.instance;
  //     final passkeyEnable =
  //         await googlePlugin.checkGooglePlayServicesAvailability();
  //     return passkeyEnable == GooglePlayServicesAvailability.success;
  //   } else if (Platform.isIOS) {
  //     // ios 16以上 通行密钥可用
  //     final iosInfo = await DeviceInfoPlugin().iosInfo;
  //     return compareVersions(iosInfo.systemVersion, '16.0.0') != -1;
  //   } else {
  //     return false;
  //   }
  // } catch (e) {
  //   return false;
  // }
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