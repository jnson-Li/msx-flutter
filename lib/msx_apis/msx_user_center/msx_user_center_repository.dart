import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';

import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

class MSXUserCenterRepository {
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
    if (Platform.isAndroid) {
      parameters = {
        "client": MSXAppInfoManager().appInfo?.appChannel == "google-play" ? "android-google-play" : "android",
        "lang": lang,
        "build": MSXAppInfoManager().appInfo?.versionCode,
      };
    } else {
      parameters = {
        "client": MSXAppInfoManager().appInfo?.appChannel == "apple-store" ? "ios" : "ios-enterprise",
        "lang": lang,
        "build": MSXAppInfoManager().appInfo?.versionCode,
      };
    }
    final result = await MSXRequest().get(path: _getAppVersion, queryParameters: parameters);
    return result == null ? null : MSXAppVersionModel.fromMap(result);
  }

  ///获取用户vip等级feeRate
  Future<MSXUserVipInfoModel?> getUserVipInfo() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    try {
      final resultJson = await MSXRequest().get(path: _getUserVipInfo);
      return resultJson == null ? null : MSXUserVipInfoModel.fromJson(resultJson);
    } catch(err){
      return null;
    }
  }
}
