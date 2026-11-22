import 'dart:io';
import 'package:dio/dio.dart';
import 'package:msx/msx_user_center/msx_model/msx_avatar_model.dart';


import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_user_center/msx_model/msx_user_center_model.dart';

class MSXUserCenterRepository {
  final String uaapiUserUrl = '/ex/user/user/';

  Future<MSXCopyTradeSysAvatarTagsConfig?> getSysAvatarTagsConfig() async {
    final result = await MSXRequest().get(path: '/ex/user/public/avatar/options');
    return result == null ? null : MSXCopyTradeSysAvatarTagsConfig.fromMap(result);
  }

  Future<String?> uploadFileUserCenter(String? file) async {
    if (file == null) return null;
    final formData = FormData.fromMap({'file': await MultipartFile.fromFile(file)});
    final result = await MSXRequest().post(
      path: '/ex/user/file/upload',
      formData: formData,
      apiErrorHandler: (_) => true,
    );
    return result[0];
  }

  Future<dynamic> setHeadImg({required String headImg}) => MSXRequest().post(
        path: '${uaapiUserUrl}sub-account/head-img',
        data: {'headImg': headImg},
      );

  Future<dynamic> setNickName({required String name}) => MSXRequest().put(
        path: '${uaapiUserUrl}sub-account/nick-name',
        data: {'nickName': name},
      );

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
    MSXMMKVUtil.setString(MSXMmkvKeyConstants.kGesturePasswordValueKey, "");
    if (Platform.isAndroid) {
      MSXMMKVUtil.setBool(MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey, false);
    } else if (Platform.isIOS) {
      MSXMMKVUtil.setBool(MSXMmkvKeyConstants.kIOSLocalAuthOpenKey, false);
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
