import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_help_sheet.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_text_link.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'dart:async';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_terms.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';

import 'package:adjust_sdk/adjust.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/firebase/firebase_analytics.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_2fa/msx_enum/msx_security_authentication_enum.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_params.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';

class MSXRegisterInputVCodePage extends StatefulWidget {
  final MSXLoginRepository? loginRepository;
  final MSXAuthSecurityService? securityService;
  final MSXLoginChallengeService? challengeService;

  /// 注册类型
  final MSXLoginType? registerType;

  /// 注册账号
  final String? registerName;

  /// 注册国家
  final String? countryCode;

  ///极验信息
  final String? puzzleValidateString;

  ///推荐码
  final String? recommendCode;

  ///城市id
  final String? countryId;

  ///注册密码
  final String? loginPwd;

  const MSXRegisterInputVCodePage(
      {super.key,
      this.loginRepository,
      this.securityService,
      this.challengeService,
      this.registerType,
      this.registerName,
      this.countryCode,
      this.puzzleValidateString,
      this.loginPwd,
      this.countryId,
      this.recommendCode});

  @override
  State<MSXRegisterInputVCodePage> createState() => MSX_RegisterInputVCodePage();
}

class MSX_RegisterInputVCodePage extends State<MSXRegisterInputVCodePage> {
  MSXSendCodeStatus _status = MSXSendCodeStatus.ready;

  Timer? _timer;
  int _countdown = 60;

  int msgType = MSXSecurityMsgType.sms.value;

  ///是否显示未收到邮件
  bool showNotReception = false;

  late final _loginRepository = widget.loginRepository ?? MSXLoginRepository();
  late final _challenge = widget.challengeService ?? MSXLoginChallengeService();
  late final _securityService = widget.securityService ?? MSXAuthSecurityService();
  String? _codeError;
  bool _submitting = false;
  bool _registrationAccepted = false;
  MSXLoginBy2FaModel? _registrationResult;
  bool _profileFailed = false;
  bool _loadingProfile = false;
  bool _sending = false;

  String? _puzzleValidateString;
  bool _captchaRefreshRequired = false;

  String adjustOrgin = '';

  @override
  Widget build(BuildContext context) => _getPage();

  Widget _getPage() {
    String codetitle;
    switch (_status) {
      case MSXSendCodeStatus.ready:
        codetitle = context.l10n().send_code;
        break;
      case MSXSendCodeStatus.countdown:
        codetitle = context.l10n().auth_code_remaining.format(['$_countdown']);
        break;
      case MSXSendCodeStatus.retry:
        codetitle = context.l10n().resend;
        break;
    }
    // 验证码区域沿用六位输入组件；输入完成后明确点击下一步再注册，防止误提交。
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(top: false, child: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.l10n().auth_email_code_title,
                style: context.cvColors().textFirst.s28W600),
            const SizedBox(height: 10),
            MSXAuthEmailNotice(account: widget.registerName?.faSecuredAccount ?? ''),
            const SizedBox(height: 40),
            MSXAuthCodeForm(submitKey: const ValueKey('register-code-submit'),
              submitLabel: context.l10n().continue_txt,
              enabled: !_submitting && !_registrationAccepted && !_sending,
              errorText: _codeError, onSubmit: inputCompleted,
              onChanged: (_) { if (_codeError != null) setState(() => _codeError = null); },
              resendText: codetitle, showHelp: false,
              onResend: _status == MSXSendCodeStatus.countdown ? null : _onSendCode),
            if (_profileFailed) Padding(padding: const EdgeInsets.only(top: 16),
              child: msxAuthButton(context, context.l10n().auth_retry,
                key: const ValueKey('register-profile-retry'), onTap: () =>
                  _getUserInfoFromApi(model: _registrationResult, userName: widget.registerName))),
            // 帮助与更换邮箱操作区域：按上下文左侧对齐；请求中及注册已成功时禁用，避免丢失已消费的注册结果。
            Padding(padding: const EdgeInsets.only(top: 12), child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                alignment: WrapAlignment.start, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12,
                children: [
                  MSXAuthTextLink(context.l10n().auth_code_not_received,
                    key: const ValueKey('register-email-help'), underlined: false, color: context.cvColors().textThird,
                    onTap: _submitting || _registrationAccepted || _sending ? null : () => showMSXAuthHelp(context,
                      authenticator: false, onReset: () => MSXLoginRouters.startForgetPwdPage(context))),
                  MSXAuthTextLink(context.l10n().auth_change_email,
                    key: const ValueKey('register-change-email'),
                    onTap: _submitting || _registrationAccepted || _sending ? null
                      : () => MSXLoginRouters.restartEmailRegistration(context)),
                ]))),
          ]),
        )),
        if (MediaQuery.viewInsetsOf(context).bottom == 0)
          const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: MSXAuthTerms()),
      ])),
    );
  }

  @override
  void dispose() {
    _cancelTimer();
    _challenge.dispose();
    super.dispose();
  }

  void doRegSuccessNext({MSXLoginBy2FaModel? model, MSXUserInfoModel? value}) {
    if (!mounted) return;

    // 验证通过后继续创建密码，完成结果由后续成功页展示，避免重复弹出成功提示。

    //adjust 注册成功
    MSXAdjustManager()
        .setAdjustEvent(MSXAdjustCode().registrationCompleted, MSXAdEventType.Other);

    MSXWalletParams().showLeverDialog = true;
    //记住登录的用户账号，下次进登录页面自动填充
    _loginRepository.setLoginUserCache(
        loginUserCache: MSXLoginUserCache(
            loginType: MSXLoginFaModel().loginType,
            userName: MSXLoginFaModel().loginUser,
            country:
                MSXLoginFaModel().isMobile() ? MSXLoginFaModel().country : null));
    MSXLoginFaModel().clear();
    MSXHostAppRepository()
        .hostAppInfoApi
        .sendNotification(MSXNativeEventNames.LOGIN, {
      'token': MSXUserInfoManager().getUserInfo()?.token ?? '',
    });
    MSXSecurityCenterRouters.pushToCreatePasswordPage(context,
        pushType: '1', replace: true,
        accessToken: value?.token,
        clientIpCountryCode: model?.clientIpCountryCode,
        setPwdId: model?.setPwdId);
  }

  @override
  void initState() {
    super.initState();
    _loadAttribution();
    _puzzleValidateString = widget.puzzleValidateString;
    MSXCaptchaCertificateTracker.instance
        .ensureTracked(_puzzleValidateString, remainingUses: 1);
    if (widget.registerType == MSXLoginType.email) {
      msgType = MSXSecurityMsgType.emil.value;
    } else {
      msgType = MSXSecurityMsgType.sms.value;
    }
    setState(() {
      _status = MSXSendCodeStatus.countdown;
    });
    _startTimer();
  }

  Future<void> _loadAttribution() async {
    try {
      final attribution = await Adjust.getAttribution();
      if (mounted) adjustOrgin = attribution.network ?? '';
    } catch (_) {
      logger.w('Register attribution unavailable');
    }
  }

  Future<void> inputCompleted(String value) async {
    if (_submitting || _registrationAccepted || !RegExp(r'^\d{6}$').hasMatch(value)) return;
    FocusScope.of(context).unfocus();
    setState(() { _submitting = true; _codeError = null; });
    try {
      // 连续跳转场景避免“连滑两次”：注册第一步已滑动发码时，300 秒内首次提交验证码直接复用第 2 次凭证额度；
      // 仅当凭证已满 300 秒过期、2 次额度已用完（如前次验证码错误已消耗第 2 次）或曾返回 104 时先补验换新。
      if (_captchaRefreshRequired ||
          MSXCaptchaCertificateTracker.instance
              .needsRefresh(_puzzleValidateString)) {
        final refreshed = await _challenge.verify();
        if (!mounted || refreshed == null) return;
        MSXCaptchaCertificateTracker.instance
            .recordIssued(refreshed.certificate);
        _puzzleValidateString = refreshed.certificate;
        _captchaRefreshRequired = false;
      }
      await _reg(userName: widget.registerName, dynamicCode: value,
          countryCode: widget.countryCode, recommendCode: widget.recommendCode,
          loginPwd: widget.loginPwd, mPuzzleValidateString: _puzzleValidateString,
          countryId: widget.countryId);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // 手动重发验证码重新触发人机验证；重发发码消耗第 1 次额度，剩余 1 次留给后续验证码提交免滑复用。
  Future<void> _beforeCaptcha(MSXSendCodeDTO data) async {
    if (_sending || _submitting || _registrationAccepted) return;
    setState(() => _sending = true);
    try {
      final challenge = await _challenge.verify();
      if (!mounted || challenge == null) return;
      MSXCaptchaCertificateTracker.instance
          .recordIssued(challenge.certificate);
      data.puzzleValidateString = challenge.certificate;
      try {
        await _securityService.doSendCode(data: data);
      } catch (error) {
        if (MSXCaptchaCertificateTracker.isCaptchaInvalidError(error)) {
          MSXCaptchaCertificateTracker.instance.invalidate(challenge.certificate);
        }
        rethrow;
      }
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(challenge.certificate);
      if (!mounted) return;
      _puzzleValidateString = challenge.certificate;
      _captchaRefreshRequired = false;
      setState(() {
        _status = MSXSendCodeStatus.countdown;
        showNotReception = widget.registerType == MSXLoginType.email;
      });
      _startTimer();
    } catch (_) {
      logger.w('Register verification code resend failed');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// 结束倒计时
  void _cancelTimer() {
    _countdown = 60;
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  // 注册接口成功后只重试资料刷新，不再次创建账号或消费验证码。
  Future<void> _getUserInfoFromApi({MSXLoginBy2FaModel? model, String? userName}) async {
    if (!mounted || _loadingProfile) return;
    setState(() { _profileFailed = false; _loadingProfile = true; });
    try {
      final value = await _securityService.loadCreatedProfile(model?.accessToken);
      MSXLoading.dismiss();
      if (!mounted) return;
      if (value?.token?.isNotEmpty != true) {
        setState(() { _profileFailed = true; _codeError = context.l10n().auth_request_failed; });
        return;
      }
      if (value?.userId != null) {
        FirebaseAnalyticsUtil.setUserId(value?.userId);
        FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Register_Success);
      }
      // 邮箱注册不需要请求手机国家列表；沿用登录缓存与创建密码导航。
      MSXLoginFaModel().setLoginFaModel(mLoginType: widget.registerType, mLoginUser: userName);
      doRegSuccessNext(model: model, value: value);
    } catch (_) {
      MSXLoading.dismiss();
      logger.w('Registered account profile refresh failed');
      if (mounted) setState(() { _profileFailed = true; _codeError = context.l10n().auth_request_failed; });
    } finally {
      _loadingProfile = false;
    }
  }

  /// 发送验证码
  void _onSendCode() {
    switch (_status) {
      case MSXSendCodeStatus.ready:
      case MSXSendCodeStatus.retry:
        _beforeCaptcha(MSXSendCodeDTO(
            codeType: MSXSecurityCodeType.register.value,
            countryCode: widget.countryCode,
            receiveAddress: widget.registerName,
            puzzleValidateString: _puzzleValidateString,
            msgType: msgType));
        break;
      case MSXSendCodeStatus.countdown:
        XCMToast.warning(context.l10n().tfa_min_no_send_code);
        break;
    }
  }

  Future<void> _reg(
      {String? userName,
      String? dynamicCode,
      String? countryCode,
      String? recommendCode,
      String? loginPwd,
      String? mPuzzleValidateString,
      String? countryId,
      bool allowCaptchaRetry = true}) async {
    MSXCaptchaCertificateTracker.instance
        .consumeOnSubmit(mPuzzleValidateString);
    MSXLoading.show(showBackground: true);
    try {
      final value = await _loginRepository.reg(
        userName: userName,
        dynamicCode: dynamicCode,
        countryCode: countryCode,
        recommendCode: recommendCode,
        loginPwd: loginPwd,
        mPuzzleValidateString: mPuzzleValidateString,
        countryId: countryId,
        channelTag: adjustOrgin,
      );
      if (!mounted || value == null) {
        MSXLoading.dismiss();
        if (mounted) setState(() => _codeError = context.l10n().auth_request_failed);
        return;
      }
      _registrationAccepted = true;
      _registrationResult = value;
      await _getUserInfoFromApi(model: value, userName: userName);
    } catch (error) {
      MSXLoading.dismiss();
      Object displayError = error;
      // 后端返回 104（人机凭证过期、用尽或失效）时，立即作废本地凭证并自动拉起一次阿里云验证换新后重试注册提交。
      if (allowCaptchaRetry &&
          MSXCaptchaCertificateTracker.isCaptchaInvalidError(error)) {
        MSXCaptchaCertificateTracker.instance.invalidate(mPuzzleValidateString);
        _captchaRefreshRequired = true;
        if (!mounted) return;
        try {
          final refreshed = await _challenge.verify();
          if (!mounted || refreshed == null) return;
          MSXCaptchaCertificateTracker.instance
              .recordIssued(refreshed.certificate);
          _puzzleValidateString = refreshed.certificate;
          _captchaRefreshRequired = false;
          await _reg(
            userName: userName,
            dynamicCode: dynamicCode,
            countryCode: countryCode,
            recommendCode: recommendCode,
            loginPwd: loginPwd,
            mPuzzleValidateString: _puzzleValidateString,
            countryId: countryId,
            allowCaptchaRetry: false,
          );
          return;
        } catch (retryError) {
          displayError = retryError;
        }
      }
      logger.w('Registration code submission failed');
      if (mounted) {
        setState(() => _codeError = displayError is MSXJCBizError
          ? MSXLocalizationUtils.getString(context, displayError.message) : context.l10n().auth_request_failed);
      }
    }
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      _countdown--;
      if (_countdown <= 0) {
        _status = MSXSendCodeStatus.retry;
        _cancelTimer();
      }
      if (mounted) setState(() {});
    });
  }
}
