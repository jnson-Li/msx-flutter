import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_untils/msx_intercom_device_repository.dart';
import 'package:msx/msx_common/logger.dart';

/// 客服资料包含当前用户的参考信息与运行环境，不包含登录凭据或风控资料。
class MSXIntercomProfile {
  MSXIntercomProfile(
      {String? name,
      String? email,
      String? userId,
      String? accountId,
      Map<String, dynamic> attributes = const {}})
      : name = _value(name),
        email = _value(email),
        userId = _value(userId),
        accountId = _value(accountId),
        attributes = Map.unmodifiable({
          // 此入口只允许运行环境属性；业务参考资料由当前会话归属单独构造。
          for (final key in const [
            'app_platform',
            'app_version',
            'app_environment',
            'app_channel',
            'device_model',
            'os_version',
            'app_build_number'
          ])
            if (attributes[key] is String &&
                _value(attributes[key] as String) != null)
              key: _value(attributes[key] as String)!,
        });

  final String? name;
  final String? email;
  final String? userId;
  final String? accountId;
  final Map<String, dynamic> attributes;

  factory MSXIntercomProfile.current(MSXUserInfoModel? user) {
    final app = MSXAppInfoManager().appInfo;
    return MSXIntercomProfile(
        name: user?.nickName,
        email: user?.email,
        userId: user?.userId?.toString(),
        accountId: user?.accountId?.toString(),
        attributes: {
          'app_platform': Platform.isIOS ? 'ios' : 'android',
          if (_value(app?.versionName) != null)
            'app_version': app!.versionName!,
          if (_value(app?.envMode) != null) 'app_environment': app!.envMode!,
          if (_value(app?.appChannel) != null) 'app_channel': app!.appChannel!,
        });
  }

  MSXIntercomProfile anonymous() => MSXIntercomProfile(attributes: attributes);

  /// 仅使用平台默认资料字段；App 登录资料可用于 SDK 匿名会话，不改变登录主键。
  /// 未登录或资料属于另一账号时不更新身份字段，自定义属性不再提交。
  MSXIntercomProfile forSession(
      {required String? owner, required bool identified}) {
    if (owner == null || (userId != null && userId != owner)) {
      return MSXIntercomProfile();
    }
    return MSXIntercomProfile(name: name, email: email);
  }

  /// 设备采集有时限，失败保留已有环境资料；匿名与已识别会话共用安全设备字段。
  static Future<MSXIntercomProfile> loadCurrent(MSXUserInfoModel? user,
      {MSXIntercomDeviceRepository? devices,
      Duration timeout = const Duration(seconds: 2)}) async {
    final profile = MSXIntercomProfile.current(user);
    final configuredBuild = MSXAppInfoManager().appInfo?.versionCode;
    MSXIntercomDeviceInfo info;
    try {
      info = await (devices ?? MSXIntercomDeviceRepository.instance)
          .read(timeout: timeout);
    } catch (error) {
      logger.w('Intercom device collection failed: type=${error.runtimeType}');
      info = const MSXIntercomDeviceInfo();
    }
    return MSXIntercomProfile(
        name: profile.name,
        email: profile.email,
        userId: profile.userId,
        accountId: profile.accountId,
        attributes: {
          ...profile.attributes,
          if (info.model != null) 'device_model': info.model,
          if (info.osVersion != null) 'os_version': info.osVersion,
          if (_value(configuredBuild) != null || info.buildNumber != null)
            'app_build_number': _value(configuredBuild) ?? info.buildNumber,
        });
  }

  bool sameAs(MSXIntercomProfile? other) =>
      other != null &&
      name == other.name &&
      email == other.email &&
      mapEquals(attributes, other.attributes);

  static String? _value(String? value) =>
      value?.trim().isNotEmpty == true ? value!.trim() : null;
}
