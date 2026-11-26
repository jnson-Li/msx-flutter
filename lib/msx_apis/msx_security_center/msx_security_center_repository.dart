import 'package:msx/msx_extension/msx_nullable_string_ext.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

class MSXSecurityCenterRepository {
  // 当前 App 网关使用 /ex；请求可注入替身，用于验证找回密码的完整接口契约。
  MSXSecurityCenterRepository({MSXRequest? request})
      : uaUserPath = '/ex/user',
        uaUaaPath = '/ex/uaa',
        _injectedRequest = request;
  final String uaUserPath;
  final String uaUaaPath;
  final MSXRequest? _injectedRequest;
  MSXRequest get _request => _injectedRequest ?? MSXRequest();

  final String walletV4Path = '/ex/spot/wallet';

  /// 获取密码公钥
  String get _publicKey => '$uaUaaPath/authorize/passwd/publicKey';

  /// 发送短信/邮件验证码
  String get _doSendCode => '$uaUserPath/msg/doSendCode';

  /// 获取用户基本信息
  String get _getUserInfo => '$uaUserPath/user/getUserInfo';

  /// 用户的2fa配置项
  String get _userFa => '$uaUserPath/user/fa';

  /// 检查是否设置密码
  String get _checkPwd => '$uaUaaPath/authorize/check/set-pwd';

  /// 创建密码
  String get _createPwd => '$uaUserPath/user/fa/item/setPasswd';

  /// 获取谷歌密钥
  String get _getGoogleSecret => '$uaUserPath/user/getGoogleSecret';

  /// 获取可验证的安全验证项
  String get _getFaCheckItem => '$uaUserPath/user/fa/getFaCheckItem';

  /// 验证安全验证项
  String get _getFaResult => '$uaUserPath/user/fa/getFaResult';

  /// 校验验证码
  String get _checkSendCode => '$uaUserPath/user/fa/checkSendCode';

  /// 获取验证结果v2
  String get _getFaResultV2 => '$uaUserPath/user/fa/getFaResultV2';

  /// 绑定谷歌验证器
  String get _bindGoogleAuth => '$uaUserPath/user/fa/item/bindGoogleAuth';

  /// 解除绑定谷歌验证器
  String get _unBindGoogleAuth => '$uaUserPath/user/fa/item/unBindGoogleAuth';

  ///更改谷歌验证器
  String get _updateGoogleAuth => '$uaUserPath/user/fa/item/update-google-auth';

  /// 绑定谷歌验证器(子账号)
  String get _updateSubAccountGoogleAuth =>
      '$uaUserPath/user/sub-account/update-google';

  ///解绑绑定手机号
  String get _unBindMobile => '$uaUserPath/user/fa/item/unbind-mobile';

  /// 子账户绑定谷歌
  String get _subAccountBindGoogle =>
      '$uaUserPath/user/sub-account/bind/google';

  /// 子账户解绑谷歌
  String get _subAccountUnbindGoogle =>
      '$uaUserPath/user/sub-account/unbind/google';

  /// 绑定邮箱
  String get _bindEmail => '$uaUserPath/user/fa/item/bindEmail';

  /// 修改绑定邮箱
  String get _updateBindEmail => '$uaUserPath/user/fa/item/updateBindEmail';

  /// 绑定手机
  String get _bindMobile => '$uaUserPath/user/fa/item/bindMobile';

  /// 修改绑定手机
  String get _updateBindMobile => '$uaUserPath/user/fa/item/updateBindMobile';

  /// 修改登录密码
  String get _updatePasswd => '$uaUserPath/user/fa/item/updatePasswd';

  /// 获取kyc信息
  String get _getResetKycInfo => '$uaUserPath/user/fa/item/getResetKycInfo';

  /// 增加答题次数
  String get _addResetPageNum => '$uaUserPath/user/fa/item/addResetPageNum';

  /// 重置2fa
  String get _resetFaItem => '$uaUserPath/user/fa/item/resetFaItem';

  /// 获取用户安全等级
  String get _getSecurityLevel => '$uaUserPath/user/fa/item/getSecurityLevel';

  /// 验证重置中的新手机号,新邮箱
  String get _resetFaItemAuth => '$uaUserPath/user/fa/item/resetFaItemAuth';

  /// 登录前检测是否有通行密钥
  String get _passkeysPreCheck => '$uaUaaPath/authorize/passkey/pre-check';

  /// 使用通行密钥验证开始
  String get _passkeysAuthenticateBegin =>
      '$uaUaaPath/authorize/passkey/authenticate-begin';

  /// 使用通行密钥验证完成
  String get _passkeysAuthenticateFinish =>
      '$uaUaaPath/authorize/passkey/authenticate-finish';

  /// 注册通行密钥开始
  String get _passkeysRegistrationBegin =>
      '$uaUserPath/user/passkey/registration-begin';

  /// 注册通行密钥完成
  String get _passkeysRegistrationFinish =>
      '$uaUserPath/user/passkey/registration-finish';

  /// 通行密钥
  String get _passkeys => '$uaUserPath/user/passkey';

  /// 快捷提币状态
  String get _fastWithdrawStatus =>
      '$walletV4Path/withdraw/fast-withdraw-status';

  /// 关闭账号
  String get _closeAccount => '$uaUserPath/user/close';

  /// 上传图片
  String get _uploadFile => '$uaUserPath/user/fa/item/upload';

  ///用于加密uid的公钥
  String get _uidPubKey => '$uaUserPath/eventData/token';

  /// 设置防钓鱼码
  String get _setAntiFishingCode => '$uaUserPath/user/fa/item/setAntiFishingCode';

  /// 修改防钓鱼码
  String get _updateAntiFishingCode =>
      '$uaUserPath/user/fa/item/updateAntiFishingCode';
}

extension MSXSecurityCenterRequest on MSXSecurityCenterRepository {
  /// 获取密码公钥
  Future<MSXPublicKeyModel?> publicKey() async {
    final result = await _request.post(path: _publicKey);
    return result != null ? MSXPublicKeyModel.fromMap(result) : null;
  }

  ///获取加密uid的公钥，用于adjust加密uid
  Future<MSXUidPublicKeyModel?> getUidPublicKey() async {
    final result = await MSXRequest().get(path: _uidPubKey);
    return result != null ? MSXUidPublicKeyModel.fromMap(result) : null;
  }

  /// 发送短信/邮件验证码
  Future doSendCode({required MSXSendCodeDTO data}) async {
    ///区号不为空的时候拼接地址
    if (data.withdrawDto != null && data.withdrawDto?.countryCode != null) {
      data.withdrawDto?.address =
          "+${data.withdrawDto?.countryCode} ${data.withdrawDto?.address}";
      data.withdrawDto?.countryCode = null;
    }
    var parameters = data.toJson();
    parameters.removeWhere((key, value) => value == null);
    await _request.post(
        path: '$_doSendCode?codeType=${data.codeType}', data: parameters);
    return;
  }

  /// 获取用户基本信息
  Future<MSXUserInfoModel?> getUserInfo() async {
    final result = await _request.get(path: _getUserInfo);
    return result != null ? MSXUserInfoModel.fromJson(result) : null;
  }

  /// 获取用户的2fa配置项
  Future<List<MSXFaUserConfig>?> getUserFa() async {
    final result = await _request.get(path: _userFa);
    if (result is List) {
      return result.map((e) => MSXFaUserConfig.fromMap(e)).toList();
    }
    return null;
  }

  /// 检查是否设置过密码
  Future<bool> getCheckPwd(
      {required String userName, String? countryCode}) async {
    var queryParameters = {'countryCode': countryCode, 'userName': userName};
    queryParameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .get(path: _checkPwd, queryParameters: queryParameters);
    return result == 1;
  }

  /// 创建密码
  /// loginPwd 登录密码
  /// setPwdId 设置密码id,用于判断是否是注册完成之后30分钟之内去创建密码
  Future<MSXLoginBy2FaModel?> createPwd(
      {required String loginPwd, String? setPwdId}) async {
    var publicKey = await MSXSecurityCenterRepository().publicKey();
    if (publicKey == null) {
      return null;
    }
    final rsaPwd = loginPwd.rsaEncryptBy(publicKey.publicKey ?? '');
    var queryParameters = {
      'loginPwd': rsaPwd,
      'passwdId': publicKey.passwdId,
      'setPwdId': setPwdId
    };
    queryParameters.removeWhere((key, value) => value.isEmptyOrNull);
    var resultJson =
        await MSXRequest().put(path: _createPwd, data: queryParameters);
    return resultJson != null ? MSXLoginBy2FaModel.fromMap(resultJson) : null;
  }

  /// 用户的2fa配置项-禁用
  Future disableUserFa(
      {required String faResultId, required String type}) async {
    final parameters = {
      'faResultId': faResultId,
      'type': type,
    };
    await MSXRequest().delete(path: _userFa, data: parameters);
    return;
  }

  /// 用户的2fa配置项-开启
  Future enableUserFa(
      {required String faResultId, required String type}) async {
    final parameters = {
      'faResultId': faResultId,
      'type': type,
    };
    await MSXRequest().put(path: _userFa, data: parameters);
    return;
  }

  /// 获取谷歌密钥
  Future<String?> getGoogleSecret() async {
    final result = await MSXRequest().get(path: _getGoogleSecret);
    return result != null ? result['googleSecretKey'] : null;
  }

  /// 获取可验证的安全验证项
  Future<MSXFaAuthItemsModel?> getFaCheckItem(
      {required String faBizType,
      String? faCheckId,
      String? userName,
      String? puzzleValidateString}) async {
    var parameters = {
      'faBizType': faBizType,
      'faCheckId': faCheckId,
      'userName': userName,
      'puzzleValidateString': puzzleValidateString,
    };
    parameters.removeWhere((key, value) => value == null);
    final result =
        await _request.get(path: _getFaCheckItem, queryParameters: parameters);
    return result != null ? MSXFaAuthItemsModel.fromMap(result) : null;
  }

  /// 验证安全验证项
  Future<String?> getFaResult({
    required String faBizType,
    required String faCheckId,
    String? emailCode,
    String? googleCode,
    String? mobileCode,
  }) async {
    var parameters = {
      'faBizType': faBizType,
      'faCheckId': faCheckId,
      'emailCode': emailCode,
      'googleCode': googleCode,
      'mobileCode': mobileCode,
    };
    parameters.removeWhere((key, value) => value == null);
    final result =
        await MSXRequest().get(path: _getFaResult, queryParameters: parameters);
    return result != null ? result['faResultId'] : null;
  }

  /// 校验验证码
  Future<bool?> checkSendCode({
    required String faCheckId,
    required String codeType,
    required String code,
    required int validateItemType,
  }) async {
    final parameters = {
      'faCheckId': faCheckId,
      'codeType': codeType,
      'code': code,
      'validateItemType': validateItemType,
    };
    final result =
        await _request.get(path: _checkSendCode, queryParameters: parameters);
    if (result is bool) {
      return result;
    }
    return null;
  }

  /// 获取验证结果v2
  Future<String?> getFaResultV2({
    required String faBizType,
    required String faCheckId,
  }) async {
    final parameters = {'faBizType': faBizType, 'faCheckId': faCheckId};
    final result =
        await _request.get(path: _getFaResultV2, queryParameters: parameters);
    return result != null ? result['faResultId'] : null;
  }

  /// 绑定谷歌验证器
  Future bindGoogleAuth({
    required String faResultId,
    required String googleSecret,
    required String googleCode,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'googleSecret': googleSecret,
      'googleCode': googleCode,
    };
    final result = await MSXRequest().post(
      path: _bindGoogleAuth,
      data: parameters,
    );
    return;
  }

  /// 更改谷歌验证器
  Future updateGoogleAuth({
    required String faResultId,
    required String googleSecret,
    required String googleCode,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'googleSecret': googleSecret,
      'googleCode': googleCode,
    };
    await MSXRequest().post(path: _updateGoogleAuth, data: parameters);
    return;
  }

  /// 子账户更改谷歌
  Future subAccountUpdateGoogle({
    required String faResultId,
    required String googleSecret,
    required String googleCode,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'googleSecret': googleSecret,
      'googleCode': googleCode,
    };
    await MSXRequest()
        .post(path: _updateSubAccountGoogleAuth, data: parameters);
    return;
  }

  /// 解除绑定谷歌验证器
  Future unBindGoogleAuth({required String faResultId}) async {
    final parameters = {'faResultId': faResultId};
    await MSXRequest().post(path: _unBindGoogleAuth, data: parameters);
    return;
  }

  /// 解除绑定手机号
  Future unBindMobile({required String faResultId}) async {
    final parameters = {'faResultId': faResultId};
    await MSXRequest().post(path: _unBindMobile, data: parameters);
    return;
  }

  /// 子账户绑定谷歌
  Future subAccountBindGoogle({
    required String faResultId,
    required String googleSecret,
    required String googleCode,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'googleSecret': googleSecret,
      'googleCode': googleCode,
    };
    await MSXRequest().post(path: _subAccountBindGoogle, data: parameters);
    return;
  }

  /// 子账户解绑谷歌
  Future subAccountUnbindGoogle(
      {required String faResultId, required String googleCode}) async {
    final parameters = {'faResultId': faResultId, 'googleCode': googleCode};
    await MSXRequest().post(path: _subAccountUnbindGoogle, data: parameters);
    return;
  }

  /// 绑定邮箱
  Future bindEmail({
    required String faResultId,
    required String email,
    required String emailCode,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'email': email,
      'emailCode': emailCode,
    };
    await MSXRequest().post(path: _bindEmail, data: parameters);
    return;
  }

  /// 修改绑定邮箱
  Future updateBindEmail({
    required String faResultId,
    required String email,
    required String emailCode,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'email': email,
      'emailCode': emailCode,
    };
    await MSXRequest().post(path: _updateBindEmail, data: parameters);
    return;
  }

  /// 绑定手机
  Future bindMobile({
    required String faResultId,
    required String mobile,
    required String mobileCode,
    required String countryId,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'mobile': mobile,
      'mobileCode': mobileCode,
      'countryId': countryId,
    };
    await MSXRequest().post(path: _bindMobile, data: parameters);
    return;
  }

  /// 修改绑定手机
  Future updateBindMobile({
    required String faResultId,
    required String mobile,
    required String mobileCode,
    required String countryId,
  }) async {
    final parameters = {
      'faResultId': faResultId,
      'mobile': mobile,
      'mobileCode': mobileCode,
      'countryId': countryId,
    };
    await MSXRequest().post(path: _updateBindMobile, data: parameters);
    return;
  }

  /// 修改登录密码
  Future updatePasswd({
    required String faResultId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final key = await publicKey();
    final pubKey = key?.publicKey;
    final passwdId = key?.passwdId;
    if (pubKey != null && passwdId != null) {
      final newPwd = newPassword.rsaEncryptBy(pubKey);
      final oldPwd = oldPassword.rsaEncryptBy(pubKey);

      final parameters = {
        'faResultId': faResultId,
        'newPassword': newPwd,
        'oldPassword': oldPwd,
        'passwdId': passwdId,
      };
      await MSXRequest().post(path: _updatePasswd, data: parameters);
      return;
    }
    return;
  }

  /// 获取kyc信息
  Future<MSXUserAuthInfoVo?> getResetKycInfo({String? faResultId}) async {
    var parameters = {'faResultId': faResultId};
    parameters.removeWhere((key, value) => value == null);
    final result = await MSXRequest()
        .get(path: _getResetKycInfo, queryParameters: parameters)
        .onError((error, stackTrace) {
      logger.e('Security request failed: ${error.runtimeType}');
    });
    return result != null ? MSXUserAuthInfoVo.fromJson(result) : null;
  }

  /// 增加答题次数
  Future addResetPageNum({required String faResultId}) async {
    final parameters = {'faResultId': faResultId};
    await MSXRequest().post(
        path: _addResetPageNum,
        data: parameters,
        apiErrorHandler: (error) => true);
    return;
  }

  /// 重置2fa
  Future resetFaItem({
    String? faResultId,
    String? authImg,
    String? faBizType,
    String? faResetAuthId,
    List<Map<String, dynamic>>? faAnswerDTOS,
  }) async {
    var parameters = {
      'faResultId': faResultId,
      'authImg': authImg,
      'faBizType': faBizType,
      'faResetAuthId': faResetAuthId,
      'faAnswerDTOS': faAnswerDTOS,
    };
    parameters.removeWhere((key, value) => value == null);
    await MSXRequest().post(path: _resetFaItem, data: parameters);
    return;
  }

  /// 获取用户安全等级
  Future<MSXSecurityLevelModel?> getSecurityLevel(
      {required String faCheckId}) async {
    final parameters = {'faCheckId': faCheckId};
    final result = await MSXRequest()
        .get(path: _getSecurityLevel, queryParameters: parameters);
    return result == null ? null : MSXSecurityLevelModel.fromJson(result);
  }

  /// 验证重置中的新手机号,新邮箱
  Future<String?> resetFaItemAuth({
    required String faResultId,
    String? mobile,
    String? mobileCode,
    String? email,
    String? emailCode,
    String? faBizType,
    String? countryId,
  }) async {
    var parameters = {
      'faResultId': faResultId,
      'mobile': mobile,
      'mobileCode': mobileCode,
      'email': email,
      'emailCode': emailCode,
      'faBizType': faBizType,
      'countryId': countryId,
    };
    parameters.removeWhere((key, value) => value == null);
    final result =
        await MSXRequest().post(path: _resetFaItemAuth, data: parameters);
    return result == null ? null : result['faResetAuthId'];
  }

  /// 登录前检测是否有通行密钥
  Future<MSXPasskeysPreCheckVO?> passkeysPreCheck(
      {required MSXPasskeysPreCheckDTO data}) async {
    var publicKey = await MSXSecurityCenterRepository().publicKey();
    if (publicKey == null) {
      return null;
    }
    data.passwdId = publicKey.passwdId;
    var parameters = data.toJson();
    final result = await MSXRequest()
        .post(path: _passkeysPreCheck, data: parameters, headers: {
      'client-device-id': MSXAppInfoManager()
          .appInfo
          ?.deviceId
          ?.rsaEncryptBy(publicKey.publicKey ?? ''),
      'client-device-name': MSXAppInfoManager().appInfo?.deviceName
    });
    return result != null ? MSXPasskeysPreCheckVO.fromJson(result) : null;
  }

  /// 使用通行密钥验证开始
  Future<MSXPasskeysAuthorizeBeginVO?> passkeysAuthenticateBegin(
      {required MSXPasskeysAuthorizeBeginDTO data}) async {
    var parameters = data.toJson();
    final result = await MSXRequest()
        .post(path: _passkeysAuthenticateBegin, data: parameters);
    return result != null ? MSXPasskeysAuthorizeBeginVO.fromJson(result) : null;
  }

  /// 使用通行密钥验证完成
  Future<MSXPasskeysAuthorizeFinishVO?> passkeysAuthenticateFinish(
      {required MSXPasskeysAuthorizeFinishDTO data}) async {
    var parameters = data.toJson();
    final result = await MSXRequest()
        .post(path: _passkeysAuthenticateFinish, data: parameters);
    return result != null
        ? MSXPasskeysAuthorizeFinishVO.fromJson(result)
        : null;
  }

  /// 注册通行密钥开始
  Future<MSXPasskeysRegistrationBeginVO?> passkeysRegistrationBegin() async {
    final result = await MSXRequest().post(path: _passkeysRegistrationBegin);
    return result != null
        ? MSXPasskeysRegistrationBeginVO.fromJson(result)
        : null;
  }

  /// 注册通行密钥完成
  Future<MSXPasskeysRegistrationFinishVO?> passkeysRegistrationFinish(
      {required MSXPasskeysRegistrationFinishDTO data}) async {
    var parameters = data.toJson();
    final result = await MSXRequest()
        .post(path: _passkeysRegistrationFinish, data: parameters);
    return result != null
        ? MSXPasskeysRegistrationFinishVO.fromJson(result)
        : null;
  }

  /// 获取通行密钥
  Future<List<MSXPasskeysVO>?> getPasskeys() async {
    final result = await MSXRequest().get(path: _passkeys);
    if (result is List) {
      return result.map((e) => MSXPasskeysVO.fromJson(e)).toList();
    }
    return null;
  }

  /// 重命名通行密钥
  Future renamePasskeys({required int id, required String displayName}) async {
    final parameters = {'id': id, 'displayName': displayName};
    await MSXRequest().put(path: _passkeys, queryParameters: parameters);
    return;
  }

  /// 删除通行密钥
  Future deletePasskeys({required int id}) async {
    final parameters = {'id': id};
    await MSXRequest().delete(path: _passkeys, queryParameters: parameters);
    return;
  }

  /// 获取快捷提币状态
  Future<bool> getFastWithdrawStatus() async {
    final result = await MSXRequest().get(path: _fastWithdrawStatus);
    return result == 1;
  }

  /// 修改快捷提币状态
  Future fastWithdrawChangeStatus(
      {required String faResultId, required String fastWithdrawStatus}) async {
    final parameters = {
      'faResultId': faResultId,
      'fastWithdrawStatus': fastWithdrawStatus,
    };
    await MSXRequest().post(path: _fastWithdrawStatus, data: parameters);
    return;
  }

  /// 关闭账号
  Future closeAccount({required String faResultId}) async {
    final parameters = {'faResultId': faResultId};
    await MSXRequest().delete(path: _closeAccount, queryParameters: parameters);
    return;
  }

  /// 上传文件
  /// [filePath] 文件路径
  /// [filename] 文件名称
  /// [onSendProgress] 上传进度
  Future<String?> uploadFile({
    required String faCheckId,
    required String filePath,
    String? filename,
    ProgressCallback? onSendProgress,
  }) async {
    Map<String, dynamic> map = {};
    map['file'] = await MultipartFile.fromFile(filePath, filename: filename);

    final result = await MSXRequest().upload(
      path: '$_uploadFile?faCheckId=$faCheckId',
      formData: FormData.fromMap(map),
      onSendProgress: onSendProgress,
    );
    return result['absolutePath'];
  }

  /// 设置防钓鱼码
  Future<void> setAntiFishingCode({
    required String antiFishingCode,
    required String faCheckId,
    required String faResultId,
  }) async {
    final parameters = {
      'antiFishingCode': antiFishingCode,
      'faCheckId': faCheckId,
      'faResultId': faResultId,
    };
    await _request.post(path: _setAntiFishingCode, data: parameters);
  }

  /// 修改防钓鱼码
  Future<void> updateAntiFishingCode({
    required String antiFishingCode,
    required String faCheckId,
    required String faResultId,
  }) async {
    final parameters = {
      'antiFishingCode': antiFishingCode,
      'faCheckId': faCheckId,
      'faResultId': faResultId,
    };
    await _request.post(path: _updateAntiFishingCode, data: parameters);
  }
}
