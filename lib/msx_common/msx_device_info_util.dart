import 'dart:async';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class MSXDeviceInfoUtil {
  /// 私有构造函数
  MSXDeviceInfoUtil._privateConstructor();

  /// 单例实例
  static final MSXDeviceInfoUtil _instance = MSXDeviceInfoUtil._privateConstructor();

  /// 工厂构造函数
  factory MSXDeviceInfoUtil() {
    return _instance;
  }

  /// 设备信息
  BaseDeviceInfo? deviceInfo;

  /// 设备制造商
  String? manufacturer;

  /// 是否已经调用过 initDeviceInfo 初始话函数
  bool hasInit = false;

  /// 初始化设备信息对象
  Future<void> initDeviceInfo() async {
    if (hasInit) {
      return;
    } else {
      hasInit = true;
    }

    try {
      deviceInfo = await DeviceInfoPlugin().deviceInfo.timeout(
        const Duration(seconds: 1)
      );
    } on TimeoutException {
      deviceInfo = null;
    }  catch (error) {
      deviceInfo = null;
    }
  }

  /// 获取设备制造商
  String getDeviceManufacturer() {
    if (manufacturer != null) {
      return manufacturer!;
    }

    String result = "Unknown";
    if (deviceInfo == null) {
      result = 'Unknown';
    }

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        AndroidDeviceInfo androidInfo = deviceInfo as AndroidDeviceInfo;
        result = androidInfo.manufacturer;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        result = 'Apple';
      } else {
        result = 'Unknown';
      }
    } catch (e) {
      result = 'Unknown';
    }

    manufacturer = result;
    return result;
  }
}
