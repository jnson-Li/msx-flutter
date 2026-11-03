import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

/// 登录/注册使用的安全接口适配器。
/// 原 Repository 以 Dart extension 提供方法，不能被测试替身覆写；通过实例方法注入隔离网络。
class MSXAuthSecurityService {
  MSXAuthSecurityService() : _repository = MSXSecurityCenterRepository();
  final MSXSecurityCenterRepository _repository;

  Future<bool> getCheckPwd({required String userName, String? countryCode}) =>
      _repository.getCheckPwd(userName: userName, countryCode: countryCode);

  Future<MSXPasskeysPreCheckVO?> passkeysPreCheck(
          {required MSXPasskeysPreCheckDTO data}) =>
      _repository.passkeysPreCheck(data: data);

  Future<String?> getFaResult(
          {required String faBizType, required String faCheckId}) =>
      _repository.getFaResult(faBizType: faBizType, faCheckId: faCheckId);

  // doSendCode 原接口只返回完成状态，极验凭证须沿用调用方已验证的凭证。
  Future<void> doSendCode({required MSXSendCodeDTO data}) async {
    await _repository.doSendCode(data: data);
  }

  /// 首发与重发共用规则：有效 faCheckId 由后端缓存确定收件人；旧流程先做人机验证。
  /// 返回 false 表示取消/未通过，不发送验证码，也不启动倒计时。
  static bool hasValidCheckId(String? value) =>
      value != null &&
      value.trim().isNotEmpty &&
      value.trim().toLowerCase() != 'null';

  Future<bool> sendAuthenticationCode(
      {required MSXSendCodeDTO data,
      required MSXLoginChallengeService challenge,
      MSXLoginChallenge? preVerifiedChallenge,
      bool forceCaptcha = false,
      bool Function()? isActive}) async {
    if (isActive?.call() == false) return false;
    // 连续跳转首发优先复用有效 faCheckId 免二次滑动；
    // 当用户在 2FA 页手动点击“重新发送”（forceCaptcha=true）时，按安全用例要求强制拉起阿里云滑块验证。
    if (hasValidCheckId(data.faCheckId) && !forceCaptcha) {
      data.faCheckId = data.faCheckId!.trim();
      data.receiveAddress = null;
      data.countryCode = null;
      data.puzzleValidateString = null;
    } else if (hasValidCheckId(data.faCheckId) && forceCaptcha) {
      data.faCheckId = data.faCheckId!.trim();
      data.receiveAddress = null;
      data.countryCode = null;
      final result = preVerifiedChallenge ?? await challenge.verify();
      if (result == null || isActive?.call() == false) return false;
      MSXCaptchaCertificateTracker.instance.recordIssued(result.certificate);
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(result.certificate);
      data.puzzleValidateString = result.certificate;
    } else if (preVerifiedChallenge != null) {
      data.faCheckId = null;
      MSXCaptchaCertificateTracker.instance
          .recordIssued(preVerifiedChallenge.certificate);
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(preVerifiedChallenge.certificate);
      data.puzzleValidateString = preVerifiedChallenge.certificate;
    } else if (!forceCaptcha &&
        MSXCaptchaCertificateTracker.instance
            .consumeIfReusable(data.puzzleValidateString)) {
      data.faCheckId = null;
    } else {
      data.faCheckId = null;
      final result = await challenge.verify();
      if (result == null || isActive?.call() == false) return false;
      MSXCaptchaCertificateTracker.instance.recordIssued(result.certificate);
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(result.certificate);
      data.puzzleValidateString = result.certificate;
    }
    try {
      await doSendCode(data: data);
    } catch (error) {
      if (MSXCaptchaCertificateTracker.isCaptchaInvalidError(error)) {
        MSXCaptchaCertificateTracker.instance
            .invalidate(data.puzzleValidateString);
      }
      rethrow;
    }
    return isActive?.call() != false;
  }

  Future<MSXFaAuthItemsModel?> getResetFactors(
          {required String email, String? certificate}) =>
      _repository.getFaCheckItem(
          faBizType: MSXFaBizType.forgetPassword.value,
          userName: email,
          puzzleValidateString: certificate);

  Future<MSXLoginBy2FaModel?> createPassword(
          {required String password, String? setPwdId}) =>
      _repository.createPwd(loginPwd: password, setPwdId: setPwdId);

  Future<bool?> checkCode(
          {required String checkId,
          required String codeType,
          required String code,
          required int itemType}) =>
      _repository.checkSendCode(
          faCheckId: checkId,
          codeType: codeType,
          code: code,
          validateItemType: itemType);

  Future<String?> getResultV2(
          {required String business, required String checkId}) =>
      _repository.getFaResultV2(faBizType: business, faCheckId: checkId);
  // 创建密码后使用原有资料刷新及登录通知顺序，界面仅在有效会话建立后展示成功。
  Future<MSXUserInfoModel?> loadCreatedProfile(String? token) async {
    if (token == null || token.isEmpty) return null;
    MSXRequest().userInfo = MSXUserInfoModel(token: token);
    return MSXUserInfoManager().getUserInfoFromApi(token: token);
  }

  Future<void> publishCreatedProfile(MSXUserInfoModel user) async {
    eventBus.fire(MSXUserInfoUpdateEvent(accessToken: user.token));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    MSXLoginFaModel().clear();
    await MSXHostAppRepository().hostAppInfoApi.sendNotification(
        MSXNativeEventNames.LOGIN, {'token': user.token ?? ''});
  }
}
