import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';

class MSXIdentityVerificationRepository {
  final String jcUserPath = '/ex/user';
  final String kycPath = '/ex/user/user/kyc';
  final String exUserPath = '/ex/user/api/app/1_0_0';
  final String exOtcPath = '/ex/otc/api/app/1_0_0';
  final String walletPath = '/ex/spot/wallet';
  /// 上传地址证明
  static final String uploadAddressFile = '/ex/user/api/web/1_0_0/uploadFile';


  /// 认证信息
  String get _enterpriseAuthInfo => '$jcUserPath/private/enterpriseAuth/info';

  /// 企业认证结果
  String get _enterpriseApplyResult =>
      '$jcUserPath/private/enterpriseApply/result';

  /// 获取用户认证信息
  String get _getRealAuthInfo => '$kycPath/getRealAuthInfo';

  /// 实名认证--代替初高级认证，合为一个接口
  String get _humanAuth => '$kycPath/v2/human-auth';

  /// 根据国家获取用户认证方式
  String get _authType => '$kycPath/v2/auth-type';

  /// 认证前准备工作
  String get _authAccess => '$kycPath/v2/auth-access';

  /// 上传文件
  // String get _upLoadFile => '$exUserPath/uploadFile';
  String get _uploadFileUserCenter => '/ex/user/file/upload';

  /// 法币限额
  String get _kycLimit => '$exOtcPath/kyc-limit';

  /// 充提限额
  String get _withdrawLimits => '$walletPath/withdraw/limits';

  /// 上传地址认证
  static Future<String?> uploadFileAddress(String? file) async {
    if (file == null) {
      return null;
    }

    FormData formData =
    FormData.fromMap({"file": await MultipartFile.fromFile(file)});
    final resultJson =
    await MSXRequest().post(path: MSXIdentityVerificationRepository.uploadAddressFile, formData: formData, apiErrorHandler: (error) => true,);
    return resultJson[0];
  }

}

extension MSXIdentityVerificationRequest on MSXIdentityVerificationRepository {
  /// 认证信息
  Future<MSXEnterpriseAuthInfo?> enterpriseAuthInfo() async {
    return Future.value(null);
    // final result = await MSXRequest().get(path: _enterpriseAuthInfo);
    // return result != null ? MSXEnterpriseAuthInfo.fromJson(result) : null;
  }

  /// 企业认证结果
  Future<MSXEnterpriseApplyResult?> enterpriseApplyResult() async {
    final result = await MSXRequest().get(path: _enterpriseApplyResult);
    return result != null ? MSXEnterpriseApplyResult.fromJson(result) : null;
  }

  /// 获取用户认证信息
  Future<MSXRealAuthInfoVO?> getRealAuthInfo() async {
    final result = await MSXRequest().get(path: _getRealAuthInfo);
    return result != null ? MSXRealAuthInfoVO.fromJson(result) : null;
  }

  /// 实名认证--代替初高级认证，合为一个接口
  /// [apiErrorHandler] 自定义错误处理拦截器（例如用于拦截 2FA 凭据失效错误）
  Future humanAuth({
    required MSXKycAuthInfoDTO data,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final parameters = data.toJson();
    await MSXRequest().post(
      path: _humanAuth,
      data: parameters,
      apiErrorHandler: apiErrorHandler,
    );
    return;
  }

  /// 根据国家获取用户认证方式
  /// [countryId] 国家id
  Future<MSXKycTypeInfoVO?> authType({required int countryId}) async {
    final parameters = {'countryId': countryId};
    final result =
        await MSXRequest().get(path: _authType, queryParameters: parameters);
    return result != null ? MSXKycTypeInfoVO.fromJson(result) : null;
  }

  /// 认证前准备工作
  /// [countryId] 国家id
  /// [type] 认证方式 1-人工,2jumio(已经弃用),3-sumsub
  Future<MSXKycAccessInfoVO?> authAccess({
    required int countryId,
    required int type,
    bool? upgrade,
  }) async {
    final parameters = {
      if (upgrade != null) 'upgrade': upgrade,
      'countryId': countryId,
      'type': type
    };
    final result =
        await MSXRequest().get(path: _authAccess, queryParameters: parameters);
    return result != null ? MSXKycAccessInfoVO.fromJson(result) : null;
  }

  /// 上传文件
  /// [filePath] 文件路径
  /// [filename] 文件名称
  /// [onSendProgress] 上传进度
  Future<String?> upLoadFile({
    required String filePath,
    String? filename,
    ProgressCallback? onSendProgress,
  }) async {
    Map<String, dynamic> map = {};
    map['file'] = await MultipartFile.fromFile(filePath, filename: filename);

    final result = await MSXRequest().upload(
      path: _uploadFileUserCenter,
      formData: FormData.fromMap(map),
      queryParameters: {"type": "USER_KYC"},
      onSendProgress: onSendProgress,
    );
    if (result is List) {
      return result.map((element) => element.toString()).first;
    }
    return null;
  }



  /// 充提限额
  Future<List<MSXKycWithdrawLimitConfigModel>?> kycLimit() async {
    final otcLimitsResult = await MSXRequest().get(path: _kycLimit);
    final withdrawLimitsResult = await MSXRequest().get(path: _withdrawLimits);

    var otcLimits = <MSXWithdrawLimitConfigModel>[];
    if (otcLimitsResult is List) {
      otcLimits = otcLimitsResult
          .map((e) => MSXWithdrawLimitConfigModel.fromJson(e))
          .toList();
    }
    var withdrawLimits = <MSXWithdrawLimitConfigModel>[];
    if (withdrawLimitsResult is List) {
      withdrawLimits = withdrawLimitsResult
          .map((e) => MSXWithdrawLimitConfigModel.fromJson(e))
          .toList();
    }
    // 整合两个接口的数据
    var list = <MSXKycWithdrawLimitConfigModel>[];
    for (var fiatConfig in otcLimits) {
      if (fiatConfig.grade == null) continue;
      final model = MSXKycWithdrawLimitConfigModel(
        authLevel: fiatConfig.grade,
        fiatWithdrawalLimit: fiatConfig.limitAmount,
      );
      for (var currencyConfig in withdrawLimits) {
        if (currencyConfig.grade == fiatConfig.grade) {
          model.currencyWithdrawalLimit = currencyConfig.limitAmount;
        }
      }
      list.add(model);
    }
    return list;
  }
}
