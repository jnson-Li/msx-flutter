import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_idensic_mobile_sdk_plugin/flutter_idensic_mobile_sdk_plugin.dart';
import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart'
    show MSXKycAccessInfoVO, MSXRealAuthInfoVO;
import 'package:msx/generated/jc_assets.dart' show MsximageAsset;
import 'package:url_launcher/url_launcher.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// Sumsub 相关错误类型
enum MSXPayKycSumsubErrorType {
  authLevelLow, // 用户认证等级过低
  networkError, // 网络错误
  networkException, // 网络异常
  authFailed, // 认证失败
  sumsubError, // Sumsub 内部错误
  notSupportUserCity, // 不支持用户的国家城市
  noUserAuthInfoVo, // 没有用户认证信息
}

typedef JuPayKycSumsubCallback = void Function(
    bool success, MSXPayKycSumsubErrorType? type, String? error);

class MSXPayKycSumsubTool {
  final _repository = MSXIdentityVerificationRepository();
  MSXCountry? _userCountry;
  JuPayKycSumsubCallback? _callback;
  late BuildContext _context;

  /// 认证方式
  MSXIdentityVerificationAuthType? _authType;

  Future<void> isSumsubCert(BuildContext context, JuPayKycSumsubCallback callback) async {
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
      );
      _callback?.call(false, MSXPayKycSumsubErrorType.authLevelLow, 'authLevel low');
      return;
    } else {
      // 个人认证信息
      MSXLoading.show();
      MSXRealAuthInfoVO? value;
      try {
        value = await _repository.getRealAuthInfo();
      } catch (e) {
        MSXLoading.dismiss();
        _callback?.call(false, MSXPayKycSumsubErrorType.networkException, 'network exception');
        return;
      }
      MSXLoading.dismiss();
      if (value == null) {
        //network error
        _callback?.call(false, MSXPayKycSumsubErrorType.networkError, 'no data');
        return;
      }
      final userAuthInfoVo = value.userAuthInfoVo;
      _userCountry = value.country;
      if (userAuthInfoVo == null) {
        _callback?.call(
            false, MSXPayKycSumsubErrorType.noUserAuthInfoVo, 'not have user authInfoVo');
        pushToVerification(context);
        return;
      }

      if (_userCountry == null || _userCountry?.id == null) {
        try {
          String str = userAuthInfoVo.countryId ?? '';
          int id = int.parse(str);
          _userCountry =
              MSXCountry(id: id, name: userAuthInfoVo.countryName, code: userAuthInfoVo.countryCode);
        } catch (e) {
          _tipNotSupportUserCity(context);
          _callback?.call(
              false, MSXPayKycSumsubErrorType.notSupportUserCity, 'not support user city');
          return;
        }
      }

      if (userAuthInfoVo.type == 3) {
        _callback?.call(true, null, null);
        return;
      }
      if (userAuthInfoVo.upgradeSumsub == true) {
        _tipGoSumsub(context);
        // return _onUserVerification(context);
      } else {
        _tipNotSupportUserCity(context);
        _callback?.call(false, MSXPayKycSumsubErrorType.notSupportUserCity, 'not support user city');
        return;
      }
    }

    return;
  }

  void _tipNotSupportUserCity(BuildContext context) {
    showBasicDialog(
      iconWidget: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxJupayDialogWaring),
        width: 44,
        height: 44,
      ),
      title: context.l10n().msx_pay_country_city_not_supported,
      content: context.l10n().msx_pay_country_city_not_supported_usage,
      positiveText: context.l10n().jc_i_know,
      context: context,
    );
  }

  void _tipGoSumsub(BuildContext context) {
    showBasicDialog(
      title: context.l10n().msx_pay_sumsub_auth,
      content: context.l10n().msx_pay_go_sumsub_auth,
      positiveText: context.l10n().confirm,
      negativeText: context.l10n().cancel,
      positiveOnPressed: () {
        context.pop();
        _onUserVerification(context);
      },
      context: context,
    );
  }

// 去个人认证
  Future<bool> _onUserVerification(BuildContext context) async {
    final countryId = _userCountry?.id;
    if (countryId == null) {
      _tipNotSupportUserCity(context);
      _callback?.call(false, MSXPayKycSumsubErrorType.notSupportUserCity, 'city id is null');
      return false;
    }
    MSXLoading.show();
    // 获取认证方式
    try {
      final tmp = await _repository.authType(countryId: countryId);
      final type = tmp?.type ?? MSXKycType.manual;
      // 获取认证所需数据
      final value = await _repository.authAccess(countryId: countryId, type: 3, upgrade: true);
      MSXLoading.dismiss();
      return await _onLoadH5Verification(value);
    } catch (e) {
      MSXLoading.dismiss();
      _callback?.call(false, MSXPayKycSumsubErrorType.authFailed, 'auth failed');
      return false;
    }
  }

  Future<bool> _onLoadH5Verification(MSXKycAccessInfoVO? value) async {
    // sumsub认证
    Future<bool> sumsubVerify(String? token, String? countryNameAlph3) async {
      if (token == null || countryNameAlph3 == null) return false;
      return await _launchSDK(token, countryNameAlph3);
      // MSXEventsTrackUtil.track(MSXKYCEvent.kycStartClick.name, properties: {
      //   'kyc_type': _authType.toString(),
      //   'kyc_level': _authLevel.toString(),
      //   'page_name': 'account_info',
      // });
    }

    return sumsubVerify(value?.token, value?.countryNameAlph3);

    // 检查是否为重签包
    if (Platform.isIOS && MSXAppInfoManager().appInfo?.appChannel == "apple-enterprise") {
      // 重签包，直接打开H5
      final uri = Uri.parse(value?.verifyUrl ?? '');
      if (await canLaunchUrl(uri)) {
        pushToWebView(url: value?.verifyUrl ?? '');
      }
    } else {}
  }

  /// sumsub认证
  Future<bool> _launchSDK(String token, String countryNameAlph3) async {
    // From your backend get an access token for the applicant to be verified.
    // The token must be generated with `levelName` and `userId`,
    // where `levelName` is the name of a level configured in your dashboard.
    //
    // The sdk will work in the production or in the sandbox environment
    // depend on which one the `accessToken` has been generated on.
    //
    final String accessToken = token;

    // The access token has a limited lifespan and when it's expired, you must provide another one.
    // So be prepared to get a new token from your backend.
    onTokenExpiration() async {
      // call your backend to fetch a new access token
      final countryId = _userCountry?.id;
      if (countryId == null) return null;
      try {
        final result =
            await _repository.authAccess(countryId: countryId, type: MSXKycType.sumsub.value);
        return result?.token;
      } catch (e) {
        return null;
      }
    }

    onStatusChanged(SNSMobileSDKStatus newStatus, SNSMobileSDKStatus prevStatus) {
      // logger.d("The SDK status was changed: $prevStatus -> $newStatus");
    }

    final locale = Locale(mapToSumsubLang(MSXAppInfoManager().appInfo?.lang ?? 'en'));

    final snsMobileSDK = SNSMobileSDK.init(accessToken, onTokenExpiration)
        .withHandlers(
            // optional handlers
            onStatusChanged: onStatusChanged)
        .withApplicantConf({'country': countryNameAlph3})
        .withDebug((kDebugMode || kProfileMode)) // set debug mode if required
        .withLocale(locale) // optional, for cases when you need to override the system locale
        .withTheme(_sumsubTheme())
        .build();

    final SNSMobileSDKResult result = await snsMobileSDK.launch();
    if (result.success) {
      if (result.status == SNSMobileSDKStatus.Approved) {
        _callback?.call(true, null, null);
      } else {
        _handleTipSumsubStatus(result.status);
        _callback?.call(false, null, null);
      }
    } else {
      XCMToast.error(_context.l10n().msx_pay_sumsub_local_error);
      _callback?.call(false, MSXPayKycSumsubErrorType.sumsubError, result.errorMsg);
    }
    return result.status == SNSMobileSDKStatus.Approved;
  }

  Map<String, dynamic> _sumsubTheme() {
    return {
      'universal': {
        'colors': {
          'primaryButtonBackground': '#BCFF2F',
          'primaryButtonBackgroundDisabled': '#BCFF2F66',
          'primaryButtonBackgroundHighlighted': '#BCFF2F',
          'secondaryButtonContent': '#BCFF2F',
          'secondaryButtonContentDisabled': '#BCFF2F66',
          'secondaryButtonContentHighlighted': '#BCFF2F',
        },
      },
    };
  }

  void _handleTipSumsubStatus(SNSMobileSDKStatus status) {
    switch (status) {
      // case SNSMobileSDKStatus.Ready:
      //   XCMToast.warning(_context.l10n().jupay_sumsub_status_ready);
      //   break;
      // case SNSMobileSDKStatus.Initial:
      //   XCMToast.warning(_context.l10n().jupay_sumsub_status_initial);
      //   break;
      // case SNSMobileSDKStatus.Incomplete:
      //   XCMToast.warning(_context.l10n().jupay_sumsub_status_incomplete);
      //   break;
      // case SNSMobileSDKStatus.Pending:
      //   XCMToast.warning(_context.l10n().jupay_sumsub_status_pending);
      //   break;
      case SNSMobileSDKStatus.Failed:
        XCMToast.error(_context.l10n().msx_pay_sumsub_status_failed);
        break;
      case SNSMobileSDKStatus.FinallyRejected:
        XCMToast.warning(_context.l10n().msx_pay_sumsub_status_finallyRejected);
        break;
      case SNSMobileSDKStatus.TemporarilyDeclined:
        XCMToast.error(_context.l10n().msx_pay_sumsub_status_temporarilyDeclined);
        break;
      // case SNSMobileSDKStatus.ActionCompleted:
      //   XCMToast.warning(_context.l10n().jupay_sumsub_status_actionCompleted);
      //   break;
      default:
        break;
    }
  }
}
