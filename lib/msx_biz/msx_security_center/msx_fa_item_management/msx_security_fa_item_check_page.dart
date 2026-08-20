import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_user_center/msx_model/msx_link_account_event_model.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';

class MSXSecurityFaItemCheckHelper {
  /// 获取验证项
  static void getCheckItem(
    BuildContext context, {
    required MSXFaBizType faBizType,
    String? googleSecret,
        bool? ga
  }) {
    MSXLoading.show();
    MSXSecurityCenterRepository()
        .getFaCheckItem(faBizType: faBizType.value)
        .then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context, faBizType: faBizType, model: value)
            .then((faResultId) {
          if (faResultId != null && faResultId.isNotNullOrBlank) {
            if (faBizType == MSXFaBizType.bindGa) {
              MSXSecurityCenterRouters.goGoogleAuthDownloadPage(context, faResultId: faResultId);
            } else if (faBizType == MSXFaBizType.resetGa ||
                faBizType == MSXFaBizType.bindSubAccountGa ||
                faBizType == MSXFaBizType.changeSubAccountGa) {
              MSXSecurityCenterRouters.goGoogleAuthenticatorSecretKeyPage(context,
                  faResultId: faResultId,
                  faBizType: faBizType,
                  isBind: faBizType == MSXFaBizType.bindSubAccountGa);
            } else if (faBizType == MSXFaBizType.bindThirdAccount || faBizType == MSXFaBizType.unbindThirdAccount) {
              eventBus.fire(MSXLinkAccountEventModel(
                faBizType: faBizType,
                faResultId: faResultId,
              ));
            } else {
              MSXSecurityCenterRouters.goFaItemCheckPage(context,
                  faBizType: faBizType,
                  model: MSXFaAuthItemsModel(),
                  faResultId: faResultId,
                  googleSecret: googleSecret);
            }
          }
        });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}

class MSXSecurityFaItemCheckPage extends StatefulWidget {
  const MSXSecurityFaItemCheckPage({
    super.key,
    required this.faBizType,
    required this.faCheckId,
    required this.faAuthItems,
    this.faResultId,
    this.isAnswer,
    this.useLargeTitle,
    this.googleSecret,
  });

  /// 业务类型
  final MSXFaBizType faBizType;

  /// 2FA 验证 ID
  final String faCheckId;

  /// 2FA 验证项
  final List<MSXFaAuthItem> faAuthItems;

  /// 2FA 验证结果 ID
  final String? faResultId;

  /// 2FA 验证是否答题
  final int? isAnswer;

  /// 使用 large 标题
  final int? useLargeTitle;

  /// google密钥 绑定谷歌验证专用
  final String? googleSecret;

  @override
  State<MSXSecurityFaItemCheckPage> createState() =>
      MSX_SecurityFaItemCheckPageState();
}

class MSX_SecurityFaItemCheckPageState extends State<MSXSecurityFaItemCheckPage> {
  /// 2FA 验证结果 ID
  final _repository = MSXSecurityCenterRepository();

  /// 是否可提交
  bool _submitEnable = false;

  /// 输入的邮箱
  String? _inputEmail;

  /// 输入邮箱的验证码
  String? _inputEmailCode;

  /// 输入的国家编码
  MSXCountry? _inputCountry;

  /// 输入的手机号
  String? _inputMobile;

  /// 输入手机号的验证码
  String? _inputMobileCode;

  /// 输入谷歌的验证码
  String? _inputGoogleCode;

  /// 旧密码
  String? _oldPassword;

  /// 新密码
  String? _newPassword;

  /// 确认新密码
  String? _reNewPassword;

  /// 邮箱验证码
  String? _emailCode;

  /// 手机验证码
  String? _mobileCode;

  /// 谷歌验证码
  String? _googleCode;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String _getTitle(BuildContext context) {
    var title = '';
    switch (widget.faBizType) {
      case MSXFaBizType.bindMobile:
        title = context.l10n().otc_bind_phone;
        break;
      case MSXFaBizType.changeMobile:
        title = context.l10n().change_phone;
        break;
      case MSXFaBizType.bindEmail:
        title = context.l10n().email_binding_title;
        break;
      case MSXFaBizType.changeEmail:
        title = context.l10n().change_email;
        break;
      case MSXFaBizType.bindGa:
      case MSXFaBizType.bindSubAccountGa:
        title = context.l10n().bind_ga_title;
        break;
      case MSXFaBizType.changeSubAccountGa:
        title = context.l10n().change_ga_title;
        break;
      case MSXFaBizType.changePassword:
        title = context.l10n().change_pwd;
        break;
    }
    return title;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
            title: widget.useLargeTitle == 1 ? ' ' : _getTitle(context)),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Visibility(
                visible: widget.useLargeTitle == 1,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(MSXUIConstants.px_20,
                      MSXUIConstants.px_4, MSXUIConstants.px_20, MSXUIConstants.px_20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().security_auth,
                        style: context
                            .font28()
                            .copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    MSXUIConstants.px_20,
                    0,
                    MSXUIConstants.px_20,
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
    );
  }

  Completer<String?>? _completer;

  /// 输入框
  Widget _inputWidget(BuildContext context) {
    var list = <Widget>[];

    switch (widget.faBizType) {
      case MSXFaBizType.bindMobile:
      case MSXFaBizType.changeMobile:
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.mobile,
          title: widget.faBizType == MSXFaBizType.changeMobile
              ? context.l10n().new_phone_no
              : context.l10n().wallet_withdraw_phone_number,
          hintText: context.l10n().toast_input_phone,
          onChanged: (text) {
            _inputMobile = text;
            _checkInput();
          },
          onCountryChanged: (country) {
            _inputCountry = country;
            _checkInput();
          },
        ));
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.mobileCode,
          title: widget.faBizType == MSXFaBizType.changeMobile
              ? context.l10n().tfa_reset_phone_tips
              : context.l10n().input_phone_code_hint,
          hintText: context.l10n().toast_input_code,
          onChanged: (text) {
            _inputMobileCode = text;
            _checkInput();
          },
          onSendCode: () async {
            final receiveAddress = _inputMobile;
            if (receiveAddress.isNullOrEmpty) {
              XCMToast.warning(context.l10n().toast_input_phone);
              return null;
            } else {
              MSXGt4Utils().verify((value) {
                _completer?.complete(value);
                _completer = null;
              });
              var value = await (_completer ??= Completer()).future;
              return MSXSendCodeDTO(
                codeType: widget.faBizType.codeType ?? '',
                puzzleValidateString: value,
                countryCode: _inputCountry?.code,
                receiveAddress: receiveAddress,
                faCheckId: widget.faCheckId,
              );
            }
          },
        ));
        break;
      case MSXFaBizType.bindEmail:
      case MSXFaBizType.changeEmail:
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.email,
          title: widget.faBizType == MSXFaBizType.changeEmail
              ? context.l10n().tfa_new_email
              : context.l10n().wallet_withdraw_email,
          hintText: context.l10n().toast_input_email,
          onChanged: (text) {
            _inputEmail = text;
            _checkInput();
          },
        ));
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.emailCode,
          title: widget.faBizType == MSXFaBizType.changeEmail
              ? context.l10n().tfa_reset_email_tips
              : context.l10n().input_email_code_hint,
          hintText: context.l10n().toast_input_code,
          onChanged: (text) {
            _inputEmailCode = text;
            _checkInput();
          },
          onSendCode: () async {
            final receiveAddress = _inputEmail;
            if (receiveAddress.isNullOrEmpty) {
              XCMToast.warning(context.l10n().toast_input_email);
              return null;
            } else {
              return MSXSendCodeDTO(
                codeType: widget.faBizType.codeType ?? '',
                msgType: 2,
                receiveAddress: receiveAddress,
                faCheckId: widget.faCheckId,
              );
            }
          },
        ));
        break;
      case MSXFaBizType.changePassword:
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.password,
          title: context.l10n().tfa_old_pwd,
          hintText: context.l10n().tfa_input_old_loginpwd,
          onChanged: (text) {
            _oldPassword = text;
            _checkInput();
          },
        ));
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.password,
          title: context.l10n().tfa_new_pwd,
          hintText: context.l10n().safety_toast_new_login_pwd,
          isNeedCheckPassword: true,
          onChanged: (text) {
            _newPassword = text;
            _checkInput();
          },
        ));
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.password,
          title: context.l10n().tfa_confirm_new_pwd,
          hintText: context.l10n().safety_toast_new_login_pwd,
          isNeedCheckPassword: true,
          onChanged: (text) {
            _reNewPassword = text;
            _checkInput();
          },
        ));
        break;
      default:
        break;
    }

    // list.addAll(_faAuthItemWidgets(context));

    switch (widget.faBizType) {
      case MSXFaBizType.bindGa:
      case MSXFaBizType.bindSubAccountGa:
      // case MSXFaBizType.unbindGa:
      // case MSXFaBizType.unbindSubAccountGa:
      case MSXFaBizType.changeSubAccountGa:
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.googleCode,
          title: context.l10n().ga_verify,
          hintText: context.l10n().login_safety_input_google_code,
          onChanged: (text) {
            _inputGoogleCode = text;
            _checkInput();
          },
        ));
        break;
      default:
        break;
    }

    return Wrap(
      runSpacing: 24,
      children: list,
    );
  }

  /// 2FA验证项 widgets
  // List<Widget> _faAuthItemWidgets(BuildContext context) {
  //   var list = <Widget>[];
  //   final tag = '(${context.l10n().account_main_account})';
  //   final isSubAccount = widget.faBizType == MSXFaBizType.bindSubAccountGa ||
  //       widget.faBizType == MSXFaBizType.unbindSubAccountGa;
  //   for (var item in widget.faAuthItems) {
  //     switch (item.validateItemType) {
  //       case MSXValidateItemType.email:
  //         list.add(MSXSecurityCenterInputWidget(
  //           inputType: MSXSecurityCenterInputType.emailCode,
  //           title: context
  //                   .l10n()
  //                   .tfa_input_email_code_received
  //                   .format([item.account ?? '']) +
  //               (isSubAccount ? tag : ''),
  //           hintText: context.l10n().toast_input_code,
  //           onChanged: (text) {
  //             _emailCode = text;
  //             _checkInput();
  //           },
  //           onSendCode: () async {
  //             return MSXSendCodeDTO(
  //               codeType: item.codeType ?? '',
  //               msgType: 2,
  //               faCheckId: widget.faCheckId,
  //             );
  //           },
  //         ));
  //         break;
  //       case MSXValidateItemType.mobile:
  //         list.add(MSXSecurityCenterInputWidget(
  //           inputType: MSXSecurityCenterInputType.mobileCode,
  //           title: context
  //                   .l10n()
  //                   .tfa_input_phone_code_received
  //                   .format([item.account ?? '']) +
  //               (isSubAccount ? tag : ''),
  //           hintText: context.l10n().toast_input_code,
  //           onChanged: (text) {
  //             _mobileCode = text;
  //             _checkInput();
  //           },
  //           onSendCode: () async {
  //             return MSXSendCodeDTO(
  //               codeType: item.codeType ?? '',
  //               faCheckId: widget.faCheckId,
  //             );
  //           },
  //         ));
  //         break;
  //       case MSXValidateItemType.ga:
  //         list.add(MSXSecurityCenterInputWidget(
  //           inputType: MSXSecurityCenterInputType.googleCode,
  //           title: context.l10n().ga_verify + (isSubAccount ? tag : ''),
  //           hintText: context.l10n().login_safety_input_google_code,
  //           onChanged: (text) {
  //             _googleCode = text;
  //             _checkInput();
  //           },
  //         ));
  //         break;
  //       default:
  //         break;
  //     }
  //   }
  //   return list;
  // }

  /// 底部提交按钮
  Widget _submitWidget(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXRoundedButton(
          context.l10n().submint,
          onPressed: () {
            if (_submitEnable) {
              FocusScope.of(context).unfocus();
              _onSubmit();
            }
          },
          height: MSXUIConstants.px_48,
          borderRadius: MSXUIConstants.px_8,
          // textColor: context.cvColors().textWhite,
          backgroundColor: _submitEnable
              ? context.cvColors().main
              : context.cvColors().buttonDisabledColor,
        ),
        const SizedBox(height: 20),
        Offstage(
          offstage: widget.faBizType.isReset,
          child: InkWell(
            onTap: () {
              MSXSecurityCenterRouters.goResetFaItemMainPage(context,
                  faCheckId: widget.faCheckId);
            },
            child: Text(
              context.l10n().tfa_security_unavailable,
              style: context.font15().copyWith(color: context.cvColors().main),
            ),
          ),
        ),
      ],
    );
  }

  /// 输入情况检测
  void _checkInput() {
    var dataResult = false;
    switch (widget.faBizType) {
      case MSXFaBizType.bindMobile:
      case MSXFaBizType.changeMobile:
        dataResult = _inputCountry?.id != null &&
            _inputMobile.isNotNullOrEmpty &&
            _inputMobileCode?.length == 6;
        break;
      case MSXFaBizType.bindEmail:
      case MSXFaBizType.changeEmail:
        dataResult =
            _inputEmail.isNotNullOrEmpty && _inputEmailCode?.length == 6;
        break;
      case MSXFaBizType.changePassword:
        // 密码规则检测
        dataResult = _newPassword.isNotNullOrEmpty &&
            MSXJCRegexp.loginPassword.regexp.hasMatch(_newPassword!) &&
            _reNewPassword.isNotNullOrEmpty &&
            MSXJCRegexp.loginPassword.regexp.hasMatch(_reNewPassword!);
        break;
      case MSXFaBizType.bindGa:
      case MSXFaBizType.bindSubAccountGa:
      case MSXFaBizType.unbindSubAccountGa:
        dataResult = _inputGoogleCode?.length == 6;
        break;
      default:
        dataResult = true;
        break;
    }

    var faCheckResults = <bool>[];
    for (var item in widget.faAuthItems) {
      switch (item.validateItemType) {
        case MSXValidateItemType.email:
          faCheckResults.add(_emailCode?.length == 6);
          break;
        case MSXValidateItemType.mobile:
          // faCheckResults.add(_mobileCode?.length == 6);
          break;
        // case MSXValidateItemType.ga:
        //   faCheckResults.add(_googleCode?.length == 6);
        //   break;
        default:
          break;
      }
    }
    final faCheckResult =
        widget.faResultId != null ? true : !faCheckResults.contains(false);
    setState(() {
      _submitEnable = dataResult && faCheckResult;
    });
  }

  /// 提交
  void _onSubmit() {
    switch (widget.faBizType) {
      case MSXFaBizType.bindMobile:
      case MSXFaBizType.changeMobile:
        // 手机规则检测
        final mobile = _inputMobile;
        if (mobile.isNullOrEmpty ||
            MSXJCRegexp.phone.regexp.hasMatch(mobile!) == false) {
          XCMToast.error(MSXJCRegexp.phone.regexpWarning(context));
          return;
        }
        break;
      case MSXFaBizType.bindEmail:
      case MSXFaBizType.changeEmail:
        // 邮箱规则检测
        final email = _inputEmail;
        if (email.isNullOrEmpty ||
            MSXJCRegexp.email.regexp.hasMatch(email!) == false) {
          XCMToast.error(MSXJCRegexp.email.regexpWarning(context));
          return;
        }
        break;
      case MSXFaBizType.changePassword:
        // 确认密码校对
        if (_newPassword != _reNewPassword) {
          XCMToast.error(context.l10n().password_different_error);
          return;
        }
        break;
      default:
        break;
    }
    final faResultId = widget.faResultId;
    if (faResultId != null) {
      _onRequest(faResultId);
    } else {
      MSXLoading.show();
      _repository
          .getFaResult(
              faBizType: widget.faBizType.value,
              faCheckId: widget.faCheckId,
              emailCode: _emailCode,
              googleCode: _googleCode,
              mobileCode: _mobileCode)
          .then((value) {
        if (value != null) {
          _onRequest(value);
        } else {
          MSXLoading.dismiss();
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    }
  }

  /// 发送请求
  void _onRequest(String faResultId) {
    switch (widget.faBizType) {
      case MSXFaBizType.bindMobile:
      case MSXFaBizType.changeMobile:
        _bindMobile(faResultId);
        break;
      case MSXFaBizType.bindEmail:
      case MSXFaBizType.changeEmail:
        _bindEmail(faResultId);
        break;
      case MSXFaBizType.changePassword:
        _changePassword(faResultId);
        break;
      case MSXFaBizType.bindGa:
      case MSXFaBizType.bindSubAccountGa:
        _bindGa(faResultId);
        break;
      case MSXFaBizType.unbindGa:
      case MSXFaBizType.unbindSubAccountGa:
        _unbindGa(faResultId);
        break;
      case MSXFaBizType.changeSubAccountGa:
        _updateGa(faResultId);
        break;
      case MSXFaBizType.resetGa:
      case MSXFaBizType.notLoginResetGa:
        MSXLoading.dismiss();
        if (widget.isAnswer == 1) {
          // 答题
          MSXSecurityCenterRouters.goResetFaItemAnswerPage(
            context,
            faBizType: widget.faBizType,
            faResultId: faResultId,
            faCheckId: widget.faCheckId,
          );
        } else {
          // 不答题
          MSXSecurityCenterRouters.goResetFaItemKycPage(
            context,
            faBizType: widget.faBizType,
            faResultId: faResultId,
            faCheckId: widget.faCheckId,
          );
        }
        break;
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.resetGaEmail:
      case MSXFaBizType.resetGaMobile:
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetEmail:
      case MSXFaBizType.notLoginResetMobile:
      case MSXFaBizType.notLoginResetEmailMobile:
      case MSXFaBizType.notLoginResetGaEmail:
      case MSXFaBizType.notLoginResetGaMobile:
      case MSXFaBizType.notLoginResetGaMobileEmail:
        MSXLoading.dismiss();
        //  重置
        MSXSecurityCenterRouters.goResetFaItemSetPage(
          context,
          faBizType: widget.faBizType,
          faResultId: faResultId,
          faCheckId: widget.faCheckId,
          isAnswer: widget.isAnswer,
        );
        break;
      default:
        break;
    }
  }

  /// 绑定/更换手机
  void _bindMobile(String faResultId) {
    final mobile = _inputMobile;
    final mobileCode = _inputMobileCode;
    final countryId = _inputCountry?.id.toString();
    if (mobile != null && mobileCode != null && countryId != null) {
      final request = widget.faBizType == MSXFaBizType.bindMobile
          ? _repository.bindMobile(
              faResultId: faResultId,
              mobile: mobile,
              mobileCode: mobileCode,
              countryId: countryId,
            )
          : _repository.updateBindMobile(
              faResultId: faResultId,
              mobile: mobile,
              mobileCode: mobileCode,
              countryId: countryId,
            );
      request.then((value) {
        MSXLoading.dismiss();
        if (widget.faBizType == MSXFaBizType.bindMobile) {
          XCMToast.success(context.l10n().tfa_bindPhone_ok);
          MSXUserInfoManager().getUserInfoFromApi();
          context.popHybrid();
        } else {
          XCMToast.success(context.l10n().tfa_updatePhone_ok);
          MSXUserCenterRepository().logoutClearData();
          MSXUserInfoManager().clearUserInfo();
          eventBus.fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true));
          context.popToRoot();
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      MSXLoading.dismiss();
    }
  }

  /// 绑定/更换邮箱
  void _bindEmail(String faResultId) {
    final email = _inputEmail;
    final emailCode = _inputEmailCode;
    if (email != null && emailCode != null) {
      final request = widget.faBizType == MSXFaBizType.bindEmail
          ? _repository.bindEmail(
              faResultId: faResultId, email: email, emailCode: emailCode)
          : _repository.updateBindEmail(
              faResultId: faResultId, email: email, emailCode: emailCode);
      request.then((value) {
        MSXLoading.dismiss();
        if (widget.faBizType == MSXFaBizType.bindEmail) {
          XCMToast.success(context.l10n().tfa_bindEmail_ok);
          MSXUserInfoManager().getUserInfoFromApi();
          context.popHybrid();
        } else {
          XCMToast.success(context.l10n().tfa_updateEmail_ok);
          MSXUserCenterRepository().logoutClearData();
          MSXUserInfoManager().clearUserInfo();
          eventBus.fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true));
          context.popToRoot();
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      MSXLoading.dismiss();
    }
  }

  /// 修改密码
  void _changePassword(String faResultId) {
    final oldPassword = _oldPassword;
    final newPassword = _newPassword;
    if (oldPassword != null && newPassword != null) {
      _repository
          .updatePasswd(
              faResultId: faResultId,
              oldPassword: oldPassword,
              newPassword: newPassword)
          .then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().tfa_new_updatePwd_ok);
        MSXUserCenterRepository().logoutClearData();
        context.popToRoot();
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      MSXLoading.dismiss();
    }
  }

  /// 更改谷歌
  void _updateGa(String faResultId) {
    final googleSecret = widget.googleSecret;
    final googleCode = _inputGoogleCode;
    if (googleSecret != null && googleCode != null) {
      final request = _repository.subAccountUpdateGoogle(
              faResultId: faResultId,
              googleSecret: googleSecret,
              googleCode: googleCode);
      request.then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().tfa_update_google_tip);
        MSXUserInfoManager().getUserInfoFromApi();
        context.popUntil(MSXSecurityCenterRouters.faItemManagement);
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      MSXLoading.dismiss();
    }
  }

  /// 绑定谷歌
  void _bindGa(String faResultId) {
    final googleSecret = widget.googleSecret;
    final googleCode = _inputGoogleCode;
    if (googleSecret != null && googleCode != null) {
      final request = widget.faBizType == MSXFaBizType.bindGa
          ? _repository.bindGoogleAuth(
              faResultId: faResultId,
              googleSecret: googleSecret,
              googleCode: googleCode)
          : _repository.subAccountBindGoogle(
              faResultId: faResultId,
              googleSecret: googleSecret,
              googleCode: googleCode);
      request.then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().tfa_bindGoogle_ok);
        MSXUserInfoManager().getUserInfoFromApi();
        context.popUntil(MSXSecurityCenterRouters.faItemManagement);
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    } else {
      MSXLoading.dismiss();
    }
  }

  /// 解绑谷歌
  void _unbindGa(String faResultId) {
    Future<dynamic>? request;
    if (widget.faBizType == MSXFaBizType.unbindGa) {
      request = _repository.unBindGoogleAuth(faResultId: faResultId);
    } else {
      final googleCode = _inputGoogleCode;
      if (googleCode != null) {
        request = _repository.subAccountUnbindGoogle(
            faResultId: faResultId, googleCode: googleCode);
      }
    }
    request?.then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().unbind_success);
      MSXSecurityCenterRouters.goGoogleAuthenticatorSecretKeyPage(context,
          isReplace: true, faResultId: faResultId, faBizType: widget.faBizType);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
