import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_message_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_photo_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_video_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_address_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_main_v2_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_person_info_page.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';

class MSXIdentityVerificationRouters {
  // 实名认证主页
  static const identityVerificationMain = '/identity_verification_main';

  // 信息输入
  static const defaultVerificationMessage = '/default_verification_message';

  // 上传照片
  static const defaultVerificationPhoto = '/default_verification_photo';

  // 上传视频
  static const defaultVerificationVideo = '/default_verification_video';

  /// 实名认证成功-个人信息
  static const identityVerificationPersonInfo = '/identity_verification_person_info';

  /// 地址证明
  static const identityVerificationAddress = '/identity_verification_address';

  /// 前往实名认证主页
  static void goIdentityVerificationMainPage(BuildContext context) {
    final repository = MSXIdentityVerificationRepository();
    EasyLoading.show();
    repository.enterpriseAuthInfo().then((value) {
      EasyLoading.dismiss();
      if (value?.isEnterpriseAuth == true) {
        // 如果是企业认证直接跳转认证信息界面
        final path =
            '$identityVerificationMain?authType=${MSXIdentityVerificationAuthType.enterprise.value}';
        context.push(path);
      } else {
        EasyLoading.dismiss();
        final path =
            '$identityVerificationMain?authType=${MSXIdentityVerificationAuthType.personal.value}';
        context.push(path);
        //adjust kyc 认证
      }
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 前往实名认证信息输入
  static void goDefaultVerificationMessagePage(BuildContext context,
      {required int verifyCode,
      MSXCountry? country,
      String? kycLevel,
      String? kycType,
      String? faResultId}) {
    context.push(
        '$defaultVerificationMessage?verifyCode=$verifyCode&kycLevel=$kycLevel&kycType=$kycType&faResultId=${faResultId ?? ''}',
        extra: country);
  }

  /// 前往实名认证上传照片
  static void goDefaultVerificationPhotoPage(BuildContext context,
      {required String verifyCode,
      required String realName,
      required int cardType,
      required int countryId,
      required String countryCode,
      required String cardId,
      String? kycLevel,
      String? kycType,
      String? faResultId}) {
    context.push(
        '$defaultVerificationPhoto?verifyCode=$verifyCode&realName=$realName&cardType=$cardType&countryId=$countryId&countryCode=$countryCode&cardId=$cardId&kycLevel=$kycLevel&kycType=$kycType&faResultId=${faResultId ?? ''}');
  }

  /// 前往实名认证上传视频
  static Future<String?> goDefaultVerificationVideoPage(
    BuildContext context, {
    required String verifyCode,
    bool returnLocalFile = false,
  }) {
    return context.push(
        '$defaultVerificationVideo?verifyCode=$verifyCode&returnLocalFile=$returnLocalFile');
  }

  /// 前往地址证明
  static void goIdentityVerificationAddressPage(BuildContext context) {
    context.push(identityVerificationAddress);
  }

  static final routersList = [
    GoRoute(
      path: identityVerificationMain,
      builder: (context, state) {
        final authType = MSXIdentityVerificationAuthType.fromString(state.queryParams['authType']);
        MSXCountry? country;
        final extra = state.extra;
        if (extra is MSXCountry) {
          country = extra;
        }
        return MSXIdentityVerificationMainV2Page(country: country, authType: authType);
        // return MSXIdentityVerificationMainPage(country: country, authType: authType);
      },
    ),
    GoRoute(
      path: defaultVerificationMessage,
      builder: (context, state) {
        final verifyCode = state.queryParams['verifyCode'] ?? '';
        final kycLevel = state.queryParams['kycLevel'] ?? '';
        final kycType = state.queryParams['kycType'] ?? '';
        final faResultId = state.queryParams['faResultId'] ?? '';
        MSXCountry? country;
        final extra = state.extra;
        if (extra is MSXCountry) {
          country = extra;
        }
        return MSXDefaultVerificationMessagePage(
            verifyCode: verifyCode,
            country: country,
            kycLevel: kycLevel,
            kycType: kycType,
            faResultId: faResultId);
      },
    ),
    GoRoute(
      path: defaultVerificationPhoto,
      builder: (context, state) {
        final verifyCode = state.queryParams['verifyCode'] ?? '';
        final realName = state.queryParams['realName'] ?? '';
        final cardType = state.queryParams['cardType'] ?? '';
        final countryId = state.queryParams['countryId'] ?? '';
        final countryCode = state.queryParams['countryCode'] ?? '';
        final cardId = state.queryParams['cardId'] ?? '';
        final kycLevel = state.queryParams['kycLevel'] ?? '';
        final kycType = state.queryParams['kycType'] ?? '';
        final faResultId = state.queryParams['faResultId'] ?? '';

        return MSXDefaultVerificationPhotoPage(
          verifyCode: verifyCode,
          realName: realName,
          cardType: cardType,
          countryId: countryId,
          countryCode: countryCode,
          cardId: cardId,
          kycLevel: kycLevel,
          kycType: kycType,
          faResultId: faResultId,
        );
      },
    ),
    GoRoute(
      path: defaultVerificationVideo,
      builder: (context, state) {
        final verifyCode = state.queryParams['verifyCode'] ?? '';
        final returnLocalFile = state.queryParams['returnLocalFile'] == 'true';
        return MSXDefaultVerificationVideoPage(
          verifyCode: verifyCode,
          returnLocalFile: returnLocalFile,
        );
      },
    ),
    GoRoute(
      path: identityVerificationPersonInfo,
      builder: (context, state) {
        MSXUserAuthInfoVo userAuthInfo = state.extra as MSXUserAuthInfoVo;
        return MSXIdentityVerificationPersonInfoPage(userAuthInfo: userAuthInfo);
      },
    ),
    GoRoute(
      path: identityVerificationAddress,
      builder: (context, state) {
        return const MSXIdentityVerificationAddressPage();
      },
    ),
  ];
}
