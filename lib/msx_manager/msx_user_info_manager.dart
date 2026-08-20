import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:webview_flutter/webview_flutter.dart';

import 'package:msx/msx_apis/msx_config/msx_current_user_api_city_code_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_user_ip_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_service/msx_user_info_service.dart';

class MSXUserInfoManager extends MSXIUserInfoService {
  final String _userInfoCacheName = 'jc-userinfo';

  @override
  MSXUserInfoModel? getUserInfo() {
    return MSXUserInfoCase().getUserInfoCase;
  }

  @override
  bool isLogin() {
    return MSXUserInfoCase().getUserInfoCase?.token?.isNotEmpty == true;
  }

  bool isSubAccount() {
    return MSXUserInfoCase().getUserInfoCase?.userAccountLevel == 2;
  }

  /// 是否是沙盒账户
  bool get isSandBoxAccount {
    return MSXUserInfoCase().getUserInfoCase?.isSandBoxAccount ?? false;
  }

  bool isMasterAccount() {
    return MSXUserInfoCase().getUserInfoCase?.userAccountLevel == 1;
  }

  @override
  Future clearUserInfo() async {
    MSXMMKVUtil.setString(_userInfoCacheName, '');
    updateUserInfo(userInfo: null);
    MSXCurrentUserApiCityCodeRepository().refresh();//切换账号，清除下缓存的cityCode
    final cookieManager = WebViewCookieManager();
    cookieManager.clearCookies();
    FirebaseCrashlytics.instance.setUserIdentifier('');
    try {
      WebStorageManager webStorageManager = WebStorageManager.instance();
      if (Platform.isAndroid) {
        // if current platform is Android, delete all data.
        await webStorageManager.deleteAllData();
      } else if (Platform.isIOS) {
        // if current platform is iOS or macOS, delete all data for "flutter.dev".
        var records = await webStorageManager.fetchDataRecords(dataTypes: WebsiteDataType.values);
        var recordsToDelete = <WebsiteDataRecord>[];
        for (var record in records) {
          if (record.displayName == 'flutter.dev') {
            recordsToDelete.add(record);
          }
        }
        await webStorageManager.removeDataFor(
            dataTypes: WebsiteDataType.values, dataRecords: recordsToDelete);
      }
    } catch (e, s) {
      logger.e("WebStorageManager deleteAllData error: $e\n$s");
    }
  }

  @override
  void updateUserInfo({MSXUserInfoModel? userInfo}) {
    MSXUserInfoCase().setUserInfoCase = userInfo;
  }

  String? get userId => getUserInfo()?.userId?.toString();

  @override
  Future<MSXUserInfoModel?> getUserInfoFromApi({String? token}) async {
    var accessToken = token;
    if (accessToken.isNullOrEmpty == true) {
      MSXUserInfoModel? cacheUserInfo = await MSXUserInfoManager().getUserInfoCache();
      accessToken = cacheUserInfo?.token;
    }
    if (accessToken != null) {
      MSXRequest().userInfo = MSXUserInfoModel(token: accessToken);
    }
    final resultJson = await MSXRequest()
        .get(path: "/ex/user/user/getUserInfo", headers: {'Authorization': 'Bearer $accessToken'});
    //登录成功去请求adjust 接口
    MSXHomeRepository().setAdjustParams();
    //设置
    MSXUserIpConfigRepository().setCityCode();
    if (resultJson == null) {
      return null;
    } else {
      var model = MSXUserInfoModel.fromJson(resultJson);
      if (model.token.isNullOrEmpty) {
        model.token = accessToken;
      }
      MSXRequest().userInfo = model;
      saveUserInfoCache(userInfo: model);
      updateUserInfo(userInfo: model);
      MSXUserInfoCase().setUserAccessToken = accessToken;
      FirebaseCrashlytics.instance.setUserIdentifier(model.getUID()?.toString() ?? '');
      return model;
    }
  }

  @override
  void saveUserInfoCache({required MSXUserInfoModel userInfo}) {
    String user = '';
    try {
      user = jsonEncode(userInfo.toJson());
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString(_userInfoCacheName, user);
  }

  @override
  MSXUserInfoModel? getUserInfoCache() {
    String? jsonData = MSXMMKVUtil.getString(_userInfoCacheName);
    if (jsonData.isNotNullOrEmpty) {
      return MSXUserInfoModel.fromJson(jsonDecode(jsonData!));
    } else {
      return null;
    }
  }
}
