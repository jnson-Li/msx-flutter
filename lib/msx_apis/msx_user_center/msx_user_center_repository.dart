import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';

import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXUserCenterRepository {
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
  /// 获取后台配置版本号
  Future<MSXAppVersionModel?> getAppVersion() async {
    Map<String, dynamic> parameters;
    String lang = MSXAppInfoManager().languageIsEn() ? "en" : "cn";
    if (defaultTargetPlatform == TargetPlatform.android) {
      parameters = {
        "client": MSXUserCenterRepository.usesGooglePlayVersionUpdates
            ? "android-google-play"
            : "android",
        "lang": lang,
        "build": MSXAppInfoManager().appInfo?.versionCode,
      };
    } else {
      parameters = {
        "client": defaultTargetPlatform == TargetPlatform.iOS
            ? "ios"
            : "ios-enterprise",
        "lang": lang,
        "build": MSXAppInfoManager().appInfo?.versionCode,
      };
    }
    final result = await MSXRequest().get(path: _getAppVersion, queryParameters: parameters);
    if (result == null) return null;
    final version = MSXAppVersionModel.fromMap(result);
    if (MSXUserCenterRepository.usesAppStoreVersionUpdates &&
        version.appStoreUpdateUri == null) {
      if (version.alertType == 0) {
        debugPrint('iOS Store 强更已跳过：商店产品页缺失或无效（目标 build ${version.build}）');
      }
      return null;
    }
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
