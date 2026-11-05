import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart'
    show MSXRealAuthInfoVO, MSXUserAuthInfoVo;
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/generated/jc_assets.dart' show MsximageAsset;

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// kyc 个人认证 相关错误类型
enum MSXPayKycPersonErrorType {
  authLevelLow, // 用户认证等级过低
  networkError, // 网络错误
  networkException, // 网络异常
  authFailed, // 认证失败
  noUserAuthInfoVo, // 没有用户认证信息
}

typedef MSXPayKycPersonCallback = void Function(
    bool success, MSXPayKycPersonErrorType? type, String? error);

class MSXPayKycPersonTool {
  final _repository = MSXIdentityVerificationRepository();
  MSXCountry? _userCountry;
  MSXPayKycPersonCallback? _callback;
  late BuildContext _context;

  /// 认证方式
  MSXIdentityVerificationAuthType? _authType;

  Future<bool> isKycCert(
      BuildContext context, MSXPayKycPersonCallback callback) async {
    _context = context;
    _callback = callback;
    int authLevel = MSXUserInfoManager().getUserInfo()?.authLevel ?? 0;
    if (authLevel == 0) {
      showBasicDialog(
        context: context,
        title: context.l10n().jc_reminder,
        content: context.l10n().otc_auth_tag_tips,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().jc_sure,
        positiveOnPressed: () {
          Navigator.of(context).pop();
          pushToVerification(context);
        },
      ); //
      _callback?.call(
          false, MSXPayKycPersonErrorType.authLevelLow, 'authLevel low');
      return false;
    } else {
      // 个人认证信息
      MSXLoading.show();
      MSXRealAuthInfoVO? value;
      try {
        value = await _repository.getRealAuthInfo();
      } catch (e) {
        MSXLoading.dismiss();
        _callback?.call(false, MSXPayKycPersonErrorType.networkException,
            'network exception');
        return false;
      }
      MSXLoading.dismiss();
      if (value == null) {
        _callback?.call(false, MSXPayKycPersonErrorType.networkError, 'no data');
        return false;
      }
      final userAuthInfoVo = value.userAuthInfoVo;
      _userCountry = value.country;
      if (userAuthInfoVo == null) {
        _callback?.call(false, MSXPayKycPersonErrorType.noUserAuthInfoVo,
            'not have user authInfoVo');
        pushToVerification(context);
        return false;
      }
      final status = userAuthInfoVo.advanceAuthStatus;

      switch (status) {
        case MSXUserAuthStatus.notSubmit:
          // 状态为未提交
          _completePersonIdentityVerificationAlert(context);
          return false;
        case MSXUserAuthStatus.inReview:
          // 状态为审核中
          _completePersonIdentityVerificationAlert(context);
          return false;
        case MSXUserAuthStatus.approved:
          // 状态为审核通过
          _callback?.call(true, null, null);
          return true;
        case MSXUserAuthStatus.unapprovedAndRetry:
          // 状态为审核不通过，可以重新提交
          // 状态为未提交
          _completePersonIdentityVerificationAlert(context);
          return false;
        case MSXUserAuthStatus.unapprovedAndEnd:
          _completePersonIdentityVerificationAlert(context);
          return false;
        default:
          _completePersonIdentityVerificationAlert(context);
          return false;
      }
    }
    return false;
  }

  void _completePersonIdentityVerificationAlert(BuildContext context) {
    showBasicDialog(
      iconWidget: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxJupayDialogWaring),
        width: 44,
        height: 44,
      ),
      title: context.l10n().info,
      content: context.l10n().auth_verification,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().confirm,
      positiveOnPressed: () {
        context.pop();
        MSXIdentityVerificationRouters.goIdentityVerificationMainPage(context);
      },
      context: context,
    );
  }

  Future<MSXUserAuthInfoVo?> getUserAuthInfo() async {
    try {
      final value = await _repository.getRealAuthInfo();
      final userAuthInfoVo = value?.userAuthInfoVo;
      return userAuthInfoVo;
    } catch (e) {
      return null;
    }
  }
}
