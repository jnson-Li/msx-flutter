import 'package:msx/msx_biz/msx_login/msx_widget/msx_email_suggestions.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_terms.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'dart:async';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// Figma 邮箱登录：下一步、密码登录、通行密钥共用原有认证与会话链路。
class MSXLoginPage extends StatefulWidget {
  const MSXLoginPage({super.key, this.loginRepository, this.securityService,
      this.challengeService, this.passkeySupported, this.resume});

  final MSXLoginResume? resume;
  final MSXLoginRepository? loginRepository;
  final MSXAuthSecurityService? securityService;
  final MSXLoginChallengeService? challengeService;
  final Future<bool> Function()? passkeySupported;

  @override
  MSXLoginPageState createState() => MSXLoginPageState();
}

class MSXLoginPageState extends State<MSXLoginPage> {
  final _userController = MSXSecurityCenterInputController();
  final _passwordController = MSXSecurityCenterInputController();
  final _userFocus = FocusNode();
  final _passwordFocus = FocusNode();
  late final _securityService = widget.securityService ?? MSXAuthSecurityService();
  late final _loginRepository = widget.loginRepository ?? MSXLoginRepository();
  late final _challenge = widget.challengeService ?? MSXLoginChallengeService(
      onLoadingChanged: (loading) {
        if (loading && mounted) { MSXLoading.show(showBackground: true); } else { MSXLoading.dismiss(); }
      });
  late final MSXEmailLoginFlow _flow;
  bool _showSuggestions = false;
  bool _passkeyBusy = false;
  String? _initialToken;
  bool _loginCompleted = false;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  StreamSubscription<MSXLoginResume>? _loginResumeSubscription;

  bool get _busy => _flow.busy || _passkeyBusy;

  /// 判断本次进入登录页后是否已完成新的登录：
  /// 若进入登录页前本地已残留旧 token（如 H5 会话失效跳 App 登录页），
  /// 不能仅凭“当前 token 非空”提前关闭登录页，必须收到登录成功事件或产生新 token。
  bool _hasCompletedCurrentLogin() {
    if (_loginCompleted) return true;
    final currentToken = MSXUserInfoManager().getUserInfo()?.token;
    if (currentToken == null || currentToken.isEmpty) return false;
    return _initialToken == null || currentToken != _initialToken;
  }

  // 判断当前是否应展示邮箱后缀候选：仅在第一步聚焦、输入非空且尚未构成完整合法邮箱时展示，使失焦后二次聚焦也能主动恢复列表。
  bool _shouldShowEmailSuggestions(String email, {bool? focused}) {
    final hasFocus = focused ?? _userFocus.hasFocus;
    return hasFocus &&
        !_busy &&
        !_flow.passwordStep &&
        email.isNotEmpty &&
        !MSXJCRegexp.email.regexp.hasMatch(email);
  }

  @override
  void initState() {
    super.initState();
    MSXLoginRouters.onLoginPageCreated(this);
    final existingToken = MSXUserInfoManager().getUserInfo()?.token;
    _initialToken =
        (existingToken != null && existingToken.isNotEmpty) ? existingToken : null;
    _flow = MSXEmailLoginFlow(
      hasPassword: (email) => _securityService.getCheckPwd(userName: email),
      verify: () {
        // 网络等待复用原 loading；显示原生极验前关闭 Flutter 遮罩。
        MSXLoading.dismiss();
        return _challenge.verify();
      },
      authenticate: _authenticate,
      onChanged: () { if (mounted) setState(() {}); },
    );
    // 监听全局登录成功事件，确保不论何种登录方式完成，登录页均自动退栈关闭，防止残留
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        _loginCompleted = true;
        if (mounted && context.canPoPLocation(MSXLoginRouters.loginPage)) {
          loginPop(context);
        }
      } else {
        // 登录页停留期间若后台确认旧会话失效并登出，清空旧 token 快照，
        // 避免后续任意新登录态判断受旧值干扰。
        _loginCompleted = false;
        _initialToken = null;
      }
    });
    // 监听重新登录/恢复意图事件：退栈保留登录页时，重置表单为邮箱输入或指定恢复步骤
    _loginResumeSubscription =
        eventBus.on<MSXLoginResume>().listen((resume) {
      if (!mounted) return;
      _applyResume(resume);
    });
    // 仅恢复邮箱缓存；旧手机/子账户缓存不能重新打开已屏蔽的入口。
    final cached = _loginRepository.getLoginUserCache();
    if (cached?.loginType == MSXLoginType.email) {
      final email = cached?.userName ?? '';
      _flow.email = email;
      _flow.emailValid = MSXJCRegexp.email.regexp.hasMatch(email);
    }
    // 重置成功回到同一邮箱的密码步骤；更换邮箱显式清空缓存回填和旧密码。
    if (widget.resume != null) {
      _applyResume(widget.resume!);
    }
    MSXEventsTrackUtil.track(MSXLoginRegisterEvent.loginPageView.name);
  }

  // 恢复或重置登录状态：更换邮箱时清空缓存与输入，重置密码成功时回填账号并切到密码步骤。
  void _applyResume(MSXLoginResume resume) {
    FocusManager.instance.primaryFocus?.unfocus();
    _passwordController.clear();
    final email = resume.email.trim();
    final valid = MSXJCRegexp.email.regexp.hasMatch(email);
    if (email.isEmpty) {
      _userController.clear();
    } else {
      _userController.setInputValue(email);
    }
    _flow.email = email;
    _flow.emailValid = valid;
    _flow.passwordStep = resume.passwordStep && valid;
    _flow.password = '';
    _loginCompleted = false;
    _showSuggestions = false;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    _loginResumeSubscription?.cancel();
    _flow.dispose();
    _challenge.dispose();
    _userController.dispose();
    _passwordController.dispose();
    _userFocus.dispose();
    _passwordFocus.dispose();
    MSXLoginRouters.onLoginPageDisposed(this);
    super.dispose();
  }

  bool _back() {
    if (_busy) return false;
    if (_flow.passwordStep) {
      FocusManager.instance.primaryFocus?.unfocus();
      _passwordController.clear();
      _flow.backToEmail();
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (_busy || !_flow.canSubmit) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _showSuggestions = false);
    MSXLoading.show(showBackground: true);
    try {
      await _flow.submit();
      // 登录认证流程完成后，若本次登录已取得有效凭据，立即关闭登录页回到上层界面，防止停留在输入密码步骤
      if (!mounted) return;
      if (_hasCompletedCurrentLogin()) {
        if (context.canPoPLocation(MSXLoginRouters.loginPage)) {
          loginPop(context);
        }
        return;
      }
      if (_flow.passwordStep && _flow.password.isEmpty) {
        _passwordFocus.requestFocus();
      }
    } catch (error) {
      // 已展示的业务错误不再被通用 toast 覆盖；网络或本地未提示异常仍有兜底。
      logger.w('Email login request failed');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) XCMToast.message(context.l10n().auth_request_failed);
    } finally {
      MSXLoading.dismiss();
    }
  }

  Future<void> _authenticate(
      String email, String? password, String? certificate) async {
    MSXLoading.show(showBackground: true);
    MSXCaptchaCertificateTracker.instance.recordIssued(certificate);
    MSXCaptchaCertificateTracker.instance.consumeOnSubmit(certificate);
    late final MSXFaAuthItemsModel? result;
    try {
      result = await _loginRepository.loginByFaBeforeCheck(
          isSubAccountLogin: false, userName: email,
          loginPwd: password, puzzleValidateString: certificate);
    } catch (error) {
      if (MSXCaptchaCertificateTracker.isCaptchaInvalidError(error)) {
        MSXCaptchaCertificateTracker.instance.invalidate(certificate);
      }
      rethrow;
    }
    if (!mounted || result == null) return;
    MSXLoginFaModel().setLoginFaModel(
        mLoginType: MSXLoginType.email, mLoginUser: email);

    // 2FA 和强制改密沿用现有路由；只有取得服务端验证结果才进入登录收尾。
    if (result.faAuthItems().isEmpty) {
      final id = result.faCheckId;
      if (id == null || id.isEmpty) {
        logger.w('Email login response missing authentication check ID');
        return;
      }
      final credential = await _securityService.getFaResult(
          faBizType: MSXFaBizType.login.value, faCheckId: id);
      if (mounted && credential?.isNotEmpty == true) {
        login(context, faResultId: credential);
      }
      return;
    }
    MSXLoading.dismiss();
    if (result.needForceUpdatePwd == 1) {
      showBasicDialog(
        context: context,
        title: context.l10n().jc_reminder,
        content: context.l10n().old_user_change_pwd_hint,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().jc_sure,
        positiveOnPressed: () async {
          context.popHybrid();
          result!.faType = 2;
          final credential = await MSXSecurityAuthenticationRouters()
              .flutterPushToAuth(context,
                  faBizType: MSXFaBizType.oldUserChangePassword,
                  model: result,
                  puzzleValidateString: certificate);
          if (!mounted || credential == null) return;
          MSXLoginRouters.startSetPwdPage(context, faResultId: credential);
        },
      );
      return;
    }
    await MSXSecurityAuthenticationRouters().flutterPushToAuth(context,
        faBizType: MSXFaBizType.login, model: result,
        puzzleValidateString: certificate, ifCloseLastPage: true,
        loginType: MSXLoginType.email);
    // 2FA 验证路由挂起返回后，若本次登录已完成且登录页未关闭，自动关闭登录页回到主界面
    if (!mounted) return;
    if (_hasCompletedCurrentLogin()) {
      if (context.canPoPLocation(MSXLoginRouters.loginPage)) {
        loginPop(context);
      }
      return;
    }
  }

  Future<void> _usePasskey() async {
    if (_busy) return;
    if (!_flow.emailValid) {
      _userController.setErrorText(context.l10n().tfa_input_right_email);
      _userFocus.requestFocus();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final email = _flow.email;
    setState(() { _passkeyBusy = true; _showSuggestions = false; });
    MSXLoading.show(showBackground: true);
    try {
      if (!await (widget.passkeySupported ?? msxLoginPasskeysSupported)()) {
        if (mounted) XCMToast.message(context.l10n().passkey_use_failed_reason);
        return;
      }
      if (!mounted) return;
      final result = await _securityService.passkeysPreCheck(
          data: MSXPasskeysPreCheckDTO(
              loginType: MSXLoginType.email, user: email));
      if (!mounted) return;
      if (result?.passkeyEnable != true || result?.faCheckId?.isNotEmpty != true) {
        showBasicDialog(context: context,
          content: context.l10n().passkey_list_empty,
          positiveText: context.l10n().jc_sure);
        return;
      }
      MSXLoginFaModel().setLoginFaModel(
          mLoginType: MSXLoginType.email, mLoginUser: email);
      MSXLoading.dismiss();
      final action = await MSXSecurityAuthenticationRouters.loginPasskeyPushToAuth(
          context, type: MSXValidateItemType.passKey,
          faCheckId: result!.faCheckId, userName: email,
          faBizType: MSXFaBizType.login, ifCloseLastPage: true);
      if (!mounted) return;
      if (action == loginDoPwd) {
        setState(() => _flow.passwordStep = true);
        _passwordFocus.requestFocus();
        return;
      }
      // 通行密钥登录成功后，若本次登录已完成且登录页未关闭，自动关闭登录页回到主界面
      if (_hasCompletedCurrentLogin()) {
        if (context.canPoPLocation(MSXLoginRouters.loginPage)) {
          loginPop(context);
        }
        return;
      }
    } catch (error) {
      logger.w('Passkey login unavailable');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) XCMToast.message(context.l10n().passkey_useing_error);
    } finally {
      MSXLoading.dismiss();
      if (mounted) setState(() => _passkeyBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 顶栏只放返回和注册；主体滚动避让键盘，协议贴近底部安全区。
    // 已完成本次登录认证时无条件允许 pop，防止退栈关闭被阻断；未完成本次登录时在密码步骤拦截返回键回退至邮箱步骤。
    final completedLogin = _hasCompletedCurrentLogin();
    return PopScope(
      canPop: completedLogin || (!_flow.passwordStep && !_busy),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_hasCompletedCurrentLogin()) {
          if (context.canPoPLocation(MSXLoginRouters.loginPage)) {
            loginPop(context);
          }
        } else {
          _back();
        }
      },
      child: Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          title: ' ',
          onWillPop: _back,
          actions: [
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 44), alignment: Alignment.centerRight),
              onPressed: _busy ? null : () =>
                  MSXLoginRouters.startReplaceRegisterPage(context),
              child: Text(context.l10n().jc_register,
                  style: context.cvColors().textFirst.s14W500),
            ),
          ],
        ),
        body: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _showSuggestions = false);
          },
          child: SafeArea(top: false, child: Column(children: [
            Expanded(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_flow.passwordStep ? context.l10n().auth_password_title
                      : context.l10n().auth_welcome_back,
                      style: context.cvColors().textFirst.s28W600),
                  const SizedBox(height: 40),
                  MSXSecurityCenterInputWidget(
                    backgroundColor: context.cvColors().bgInput,
                    key: const ValueKey('login-email'),
                    title: context.l10n().wallet_withdraw_email,
                    text: _flow.email,
                    controller: _userController,
                    focusNode: _userFocus,
                    inputType: MSXSecurityCenterInputType.email,
                    enabled: !_busy && !_flow.passwordStep,
                    hintText: context.l10n().please_enter_email_address,
                    onFocus: (focused) {
                      if (!mounted) return;
                      final next = _shouldShowEmailSuggestions(
                        _flow.email,
                        focused: focused,
                      );
                      if (_showSuggestions != next) {
                        setState(() => _showSuggestions = next);
                      }
                    },
                    onChanged: (value) {
                      _flow.updateEmail(value,
                          valid: MSXJCRegexp.email.regexp.hasMatch(value));
                      setState(() =>
                          _showSuggestions = _shouldShowEmailSuggestions(value));
                    },
                  ),
                  Stack(children: [
                    _buildActions(),
                    if (_showSuggestions && !_flow.passwordStep) _suggestions(),
                  ]),
                ],
              ),
            )),
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: MSXAuthTerms(isLogin: true)),
          ])),
        ),
      ),
    );
  }

  Widget _buildActions() {
    // 密码步骤显示只读邮箱、密码及找回入口；邮箱步骤提供独立通行密钥按钮。
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_flow.passwordStep) ...[
        const SizedBox(height: 24),
        MSXSecurityCenterInputWidget(
                    backgroundColor: context.cvColors().bgInput,
          key: const ValueKey('login-password'),
          title: context.l10n().user_login_pwd,
          controller: _passwordController,
          focusNode: _passwordFocus,
          inputType: MSXSecurityCenterInputType.password,
          enabled: !_busy,
          hintText: context.l10n().please_enter_login_password,
          onChanged: (value) => setState(() => _flow.password = value),
        ),
        Align(alignment: Alignment.centerLeft, child: TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
          onPressed: _busy ? null : () => MSXLoginRouters.startForgetPwdPage(context, email: _flow.email),
          child: Text(context.l10n().login_not_password2,
              style: context.cvColors().textThird.s12W400),
        )),
      ],
      const SizedBox(height: 32),
      MSXCommonButton(
        _flow.passwordStep ? context.l10n().login : context.l10n().copytrade_next_step,
        key: const ValueKey('login-submit'),
        btnStyle: MSXCommonButtonStyle.black,
        disableBackgroundColor: context.cvColors().bgInput,
        borderRadius: 24, enable: _flow.canSubmit && !_passkeyBusy,
        onTap: _submit,
      ),
      // 通行密钥登录入口：当前受全局开关 kEnablePasskeysFeature 控制，暂不启用时隐藏“或”及通行密钥按钮
      if (!_flow.passwordStep && kEnablePasskeysFeature) ...[
        Padding(padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(context.l10n().copytrade_or, textAlign: TextAlign.center,
                style: context.cvColors().textThird.s14W400)),
        MSXCommonButton(context.l10n().passkey_fido_title,
            key: const ValueKey('login-passkey'),
            btnStyle: MSXCommonButtonStyle.gray,
            enableBackgroundColor: context.cvColors().bgInput,
            disableBackgroundColor: context.cvColors().bgInput, borderRadius: 24,
            enable: !_busy, onTap: _usePasskey),
      ],
    ]);
  }

  // 邮箱补全仅用于第一步；选择后通过现有输入 Controller 同步校验状态。
  Widget _suggestions() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(8), boxShadow: [
            BoxShadow(color: context.cvColors().blackWhiteA8, blurRadius: 8),
          ]),
      // 候选列表限制高度并独立滚动，选中后沿用原有填充与收起行为。
      child: MSXEmailSuggestions(
        email: _flow.email,
        textStyle: context.cvColors().textFirst.s14W400,
        onSelected: (email) {
          _userController.setInputValue(email);
          setState(() => _showSuggestions = false);
          FocusManager.instance.primaryFocus?.unfocus();
        },
      ),
    );
  }
}
