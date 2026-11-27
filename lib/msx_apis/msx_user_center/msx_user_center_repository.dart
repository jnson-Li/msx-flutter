import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';

import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXUserCenterRepository {
  static const Duration versionCacheTtl = Duration(minutes: 5);

  static MSXAppVersionModel? _cachedAppVersion;
  static String? _cachedLang;
  static String? _cachedVersionCode;
  static DateTime? _cachedAt;
  static Future<MSXAppVersionModel?>? _inFlightVersionRequest;

  static MSXAppVersionModel? getCachedAppVersion({DateTime? now}) {
    final cached = _cachedAppVersion;
    final cachedAt = _cachedAt;
    if (cached == null || cachedAt == null) return null;
    final lang = MSXAppInfoManager().languageIsEn() ? "en" : "cn";
    final versionCode = MSXAppInfoManager().appInfo?.versionCode;
    if (_cachedLang != lang || _cachedVersionCode != versionCode) return null;
    final currentTime = now ?? DateTime.now();
    if (currentTime.difference(cachedAt) >= versionCacheTtl) return null;
    return cached;
  }

  @visibleForTesting
  static void clearAppVersionCacheForTest() {
    _cachedAppVersion = null;
    _cachedLang = null;
    _cachedVersionCode = null;
    _cachedAt = null;
    _inFlightVersionRequest = null;
  }

  static bool get usesAppStoreVersionUpdates =>
      defaultTargetPlatform == TargetPlatform.iOS &&
      const String.fromEnvironment('MSX_PACKAGE_PURPOSE') == 'store';

  static bool get usesGooglePlayVersionUpdates =>
      defaultTargetPlatform == TargetPlatform.android &&
      (appFlavor == 'MSXProPlay' ||
          MSXAppInfoManager().appInfo?.appChannel == 'google-play');

  final String publicPath = '/ex/app/public';
  final String _jcUserPrivate = '/ex/user/private';

  /// 获取后台配置版本号
  String get _getAppVersion => '$publicPath/app-info/version';

  //获取用户vip等级feeRate
  String get _getUserVipInfo => '$_jcUserPrivate/userVip/info';
}

extension MSXUserCenterRequest on MSXUserCenterRepository {
  /// 获取后台配置版本号（默认命中 5 分钟内同语言/同构建号内存缓存，并合并并发请求）
  Future<MSXAppVersionModel?> getAppVersion({
    bool forceRefresh = false,
    DateTime? now,
    Future<dynamic> Function(String path, Map<String, dynamic> queryParameters)?
        requestGet,
  }) async {
    if (!forceRefresh) {
      final cached = MSXUserCenterRepository.getCachedAppVersion(now: now);
      if (cached != null) return cached;
    }

    final inFlight = MSXUserCenterRepository._inFlightVersionRequest;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchAppVersion(now: now, requestGet: requestGet);
    MSXUserCenterRepository._inFlightVersionRequest = future;
    try {
      return await future;
    } finally {
      if (identical(MSXUserCenterRepository._inFlightVersionRequest, future)) {
        MSXUserCenterRepository._inFlightVersionRequest = null;
      }
    }
  }

  Future<MSXAppVersionModel?> _fetchAppVersion({
    DateTime? now,
    Future<dynamic> Function(String path, Map<String, dynamic> queryParameters)?
        requestGet,
  }) async {
    Map<String, dynamic> parameters;
    final String lang = MSXAppInfoManager().languageIsEn() ? "en" : "cn";
    final String? versionCode = MSXAppInfoManager().appInfo?.versionCode;
    if (defaultTargetPlatform == TargetPlatform.android) {
      parameters = {
        "client": MSXUserCenterRepository.usesGooglePlayVersionUpdates
            ? "android-google-play"
            : "android",
        "lang": lang,
        "build": versionCode,
      };
    } else {
      parameters = {
        "client": defaultTargetPlatform == TargetPlatform.iOS
            ? "ios"
            : "ios-enterprise",
        "lang": lang,
        "build": versionCode,
      };
    }
    final result = requestGet != null
        ? await requestGet(_getAppVersion, parameters)
        : await MSXRequest().get(path: _getAppVersion, queryParameters: parameters);
    if (result == null) return null;
    final version = MSXAppVersionModel.fromMap(result);
    if (MSXUserCenterRepository.usesAppStoreVersionUpdates &&
        version.appStoreUpdateUri == null) {
      if (version.alertType == 0) {
        debugPrint('iOS Store 强更已跳过：商店产品页缺失或无效（目标 build ${version.build}）');
      }
      return null;
    }
    MSXUserCenterRepository._cachedAppVersion = version;
    MSXUserCenterRepository._cachedLang = lang;
    MSXUserCenterRepository._cachedVersionCode = versionCode;
    MSXUserCenterRepository._cachedAt = now ?? DateTime.now();
    return version;
  }

  ///获取用户vip等级feeRate
  Future<MSXUserVipInfoModel?> getUserVipInfo() async {
    return null;
    // if (!MSXUserInfoManager().isLogin()) {
    //   return null;
    // }
    // try {
    //   final resultJson = await MSXRequest().get(path: _getUserVipInfo);
    //   return resultJson == null ? null : MSXUserVipInfoModel.fromJson(resultJson);
    // } catch(err){
    //   return null;
    // }
  }
}
