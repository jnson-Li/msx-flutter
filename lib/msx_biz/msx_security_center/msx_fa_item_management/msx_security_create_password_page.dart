import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_password_form.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';

import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';

/// 创建密码页面
class MSXSecurityCreatePasswordPage extends StatefulWidget {
  const MSXSecurityCreatePasswordPage(
      {super.key,
      required this.pushType,
      this.accessToken,
      this.clientIpCountryCode,
      this.setPwdId, this.securityService});

  /// 业务类型 0: 创建密码进入, 1:注册流程进入
  final int pushType;
  final MSXAuthSecurityService? securityService;
  final String? accessToken;
  final String? clientIpCountryCode;
  final String? setPwdId;

  @override
  State<MSXSecurityCreatePasswordPage> createState() =>
      MSX_SecurityCreatePasswordPageState();
}

class MSX_SecurityCreatePasswordPageState
    extends State<MSXSecurityCreatePasswordPage> {
  /// 2FA 验证结果 ID
  late final _service = widget.securityService ?? MSXAuthSecurityService();
  bool _submitting = false;
  String? _requestError;
  MSXLoginBy2FaModel? _createdPassword;

  /// 是否可提交
  bool _submitEnable = false;

  /// 字符串长度校验
  bool characterLenghtCheck = false;

  /// 数字和字符校验
  bool numberCheck = false;

  /// 大写字母校验
  bool bigLetterCheck = false;

  /// 密码输入位数错误
  bool pwdCharacterError = false;

  /// 密码字符和数字是否错误
  bool pwdNumberError = false;

  /// 密码是否包含大写错误
  bool pwdBigLetterError = false;

  /// 新密码
  String? _newPassword;

  /// 确认新密码
  String? _reNewPassword;

  final MSXSecurityCenterInputController _securityCenterInputController =
      MSXSecurityCenterInputController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _securityCenterInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pushType == 1) return _registrationPassword();
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: PopScope(
        canPop: widget.pushType == 0,
        child: Scaffold(
          // appBar: MSXJCAppBar(title: ' ', ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () {
                        if (widget.pushType == 1) {
                          context.go(MSXRouterManifest.mainPage);
                        } else {
                          context.pop();
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsetsGeometry.only(left: 16),
                        child: SvgPicture.asset(
                          widget.pushType == 1
                              ? MsximageAsset.assetSvgMsxIconsClose
                              : MsximageAsset.assetSvgMsxIconsIconBack,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcATop),
                          width: MSXUIConstants.px_24,
                          height: MSXUIConstants.px_24,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          MSXUIConstants.px_16,
                          MSXUIConstants.px_20,
                          MSXUIConstants.px_16,
                          MSXUIConstants.px_20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n().create_login_password,
                            style: context.cvColors().textFirst.s28W600,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          MSXUIConstants.px_16,
                          MSXUIConstants.px_10,
                          MSXUIConstants.px_16,
                          20 + MediaQuery.of(context).padding.bottom),
                      child: Column(
                        children: [
                          _inputWidget(context),
                          const SizedBox(height: 40),
                          _submitWidget(context),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 注册分支使用 Figma 的双密码表单，移除跳过入口；创建成功但资料刷新失败可安全重试。
  Widget _registrationPassword() {
    return PopScope(canPop: !_submitting && _createdPassword == null,
      child: Scaffold(backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(title: ' ', onWillPop: () => !_submitting && _createdPassword == null),
        body: SafeArea(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.l10n().create_login_password, style: context.cvColors().textFirst.s28W600),
            const SizedBox(height: 40),
            MSXAuthPasswordForm(enabled: !_submitting && _createdPassword == null,
              onChanged: (password, valid) => setState(() {
                _newPassword = password; _reNewPassword = password; _submitEnable = valid;
              })),
            if (_requestError != null) Padding(padding: const EdgeInsets.only(top: 12),
              child: Text(_requestError!, style: context.cvColors().textError.s12W400)),
            const SizedBox(height: 32),
            msxAuthButton(context, _createdPassword != null ? context.l10n().auth_retry : context.l10n().copytrade_next_step,
              key: const ValueKey('create-password-submit'),
              enable: !_submitting && (_submitEnable || _createdPassword != null), onTap: _onSubmit),
          ])))));
  }

  /// 输入框
  Widget _inputWidget(BuildContext context) {
    var list = <Widget>[];
    list.add(Container(
      child: MSXSecurityCenterInputWidget(
        inputType: MSXSecurityCenterInputType.password,
        title: context.l10n().create_login_password,
        hintText: context.l10n().please_enter_login_password,
        isNeedCheckPassword: true,
        showErrowText: false,
        onChanged: (text) {
          _newPassword = text;
          _checkInput();
        },
        onFocus: (value) {
          if (!value) {
            checkPwdError();
          }
        },
      ),
    ));

    list.add(Column(
      children: [
        const SizedBox(height: 8,),
        _buildCryptographicCheckWidget(
            text: context.l10n().password_check_tip1,
            isChecked: characterLenghtCheck,
            isError: pwdCharacterError),
        const SizedBox(height: 8,),
        _buildCryptographicCheckWidget(
            text: context.l10n().password_check_tip2,
            isChecked: numberCheck,
            isError: pwdNumberError),
        const SizedBox(height: 8,),
        _buildCryptographicCheckWidget(
            text: context.l10n().password_check_tip3,
            isChecked: bigLetterCheck,
            isError: pwdBigLetterError),
        const SizedBox(height: 4,),
      ],
    ));
    list.add(Padding(
      padding: const EdgeInsets.only(top: 16),
      child: MSXSecurityCenterInputWidget(
        controller: _securityCenterInputController,
        inputType: MSXSecurityCenterInputType.password,
        title: context.l10n().confirm_login_password,
        hintText: context.l10n().please_enter_login_password,
        isNeedCheckPassword: true,
        showErrowText: false,
        onChanged: (text) {
          _reNewPassword = text;
          _checkInput();
        },
        onFocus: (value) {
          if (!value) {
            setErrorView();
          }
        },
      ),
    ));

    return Wrap(
      runSpacing: 0,
      children: list,
    );
  }

  void setErrorView() {
    if (_reNewPassword == null || _reNewPassword?.isNullOrEmpty == true) {
      _securityCenterInputController.setErrorText(null);
      return;
    }
    if (_newPassword != _reNewPassword) {
      _securityCenterInputController
          .setErrorText(context.l10n().tfa_two_pwd_inconsistent);
    } else {
      _securityCenterInputController.setErrorText(null);
    }
  }

  /// 密码校验
  Widget _buildCryptographicCheckWidget(
      {bool isChecked = false, bool isError = false, required String text}) {
    return Container(
      child: Row(
        children: [
          isError
              ? SvgPicture.asset(
                  context.assetNoDark(
                    'assets/msxImage/msx_login_register_check_error_icon.svg',
                  ),
                  width: 16,
                  height: 16,
                )
              : SvgPicture.asset(
                  context.assetNoDark(
                    'assets/msxImage/msx_login_register_check_icon.svg',
                  ),
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                      isChecked
                          ? context.cvColors().textFirst
                          : context.cvColors().textDisable,
                      BlendMode.srcATop)),
          const SizedBox(
            width: 8,
          ),
          Text(
            text,
            style: isError
                ? context.cvColors().textError.s12W400
                : isChecked
                    ? context.cvColors().textFirst.s12W400
                    : context.cvColors().textThird.s12W400,
          ),
        ],
      ),
    );
  }

  /// 底部提交按钮
  Widget _submitWidget(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MSXCommonButton(
          context.l10n().finish,
          // 注册流程与邮箱、验证码步骤保持同一套胶囊按钮样式。
          btnStyle: widget.pushType == 1 ? MSXCommonButtonStyle.black : MSXCommonButtonStyle.main,
          borderRadius: widget.pushType == 1 ? 24 : 8,
          enable: _submitEnable,
          onTap: () {
            if (_submitEnable) {
            FocusScope.of(context).unfocus();
            _onSubmit();
            }
          }
        ),
        // MSXRoundedButton(
        //   context.l10n().finish,
        //   onPressed: () {
        //     if (_submitEnable) {
        //       FocusScope.of(context).unfocus();
        //       _onSubmit();
        //     }
        //   },
        //   height: MSXUIConstants.px_48,
        //   borderRadius: 8,
        //   textColor: _submitEnable
        //       ? context.cvColors().textInverseMain
        //       : context.cvColors().textDisable,
        //   backgroundColor: _submitEnable
        //       ? context.cvColors().bgInversePrimary
        //       : context.cvColors().bgDisable,
        // ),
        const SizedBox(height: 16),
        Visibility(
          visible: widget.pushType == 1,
          child: InkWell(
            onTap: () {
              eventBus
                  .fire(MSXUserInfoUpdateEvent(accessToken: widget.accessToken));
              eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
              _pop();
            },
            child: Text(context.l10n().skip,
                style: context
                    .cvColors()
                    .textFirst
                    .s14W500
                    .copyWith(decoration: TextDecoration.underline)),
          ),
        ),
      ],
    );
  }

  void checkPwdError() {
    if (_newPassword.isNullOrEmpty) {
      return;
    }
    setState(() {
      pwdCharacterError =
          !MSXJCRegexp.characterLength.regexp.hasMatch(_newPassword ?? '');
      pwdNumberError =
          !MSXJCRegexp.numberAndLetter.regexp.hasMatch(_newPassword ?? '');
      pwdBigLetterError =
          !MSXJCRegexp.bigLetter.regexp.hasMatch(_newPassword ?? '');
    });
  }

  /// 输入情况检测
  void _checkInput() {
    var dataResult = false;
    // 密码规则检测
    dataResult = _newPassword.isNotNullOrEmpty &&
        MSXJCRegexp.loginPassword.regexp.hasMatch(_newPassword!) &&
        (_newPassword == _reNewPassword);

    setState(() {
      _submitEnable = dataResult;
      characterLenghtCheck =
          MSXJCRegexp.characterLength.regexp.hasMatch(_newPassword ?? '');

      numberCheck =
          MSXJCRegexp.numberAndLetter.regexp.hasMatch(_newPassword ?? '');
      bigLetterCheck = MSXJCRegexp.bigLetter.regexp.hasMatch(_newPassword ?? '');
      if (characterLenghtCheck) {
        pwdCharacterError = false;
      }
      if (numberCheck) {
        pwdNumberError = false;
      }
      if (bigLetterCheck) {
        pwdBigLetterError = false;
      }
    });
  }

  /// 先创建密码，再刷新用户会话；失败不展示注册成功，重试不重复创建密码。
  Future<void> _onSubmit() async {
    if (_submitting || !_submitEnable || _newPassword != _reNewPassword) return;
    setState(() { _submitting = true; _requestError = null; });
    try {
      final result = _createdPassword ?? await _service.createPassword(
          password: _newPassword ?? '', setPwdId: widget.setPwdId);
      if (!mounted) return;
      if (result == null) { setState(() => _requestError = context.l10n().auth_request_failed); return; }
      if (widget.pushType == 0) {
        context.popUntil(MSXUserCenterRouters.personalCenterPath);
        // 普通创建密码返回个人中心，只有注册流程需要建立会话并进入欢迎页。
        return;
      }
      _createdPassword = result;
      final user = await _service.loadCreatedProfile(result.accessToken);
      if (!mounted) return;
      if (user?.token?.isNotEmpty != true) {
        setState(() => _requestError = context.l10n().auth_request_failed);
        return;
      }
      await _service.publishCreatedProfile(user!);
      if (!mounted) return;
      context.pushReplacement(MSXLoginRouters.welcomeJoinPage, extra: true);
    } catch (_) {
      logger.w('Create password or session completion failed');
      if (mounted) setState(() => _requestError = context.l10n().auth_request_failed);
    } finally { if (mounted) setState(() => _submitting = false); }
  }

  void _pop() {
    if (context.canPoPLocation(MSXLoginRouters.registerGuidePage)) {
      context.go(MSXRouterManifest.mainPage);
    } else {
      try {
        context.popUntil(MSXLoginRouters.registerPage);
        context.popUntil(MSXLoginRouters.loginPage);
        context.popHybrid();
      } catch (e) {
        logger.w('Create password completion failed');
      }
    }
  }
}
