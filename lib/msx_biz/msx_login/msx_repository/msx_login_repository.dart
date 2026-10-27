import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';

class MSXLoginRepository {
  MSXLoginRepository({MSXRequest? resetRequest}) : _resetRequest = resetRequest;
  final MSXRequest? _resetRequest;
  final String uaUaaPath = '/ex/uaa';

  /// 登录前置校验URL
  String get _loginByFaBeforeCheck =>
      '$uaUaaPath/authorize/v2/loginByFaBeforeCheck';

  ///子账户 登录前置校验URL
  String get _loginByFaBeforeCheckSubAccount =>
      '$uaUaaPath/authorize/sub-account/loginByFaBeforeCheck';

  ///通过2fa凭证登录
  String get _loginBy2Fa => '$uaUaaPath/authorize/loginBy2Fa';

  ///子账户 通过2fa凭证登录
  String get _loginBy2FaSubAccount =>
      '$uaUaaPath/authorize/sub-account/loginBy2Fa';

  ///登录密码重置
  String get _resetPasswd => '/ex/user/user/fa/item/resetPasswd';

  ///判断当前ip所属国家是否拦截注册
  String get _checkCountryIpIsIntercept =>
      '/ex/user/user/country/checkCountryIpIsIntercept';

  ///邀请码校验
  String get _checkRecommendCode => '/ex/user/user/checkRecommendCode';

  ///
  String get _regDisallowed => '/ex/user/reg-disallowed';

  ///注册
  String get _reg => '/ex/user/v2/reg';

  ///通过渠道号获取邀请code
  String get _getInviteByAdjustUrl =>
      "/ex/invite/public/adjust/user-bind/invite-code";

  ///获取三方授权绑定列表
  String get _getThirdAuthBindList => '/ex/user/user/third-auth/bind-list';

  ///绑定三方账户
  String get _bindThirdAuth => '/ex/user/user/third-auth/bind';

  ///解绑三方账户
  String get _unbindThirdAuth => '/ex/user/user/third-auth/unbind';

  ///检查三方账户是否存在
  String get _checkThirdAccount => '/ex/uaa/authorize/check-third-account';

  ///用户保存的登录过的用户信息，方便下次登录页面自动填充
  static const String _loginUserCache = 'loginUser-Cache';

  static const String _promptForLocalAuthCache = 'prompt_local_auth';

  ///登录前置校验
  Future<MSXFaAuthItemsModel?> loginByFaBeforeCheck({
    required bool isSubAccountLogin, //是否是子账户登录
    String? countryCode,
    String? userName,
    String? loginPwd,
    String? puzzleValidateString,
    MSXThirdAuthDTO? thirdAuthDTO, // 三方授权信息
  }) async {
    var dataMap = <String, dynamic>{};
    var headers = <String, String?>{};
    headers['client-device-name'] = MSXAppInfoManager().appInfo?.deviceName;
    if (loginPwd.isNotNullOrBlank) {
      var publicKey = await MSXSecurityCenterRepository().publicKey();
      if (publicKey == null) {
        return null;
      }

      final rsaPwd = loginPwd?.rsaEncryptBy(publicKey.publicKey ?? '');
      dataMap['loginPwd'] = rsaPwd;
      dataMap['passwdId'] = publicKey.passwdId;
      headers['client-device-id'] = MSXAppInfoManager()
          .appInfo
          ?.deviceId
          ?.rsaEncryptBy(publicKey.publicKey ?? '');
    }

    dataMap['puzzleValidateString'] = puzzleValidateString;
    dataMap['regChannel'] = 'vex';
    if (isSubAccountLogin) {
      dataMap['accountName'] = userName;
    } else {
      dataMap['countryCode'] = countryCode;
      dataMap['userName'] = userName;
      dataMap['version'] = '1.0';
    }

    // 如果提供了三方授权信息，添加到请求数据中
    if (thirdAuthDTO != null) {
      dataMap['thirdAuthDTO'] = thirdAuthDTO.toMap();
    }

    dataMap.removeWhere((key, value) => value == null);
    final resultJson = await MSXRequest().post(
        path: isSubAccountLogin
            ? _loginByFaBeforeCheckSubAccount
            : _loginByFaBeforeCheck,
        headers: headers,
        data: dataMap);
    return resultJson != null ? MSXFaAuthItemsModel.fromMap(resultJson) : null;
  }

  ///通过2fa凭证登录
  Future<MSXLoginBy2FaModel?> loginBy2Fa(
      {required bool isSubAccountLogin, String? faResultId}) async {
    final resultJson = await MSXRequest().get(
        path:
            '${isSubAccountLogin ? _loginBy2FaSubAccount : _loginBy2Fa}/$faResultId',
        headers: {'client-device-name': MSXAppInfoManager().appInfo?.deviceName});
    return resultJson != null ? MSXLoginBy2FaModel.fromMap(resultJson) : null;
  }

  ///登录密码重置
  Future<dynamic> resetLoginPwd({String? faResultId, String? loginPwd}) async {
    var publicKey = await MSXSecurityCenterRepository(request: _resetRequest).publicKey();
    if (publicKey == null) {
      return null;
    }
    final rsaPwd = loginPwd?.rsaEncryptBy(publicKey.publicKey ?? '');
    final resultJson = await (_resetRequest ?? MSXRequest()).put(path: _resetPasswd, data: {
      'faResultId': faResultId,
      'newLoginPwd': rsaPwd,
      'passwdId': publicKey.passwdId,
    });
    return resultJson;
  }

  ///判断当前ip所属国家是否拦截注册
  Future<MSXCheckCountryIpIsInterceptModel?> checkCountryIpIsIntercept(
      {String? userName}) async {
    final resultJson = await MSXRequest().get(
        path: _checkCountryIpIsIntercept,
        queryParameters: {'userName': userName});
    return resultJson != null
        ? MSXCheckCountryIpIsInterceptModel.fromMap(resultJson)
        : null;
  }

  ///通过Adjust获取校验邀请码
  Future<String?> getInviteCodeByAdjust({required String networkName}) async {
    Map<String, dynamic> parameters = {"networkName": networkName};
    final resultJson = await MSXRequest()
        .get(path: _getInviteByAdjustUrl, queryParameters: parameters);
    if (resultJson is String) {
      return resultJson;
    }
    return resultJson;
  }

  ///校验邀请码
  Future<bool?> checkRecommendCode({required String code}) async {
    final resultJson = await MSXRequest().get(path: '$_checkRecommendCode/$code');
    if (resultJson is bool) {
      return resultJson;
    }
    return resultJson;
  }

  ///
  Future<List<String>?> regDisallowed() async {
    final resultJson = await MSXRequest().get(path: _regDisallowed);
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXRegDisallowedModel.fromJson(e)).toList();
      var originList = [
        '@gmail.com',
        '@163.com',
        '@hotmail.com',
        '@outlook.com',
        '@qq.com',
        '@yahoo.com'
      ];
      var returnList = <String>[];
      for (var element in originList) {
        if (list.firstOrNullWhere((e) => e.keyword == element) == null) {
          returnList.add(element);
        }
      }
      return returnList;
    }
    return resultJson;
  }

  ///注册
  Future<MSXLoginBy2FaModel?> reg(
      {String? userName,
      String? dynamicCode,
      String? countryCode,
      String? recommendCode,
      String? loginPwd,
      String? mPuzzleValidateString,
      String? countryId,
      MSXThirdAuthDTO? thirdAuthDTO,
      String? channelTag,
      }) async {
    var publicKey = await MSXSecurityCenterRepository().publicKey();
    if (publicKey == null) {
      return null;
    }

    // 构建请求数据
    Map<String, dynamic> requestData = {
      'userName': userName,
      'dynamicCode': dynamicCode,
      'countryCode': countryCode,
      'recommendCode': recommendCode,
      // 'loginPwd': loginPwd?.rsaEncryptBy(publicKey.publicKey ?? ''),
      'mPuzzleValidateString': mPuzzleValidateString,
      // 'passwdId': publicKey.passwdId,
      'regChannel': 'vex',
      // 'jcCountryId': countryId
    };

    // 如果提供了三方授权信息，添加到请求数据中
    if (thirdAuthDTO != null) {
      requestData['thirdAuthDTO'] = thirdAuthDTO.toMap();
    }

    final resultJson = await MSXRequest().post(path: _reg, headers: {
      'client-device-id': MSXAppInfoManager()
          .appInfo
          ?.deviceId
          ?.rsaEncryptBy(publicKey.publicKey ?? ''),
      'client-device-name': MSXAppInfoManager().appInfo?.deviceName,
      if (channelTag != null && channelTag.isNotEmpty) 'channelTag': channelTag,
    }, data: requestData);

    return resultJson != null ? MSXLoginBy2FaModel.fromMap(resultJson) : null;
  }

  ///存储登录过的用户信息，方便填充登录页面
  void setLoginUserCache({required MSXLoginUserCache loginUserCache})  {

    String ss = '';
    try {
      ss = jsonEncode(loginUserCache);
    } catch (e) {
      logger.e("Login request failed: ${e.runtimeType}");
    }
    MSXMMKVUtil.setString(_loginUserCache, ss);
  }

  ///获取登录过的用户信息
  MSXLoginUserCache? getLoginUserCache()  {

    String? jsonData = MSXMMKVUtil.getString(_loginUserCache);

    MSXLoginUserCache? cache =
        jsonData != null ? MSXLoginUserCache.fromJson(jsonDecode(jsonData)) : null;
    return cache;
  }

  ///存储不再提示设置面容或者指纹或者图形
  void setPromptForLocalAuth({required bool select})  {

    MSXMMKVUtil.setBool(_promptForLocalAuthCache, select);
  }

  ///获取不再提示设置面容或者指纹或者图形
  bool getPromptForLocalAuth()  {

    bool jsonData = MSXMMKVUtil.getBool(_promptForLocalAuthCache) ?? false;
    return jsonData;
  }

  ///获取三方授权绑定列表
  Future<List<MSXThirdAuthBindItem>?> getThirdAuthBindList() async {
    final resultJson = await MSXRequest().get(path: _getThirdAuthBindList);
    if (resultJson is List) {
      return resultJson
          .map((item) => MSXThirdAuthBindItem.fromMap(item))
          .toList();
    }
    return null;
  }

  ///绑定三方账户
  Future<dynamic> bindThirdAuth({
    required String faResultId,
    required MSXThirdAuthDTO thirdAuthDTO,
  }) async {
    final resultJson = await MSXRequest().post(
      path: _bindThirdAuth,
      data: {
        'faResultId': faResultId,
        'thirdAuthDTO': thirdAuthDTO.toMap(),
      },
    );
    return resultJson;
  }

  ///解绑三方账户
  Future<dynamic> unbindThirdAuth({
    required int id,
    required String faResultId,
  }) async {
    final resultJson = await MSXRequest().put(
      path: _unbindThirdAuth,
      data: {
        'id': id,
        'faResultId': faResultId,
      },
    );
    return resultJson;
  }

  /// 检查三方账户是否存在
  Future<MSXCheckThirdAccountData?> checkThirdAccount({
required MSXThirdAuthDTO thirdAuthDTO,
  }) async {
    try {
      final resultJson = await MSXRequest().post(
        path: _checkThirdAccount,
        data: {
          'idToken': thirdAuthDTO.idToken,
          'authType': thirdAuthDTO.authType,
        },
      );
      
      if (resultJson != null) {
        final data = MSXCheckThirdAccountData.fromMap(resultJson);
        return data;
      }
      
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 关联三方账号
  Future<bool> connectAccount({
    required String email,
    String? password,
    String? countryCode,
  }) async {
    try {
      final data = {
        'email': email,
        if (password != null) 'password': password,
        if (countryCode != null) 'countryCode': countryCode,
      };
      
      final result = await MSXRequest().post(
        path: '/ex/uaa/authorize/connect-account',
        data: data,
      );
      
      return result != null;
    } catch (e) {
      return false;
    }
  }
}
