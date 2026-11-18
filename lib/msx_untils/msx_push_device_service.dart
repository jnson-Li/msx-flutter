import 'dart:async';

import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:package_info_plus/package_info_plus.dart';

typedef PushRegisterCallback = Future<void> Function({
  required String registrationId,
  required String language,
  required String appVersion,
});

typedef PushUnregisterCallback = Future<void> Function({
  required String registrationId,
  Map<String, dynamic>? headers,
});

/// 管理 EngageLab 设备 registration_id 获取、注册更新（打环境/语言标签）与退出解绑。
class MSXPushDeviceService {
  MSXPushDeviceService({
    Future<String?> Function()? fetchRegistrationId,
    PushRegisterCallback? registerDevice,
    PushUnregisterCallback? unregisterDevice,
    String Function()? resolveLanguage,
    Future<String> Function()? resolveAppVersion,
    String? Function()? resolveUserId,
    Duration retryInterval = const Duration(seconds: 3),
    int maxRetries = 6,
  })  : _fetchRegistrationId =
            fetchRegistrationId ?? _defaultFetchRegistrationId,
        _registerDevice = registerDevice ?? _defaultRegisterDevice,
        _unregisterDevice = unregisterDevice ?? _defaultUnregisterDevice,
        _resolveLanguage = resolveLanguage ?? _defaultResolveLanguage,
        _resolveAppVersion = resolveAppVersion ?? _defaultResolveAppVersion,
        _resolveUserId = resolveUserId ?? _defaultResolveUserId,
        _retryInterval = retryInterval,
        _maxRetries = maxRetries;

  static const MethodChannel _channel = MethodChannel('msx/push');

  static final MSXPushDeviceService instance = MSXPushDeviceService();

  final Future<String?> Function() _fetchRegistrationId;
  final PushRegisterCallback _registerDevice;
  final PushUnregisterCallback _unregisterDevice;
  final String Function() _resolveLanguage;
  final Future<String> Function() _resolveAppVersion;
  final String? Function() _resolveUserId;
  final Duration _retryInterval;
  final int _maxRetries;

  String _cachedRegistrationId = '';
  String _lastBoundSignature = '';
  Future<String>? _inflightFetch;

  static Future<String?> _defaultFetchRegistrationId() async {
    try {
      return await _channel.invokeMethod<String>('getRegistrationId');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _defaultRegisterDevice({
    required String registrationId,
    required String language,
    required String appVersion,
  }) {
    return MSXHomeRepository().pushCodeRegister(
      registrationId: registrationId,
      language: language,
      appVersion: appVersion,
    );
  }

  static Future<void> _defaultUnregisterDevice({
    required String registrationId,
    Map<String, dynamic>? headers,
  }) {
    return MSXHomeRepository().pushCodeUnregister(
      registrationId: registrationId,
      headers: headers,
    );
  }

  static String _defaultResolveLanguage() =>
      MSXAppInfoManager().appInfo?.lang ?? 'en';

  static Future<String> _defaultResolveAppVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  static String? _defaultResolveUserId() =>
      MSXUserInfoCase().getUserInfoCase?.userId?.toString();

  /// 获取或轮询等待原生 EngageLab registrationId。
  Future<String> obtainRegistrationId() {
    if (_cachedRegistrationId.isNotEmpty) {
      return Future<String>.value(_cachedRegistrationId);
    }
    return _inflightFetch ??= _pollRegistrationId().whenComplete(() {
      _inflightFetch = null;
    });
  }

  Future<String> _pollRegistrationId() async {
    final attempts = _maxRetries < 1 ? 1 : _maxRetries;
    for (var i = 0; i < attempts; i++) {
      final regId = (await _fetchRegistrationId())?.trim() ?? '';
      if (regId.isNotEmpty) {
        _cachedRegistrationId = regId;
        return regId;
      }
      if (i + 1 < attempts && _retryInterval > Duration.zero) {
        await Future<void>.delayed(_retryInterval);
      }
    }
    return '';
  }

  /// 注册或同步设备（启动匿名绑定、登录关联用户、语言切换同步）。
  Future<bool> syncDevice({
    bool force = false,
    String? registrationIdOverride,
    String? languageOverride,
  }) async {
    try {
      if (registrationIdOverride != null &&
          registrationIdOverride.trim().isNotEmpty) {
        _cachedRegistrationId = registrationIdOverride.trim();
      }
      final regId = await obtainRegistrationId();
      if (regId.isEmpty) return false;

      final lang = (languageOverride != null && languageOverride.isNotEmpty)
          ? languageOverride
          : _resolveLanguage();
      final version = await _resolveAppVersion();
      final userId = _resolveUserId() ?? '';
      final signature = '$regId|$userId|$lang|$version';
      if (!force && signature == _lastBoundSignature) {
        return true;
      }

      await _registerDevice(
        registrationId: regId,
        language: lang,
        appVersion: version,
      );
      _lastBoundSignature = signature;
      return true;
    } catch (error) {
      logger.w('Push device register failed: type=${error.runtimeType}');
      return false;
    }
  }

  /// 退出登录时解绑当前设备的用户关联。
  Future<bool> unbindDevice({String? authorizationToken}) async {
    _lastBoundSignature = '';
    try {
      final regId = _cachedRegistrationId.isNotEmpty
          ? _cachedRegistrationId
          : ((await _fetchRegistrationId())?.trim() ?? '');
      if (regId.isEmpty) return false;
      _cachedRegistrationId = regId;
      final headers =
          (authorizationToken != null && authorizationToken.trim().isNotEmpty)
              ? <String, dynamic>{
                  'Authorization': authorizationToken.startsWith('Bearer ')
                      ? authorizationToken
                      : 'Bearer $authorizationToken',
                }
              : null;
      await _unregisterDevice(registrationId: regId, headers: headers);
      return true;
    } catch (error) {
      logger.w('Push device unregister failed: type=${error.runtimeType}');
      return false;
    }
  }
}
