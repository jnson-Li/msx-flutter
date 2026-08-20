import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:on_chain/ada/ada.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';

/// 创建密码页面
class MSXSecurityCreatePasswordPage extends StatefulWidget {
  const MSXSecurityCreatePasswordPage(
      {super.key,
      required this.pushType,
      this.accessToken,
      this.clientIpCountryCode,
      this.setPwdId});

  /// 业务类型 0: 创建密码进入, 1:注册流程进入
  final int pushType;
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
  final _repository = MSXSecurityCenterRepository();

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

  /// 提交
  void _onSubmit() {
    if (_newPassword != _reNewPassword) {
      XCMToast.error(context.l10n().creating_password_error);
      return;
    }
    final loginPwd = _newPassword ?? '';
    EasyLoading.show();
    _repository
        .createPwd(loginPwd: loginPwd, setPwdId: widget.setPwdId)
        .then((value) {
      XCMToast.success(context.l10n().password_creation_successful);
      EasyLoading.dismiss();
      if (widget.pushType == 0) {
        context.popUntil(MSXUserCenterRouters.userCenterPath);
      } else {
        // _onComplete();
        _getUserInfoFromApi(context, model: value);
      }
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
      logger.e(error.toString());
    });
  }

  void _getUserInfoFromApi(BuildContext context, {MSXLoginBy2FaModel? model}) {
    MSXRequest().userInfo = MSXUserInfoModel(token: model?.accessToken);
    MSXUserInfoManager()
        .getUserInfoFromApi(token: model?.accessToken)
        .then((value) {
      MSXLoading.dismiss();

      eventBus.fire(MSXUserInfoUpdateEvent(accessToken: value?.token));
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      // 登录成功后，设置用户ID
      MSXLoginFaModel().clear();
      MSXHostAppRepository()
          .hostAppInfoApi
          .sendNotification(MSXNativeEventNames.LOGIN, {
        'token': MSXUserInfoManager().getUserInfo()?.token ?? '',
      });
      _pop();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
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
        logger.e('$e');
      }
    }
  }
}
