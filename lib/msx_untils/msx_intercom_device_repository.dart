import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:msx/msx_common/logger.dart';

/// 仅采集兼容性排查信息，不读取设备名称、唯一 ID 或广告标识。
class MSXIntercomDeviceInfo {
  const MSXIntercomDeviceInfo({this.model, this.osVersion, this.buildNumber});
  final String? model;
  final String? osVersion;
  final String? buildNumber;

  bool get complete => [model, osVersion, buildNumber]
      .every((value) => value?.trim().isNotEmpty == true);
}

class MSXIntercomDeviceRepository {
  MSXIntercomDeviceRepository(
      {Future<MSXIntercomDeviceInfo> Function()? loader})
      : _loader = loader ?? _loadNative;
  final Future<MSXIntercomDeviceInfo> Function() _loader;
  Future<MSXIntercomDeviceInfo>? _pending;
  static final instance = MSXIntercomDeviceRepository();

  /// 同时打开合并采集，完整结果缓存；缺失或失败下次重试，不影响客服打开。
  Future<MSXIntercomDeviceInfo> read(
      {Duration timeout = const Duration(seconds: 2)}) {
    if (_pending != null) return _pending!;
    late final Future<MSXIntercomDeviceInfo> request;
    request = _loader().timeout(timeout).then((info) {
      if (!info.complete && identical(_pending, request)) _pending = null;
      return info;
    }).catchError((Object error) {
      if (identical(_pending, request)) _pending = null;
      logger.w(
          'Intercom device information unavailable: type=${error.runtimeType}');
      return const MSXIntercomDeviceInfo();
    });
    _pending = request;
    return request;
  }

  static Future<MSXIntercomDeviceInfo> _loadNative() async {
    String? model;
    String? osVersion;
    String? buildNumber;
    // iOS 使用硬件型号而非可包含姓名的设备名称；Android 使用型号与系统版本。
    try {
      final plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await plugin.androidInfo;
        model = info.model;
        osVersion = info.version.release;
      } else if (Platform.isIOS) {
        final info = await plugin.iosInfo;
        model = info.utsname.machine;
        osVersion = info.systemVersion;
      }
    } catch (error) {
      logger.w(
          'Intercom device information unavailable: type=${error.runtimeType}');
    }
    try {
      buildNumber = (await PackageInfo.fromPlatform()).buildNumber;
    } catch (error) {
      logger.w(
          'Intercom build information unavailable: type=${error.runtimeType}');
    }
    return MSXIntercomDeviceInfo(
        model: model, osVersion: osVersion, buildNumber: buildNumber);
  }
}
