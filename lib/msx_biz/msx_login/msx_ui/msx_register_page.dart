import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_email_suggestions.dart';
import 'package:adjust_sdk/adjust.dart';
import 'package:msx/msx_biz/msx_2fa/msx_enum/msx_security_authentication_enum.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_dialog/msx_account_migration_dialog.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_terms.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_cache/msx_local_data_store_strategy.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXRegisterPage extends StatefulWidget {
  const MSXRegisterPage({super.key, this.repository, this.securityService,
      this.challengeService, this.restoreInvite});

  final MSXLoginRepository? repository;
  final MSXAuthSecurityService? securityService;
  final MSXLoginChallengeService? challengeService;
  final Future<String?> Function()? restoreInvite;

  @override
  State<MSXRegisterPage> createState() => MSXRegisterPageState();
}

class MSXRegisterPageState extends State<MSXRegisterPage> {
  final _emailController = MSXSecurityCenterInputController();
  final _inviteController = MSXSecurityCenterInputController();
  final _userFocus = FocusNode();
  late final _repository = widget.repository ?? MSXLoginRepository();
  late final _challenge = widget.challengeService ?? MSXLoginChallengeService(
      onLoadingChanged: (loading) {
        if (loading && mounted) { MSXLoading.show(); } else { MSXLoading.dismiss(); }
      });
  String _email = '';
  String _invite = '';
  bool _inviteShow = false;
  bool _showSuggestions = false;
  bool _busy = false;
  bool _inviteEdited = false;

  bool get _canSubmit => !_busy && MSXJCRegexp.email.regexp.hasMatch(_email);

  // 判断当前是否应展示邮箱后缀候选：仅在聚焦、输入非空且尚未构成完整合法邮箱时展示，使失焦后二次聚焦也能主动恢复列表。
  bool _shouldShowEmailSuggestions(String email, {bool? focused}) {
    final hasFocus = focused ?? _userFocus.hasFocus;
    return hasFocus &&
        !_busy &&
        email.isNotEmpty &&
        !MSXJCRegexp.email.regexp.hasMatch(email);
  }

  @override
  void initState() {
    super.initState();
    _restoreInvite();
    MSXEventsTrackUtil.track(MSXLoginRegisterEvent.registerPageView.name);
  }

  // 优先恢复 AppLink 邀请码，异步渠道结果不能覆盖用户已经编辑的内容。
  Future<void> _restoreInvite() async {
    try {
      var invite = widget.restoreInvite != null ? await widget.restoreInvite!()
          : await MSXLocalDataStoreStrategy.getString(
          MSXNativeEventNames.EVENT_APPLINKS_INVITE_CODE);
      if (!mounted) return;
      if (widget.restoreInvite == null && (invite == null || invite.isEmpty)) {
        final attribution = await Adjust.getAttribution();
        if (!mounted) return;
        final network = attribution.network;
        if (network != null && network.isNotEmpty) {
          invite = await _repository.getInviteCodeByAdjust(networkName: network);
        }
      }
      if (!mounted || _inviteEdited || invite == null || invite.isEmpty) return;
      setState(() { _invite = invite!; _inviteShow = true; });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_inviteEdited) _inviteController.setInputValue(_invite);
      });
    } catch (_) {
      logger.w('Register referral restoration unavailable');
    }
  }

  @override
  void dispose() {
    _challenge.dispose();
    _emailController.dispose();
    _inviteController.dispose();
    _userFocus.dispose();
    super.dispose();
  }

  // 地区、邀请码和阿里云验证通过后发码，仅接口返回 1405 时引导迁移。
  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final email = _email;
    final invite = _inviteShow ? _invite.trim() : '';
    setState(() { _busy = true; _showSuggestions = false; });
    MSXLoading.show();
    try {
      final country = await _repository.checkCountryIpIsIntercept(userName: email);
      if (!mounted) return;
      if (country == null) {
        logger.w('Register region check returned no result');
        return;
      }
      if (country.isIntercept == true) {
        showBasicDialog(context: context,
            content: context.l10n().tfa_no_support_address,
            positiveText: context.l10n().tfa_have_know);
        return;
      }
      if (invite.isNotEmpty) {
        final valid = await _repository.checkRecommendCode(code: invite);
        if (!mounted) return;
        if (valid != true) {
          _inviteController.setErrorText(context.l10n().tfa_referral_no_exist);
          return;
        }
      }
      MSXLoading.dismiss();
      final challenge = await _challenge.verify();
      if (!mounted || challenge == null) return;
      MSXCaptchaCertificateTracker.instance
          .recordIssued(challenge.certificate);
      MSXLoading.show();
      try {
        await (widget.securityService ?? MSXAuthSecurityService()).doSendCode(
            data: MSXSendCodeDTO(codeType: MSXSecurityCodeType.register.value,
                receiveAddress: email, puzzleValidateString: challenge.certificate,
                msgType: MSXSecurityMsgType.emil.value));
      } catch (error) {
        // 发码接口明确标记旧平台账号时停止注册，先关闭 loading 再展示迁移弹窗。
        if (error is MSXJCBizError && error.code == '1405') {
          MSXLoading.dismiss();
          if (mounted) await showAccountMigrationDialog(context);
          return;
        }
        if (MSXCaptchaCertificateTracker.isCaptchaInvalidError(error)) {
          MSXCaptchaCertificateTracker.instance
              .invalidate(challenge.certificate);
        }
        rethrow;
      }
      // 注册发码已消费第 1 次凭证核实额度，剩余 1 次留给下一步输入验证码页面在 300 秒内免滑提交。
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(challenge.certificate);
      if (!mounted) return;
      MSXEventsTrackUtil.track(MSXLoginRegisterEvent.registerSubmit.name,
          properties: {'register_type': 'email'});
      MSXAdjustManager().setAdjustEvent(
          MSXAdjustCode().registrationInitiated, MSXAdEventType.Other);
      XCMToast.success(context.l10n().tfa_email_code_send);
      MSXLoginRouters.startRegisterInputVCodePage(context,
          registerType: MSXLoginType.email, registerName: email,
          puzzleValidateString: challenge.certificate, recommendCode: invite.isEmpty ? null : invite);
    } catch (_) {
      logger.w('Email registration request failed');
    } finally {
      MSXLoading.dismiss();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 顶部欢迎语和邮箱表单，邀请码折叠显示；底部协议随键盘隐藏，避免遮挡提交。
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(title: ' ', actions: [
        TextButton(style: TextButton.styleFrom(padding: EdgeInsets.zero,
            minimumSize: const Size(48, 44), alignment: Alignment.centerRight),
            onPressed: _busy ? null : () =>
            MSXLoginRouters.startReplaceLoginPage(context),
            child: Text(context.l10n().login,
                style: context.cvColors().textFirst.s14W500)),
      ]),
      body: GestureDetector(onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _showSuggestions = false);
      }, child: SafeArea(top: false, child: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.l10n().tfa_welcome_jc,
                style: context.cvColors().textFirst.s28W600),
            const SizedBox(height: 40),
            MSXSecurityCenterInputWidget(
                    backgroundColor: context.cvColors().bgInput,
              key: const ValueKey('register-email'),
              controller: _emailController, focusNode: _userFocus,
              inputType: MSXSecurityCenterInputType.email,
              title: context.l10n().wallet_withdraw_email,
              hintText: context.l10n().please_enter_email_address,
              enabled: !_busy,
              onFocus: (focused) {
                if (!mounted) return;
                final next = _shouldShowEmailSuggestions(
                  _email,
                  focused: focused,
                );
                if (_showSuggestions != next) {
                  setState(() => _showSuggestions = next);
                }
              },
              onChanged: (value) => setState(() {
                _email = value;
                _showSuggestions = _shouldShowEmailSuggestions(value);
              }),
            ),
            Stack(children: [
              _actions(),
              if (_showSuggestions) _suggestions(),
            ]),
          ]),
        )),
        if (MediaQuery.viewInsetsOf(context).bottom == 0)
          const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: MSXAuthTerms()),
      ]))),
    );
  }

  // 邀请码按需展开，提交期间锁定编辑；按钮沿用公共组件的校验和禁用样式。
  Widget _actions() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Align(alignment: Alignment.centerLeft, child: InkWell(
        onTap: _busy ? null : () => setState(() {
          _inviteEdited = true;
          _inviteShow = !_inviteShow;
        }),
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(context.l10n().auth_bind_invite_optional,
                style: context.cvColors().textSecond.s14W400),
            const SizedBox(width: 4),
            // 邀请码展开/折叠指示图标：采用设计稿规格（viewBox 8x6，内含 6.558x4.393 倒三角），通过旋转动画同步状态。
            AnimatedRotation(
              turns: _inviteShow ? 0.5 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: SvgPicture.asset(
                context.asset(
                  MsximageAsset.assetSvgMsxCopyTradeArrowDown,
                  noDark: true,
                ),
                width: 8,
                height: 6,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textSecond,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ]),
        ),
      )),
      // 保持输入组件挂载，避免折叠时丢失邀请码及重复注册 Controller 监听。
      Visibility(visible: _inviteShow, maintainState: true, child:
        MSXSecurityCenterInputWidget(
                    backgroundColor: context.cvColors().bgInput,controller: _inviteController,
          hintText: context.l10n().tfa_input_referral, enabled: !_busy,
          onChanged: (value) { _invite = value; _inviteEdited = true; },
        )),
      const SizedBox(height: 32),
      MSXCommonButton(context.l10n().copytrade_next_step,
          key: const ValueKey('register-submit'),
          btnStyle: MSXCommonButtonStyle.black,
        disableBackgroundColor: context.cvColors().bgInput, borderRadius: 24,
          enable: _canSubmit, onTap: _submit),
    ]);
  }

  // 邮箱补全覆盖表单下方区域，选择后同步原输入组件并收起键盘。
  Widget _suggestions() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(8), boxShadow: [
            BoxShadow(color: context.cvColors().blackWhiteA8, blurRadius: 8),
          ]),
      // 候选列表限制高度并独立滚动，选中后沿用原有填充与收起行为。
      child: MSXEmailSuggestions(
        email: _email,
        textStyle: context.cvColors().textFirst.s14W400,
        onSelected: (email) {
          _emailController.setInputValue(email);
          setState(() => _showSuggestions = false);
          FocusManager.instance.primaryFocus?.unfocus();
        },
      ),
    );
  }
}
