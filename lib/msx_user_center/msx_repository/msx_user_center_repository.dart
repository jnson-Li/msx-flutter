import 'dart:io';

import 'package:msx/msx_user_center/msx_widget/msx_security_center_tab_page.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_user_center/msx_model/msx_user_center_model.dart';

class MSXUserCenterRepository {
  final String uaapiUserUrl = '/ex/user/user/';

  Future<MSXReviewAvatarNickname?> reviewAvatarNickname() async {
    final resultJson = await MSXRequest()
        .get(path: "${uaapiUserUrl}sub-account/user-data-status");
    return resultJson == null
        ? null
        : MSXReviewAvatarNickname.fromJson(resultJson);
  }

  /// 退出登录
  Future<dynamic> doLoginOut() async {
    final resultJson =
        await MSXRequest().get(path: "/ex/uaa/authorize/token/revoke");
    return resultJson;
  }

  Future logoutClearData() async {



    MSXMMKVUtil.setBool(MSXMmkvKeyConstants.kLocalAuthOpenKey, false);
    MSXMMKVUtil.setString(MSXMmkvKeyConstants.kGesturePasswordValueKey,"");
    if(Platform.isAndroid){


      MSXMMKVUtil.setBool(MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey, false);
    }

  }

  /// 根据 accountId 获取头像昵称
  Future<MSXNickImgModel?> getNickImg({required String accountId}) async {
    final result = await MSXRequest().get(
        path: '${uaapiUserUrl}sub-account/nick-img',
        queryParameters: {'accountId': accountId});
    return result == null ? null : MSXNickImgModel.fromMap(result);
  }
}
