import 'dart:async';

import 'package:flutter/services.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_user_center/msx_model/msx_link_account_event_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_password_form.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_warning_banner.dart';

class MSXSecurityFaItemCheckHelper {
  /// 获取验证项
  static void getCheckItem(BuildContext context,
      {required MSXFaBizType faBizType, String? googleSecret, bool? ga}) {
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
              MSXSecurityCenterRouters.goGoogleAuthDownloadPage(context,
                  faResultId: faResultId);
            } else if (faBizType == MSXFaBizType.resetGa ||
                faBizType == MSXFaBizType.bindSubAccountGa ||
                faBizType == MSXFaBizType.changeSubAccountGa) {
              MSXSecurityCenterRouters.goGoogleAuthenticatorSecretKeyPage(
                  context,
                  faResultId: faResultId,
                  faBizType: faBizType,
                  isBind: faBizType == MSXFaBizType.bindSubAccountGa);
            } else if (faBizType == MSXFaBizType.bindThirdAccount ||
                faBizType == MSXFaBizType.unbindThirdAccount) {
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

/// 安全验证项检查页面
///
/// 统一处理常规业务发起时需要的 2FA 身份验证场景，包括：
/// - 绑定/更改手机 (bindMobile/changeMobile)
/// - 绑定/更改邮箱 (bindEmail/changeEmail)
/// - 更改登录密码 (changePassword)
/// - 绑定/更改谷歌验证器 (bindGa/changeSubAccountGa)
/// - 重置安全验证项流程中的身份验证 (resetEmail/resetMobile/resetGa 等，
///   由重置确认页在有可用验证项时进入，useLargeTitle=1 显示大标题)
///
/// 通过 [faBizType] 参数区分不同业务类型，验证通过后根据类型执行对应的绑定/更改/重置逻辑。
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
    this.verifyChallenge,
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

  /// 可选注入人机验证执行器（用于单元测试隔离 WebView）
  final Future<MSXLoginChallenge?> Function()? verifyChallenge;

  @override
  State<MSXSecurityFaItemCheckPage> createState() =>
      MSX_SecurityFaItemCheckPageState();
}

class MSX_SecurityFaItemCheckPageState
    extends State<MSXSecurityFaItemCheckPage> {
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

  /// 密码是否有效（由 MSXAuthPasswordForm 回调）
  bool _passwordValid = false;

  /// 邮箱验证码
  String? _emailCode;

  /// 手机验证码
  String? _mobileCode;

  /// 谷歌验证码
  String? _googleCode;

  /// 重置流程：邮箱验证码 pinput（6位方格输入框）
  final _emailPinKey = GlobalKey<MSXPinputExampleState>();

  /// 重置流程：谷歌验证码 pinput（6位方格输入框）
  final _googlePinKey = GlobalKey<MSXPinputExampleState>();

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
      default:
        // 重置流程合并进本页：重置流程类型显示“安全验证”大标题，其余类型保持空标题
        title =
            widget.faBizType.isResetFlow ? context.l10n().security_auth : '';
        break;
    }
    return title;
  }

  String _getWarningText(BuildContext context) {
    switch (widget.faBizType) {
      case MSXFaBizType.changeEmail:
        return context.l10n().reset_confirm_tip;
      case MSXFaBizType.changePassword:
        return context.l10n().auth_reset_warning;
      default:
        return context.l10n().tfa_google_update_tips;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        appBar: const MSXJCAppBar(title: ' '),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      MSXUIConstants.px_16,
                      MSXUIConstants.px_5,
                      MSXUIConstants.px_16,
                      MSXUIConstants.px_5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getTitle(context),
                        style: context.cvColors().textFirst.s28W500,
                      ),
                    ],
                  ),
                ),
                // 统一使用 MSXResetWarningBanner 样式展示业务警示条：
                // 重置流程不显示；
                // 常规业务传入 _getWarningText，保持原有各业务类型的文案逻辑不变。
                 if(!widget.faBizType.isResetFlow)  
                 Padding(
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
                  child: MSXResetWarningBanner(
                    message: widget.faBizType.isResetFlow
                        ? null
                        : _getWarningText(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.px_16),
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
    );
  }

  /// 输入框
  Widget _inputWidget(BuildContext context) {
    if (widget.faBizType == MSXFaBizType.changeEmail) {
      return _buildChangeEmailInputWidget(context);
    }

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
              final challenge = await (widget.verifyChallenge ??
                  () => MSXGt4Utils().verifyChallenge())();
              if (!mounted || challenge == null) return null;
              return MSXSendCodeDTO(
                codeType: widget.faBizType.codeType ?? '',
                puzzleValidateString: challenge.certificate,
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
              // 绑定或更换邮箱向新邮箱发送验证码前触发阿里云滑块验证，未通过则阻断发码
              final challenge = await (widget.verifyChallenge ??
                  () => MSXGt4Utils().verifyChallenge())();
              if (!mounted || challenge == null) return null;
              return MSXSendCodeDTO(
                codeType: widget.faBizType.codeType ?? '',
                msgType: 2,
                puzzleValidateString: challenge.certificate,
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
        list.add(MSXAuthPasswordForm(
          passwordTitle: context.l10n().safety_new_login_pwd,
          confirmationTitle: context.l10n().tfa_confirm_new_pwd,
          onChanged: (password, valid) {
            _newPassword = password;
            _passwordValid = valid;
            _checkInput();
          },
        ));
        break;
      default:
        break;
    }

    list.addAll(_faAuthItemWidgets(context));

    switch (widget.faBizType) {
      case MSXFaBizType.bindGa:
      case MSXFaBizType.bindSubAccountGa:
      // case MSXFaBizType.unbindGa:
      // case MSXFaBizType.unbindSubAccountGa:
      case MSXFaBizType.changeSubAccountGa:
        list.add(MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.googleCode,
          title: context.l10n().tfa_ga_code_label,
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

  // 更改邮箱区域：按照设计稿拆分标题、邮箱输入框和验证码输入框，保留原有校验回调。
  Widget _buildChangeEmailInputWidget(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.email,
          title: context.l10n().tfa_new_email,
          hintText: context.l10n().toast_input_email,
          onChanged: (text) {
            _inputEmail = text;
            _checkInput();
          },
        ),
        const SizedBox(height: 24),
        // 更改邮箱表单的验证码提示为“请输入新邮箱收到的6位验证码”；
        // “已发送至”富文本只用于重置流程中地址已知的验证项（_faAuthItemWidgets）
        MSXSecurityCenterInputWidget(
          inputType: MSXSecurityCenterInputType.emailCode,
          title: context.l10n().tfa_reset_email_tips,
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
            }
            // 更换邮箱向新邮箱发送验证码前触发阿里云滑块验证，未通过则阻断发码
            final challenge = await (widget.verifyChallenge ??
                () => MSXGt4Utils().verifyChallenge())();
            if (!mounted || challenge == null) return null;
            return MSXSendCodeDTO(
              codeType: widget.faBizType.codeType ?? '',
              msgType: 2,
              puzzleValidateString: challenge.certificate,
              receiveAddress: receiveAddress,
              faCheckId: widget.faCheckId,
            );
          },
          countdownSuffix: context.l10n().msx_pay_retry,
          countdownTextColor: context.cvColors().textDisable,
        ),
      ],
    );
  }

  /// 邮箱验证码标签：按设计稿显示“已发送至 + 邮箱（下划线）+ 垃圾邮件提示”
  ///
  /// 不使用 EasyRichText：其 targetString 按正则解析，脱敏邮箱中的
  /// `*` 等特殊字符会导致 FormatException，这里按子串位置手动拆分 TextSpan
  Widget _emailCodeTitleWidget(BuildContext context, String account) {
    final emailStyle = context.font13().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: FontWeight.w500,
          decoration: TextDecoration.underline,
        );
    final normalStyle = context
        .font13()
        .copyWith(color: context.cvColors().textSecond, height: 1.4);
    final text = context.l10n().tfa_email_code_sent_tips.format([account]);
    // 邮箱为空或未命中时退化为纯文本，避免异常展示
    final emailIndex = account.isNotEmpty ? text.indexOf(account) : -1;
    if (emailIndex < 0) {
      return Text(text, style: normalStyle);
    }
    return Text.rich(
      TextSpan(
        style: normalStyle,
        children: [
          TextSpan(text: text.substring(0, emailIndex)),
          TextSpan(text: account, style: emailStyle),
          TextSpan(text: text.substring(emailIndex + account.length)),
        ],
      ),
    );
  }

  /// 2FA验证项 widgets：重置流程带入当前可用的验证项时，渲染对应验证码输入框
  ///
  /// 重置流程（isResetFlow）下邮箱和谷歌验证码改为 6 位格子输入框（MSXPinputExample），
  /// 与"添加谷歌验证器"等页面保持一致；手机验证码输入框保持原有样式不变。
  List<Widget> _faAuthItemWidgets(BuildContext context) {
    var list = <Widget>[];
    final tag = '(${context.l10n().account_main_account})';
    final isSubAccount = widget.faBizType == MSXFaBizType.bindSubAccountGa ||
        widget.faBizType == MSXFaBizType.unbindSubAccountGa;
    final isResetFlow = widget.faBizType.isResetFlow;

    for (var item in widget.faAuthItems) {
      switch (item.validateItemType) {
        case MSXValidateItemType.email:
          if (isResetFlow) {
            // 重置流程：邮箱验证码使用 6 位格子输入框 + 独立发送按钮行
            list.add(_buildResetEmailCodeWidget(context, item));
          } else {
            // 常规业务：保持原有带标题富文本的行内输入框
            list.add(MSXSecurityCenterInputWidget(
              inputType: MSXSecurityCenterInputType.emailCode,
              titleWidget: _emailCodeTitleWidget(context, item.account ?? ''),
              hintText: context.l10n().toast_input_code,
              onChanged: (text) {
                _emailCode = text;
                _checkInput();
              },
              onSendCode: () async {
                return MSXSendCodeDTO(
                  codeType: item.codeType ?? '',
                  msgType: 2,
                  faCheckId: widget.faCheckId,
                );
              },
            ));
          }
          break;
        case MSXValidateItemType.mobile:
          // 手机验证码：两种场景均使用原有行内输入框
          list.add(MSXSecurityCenterInputWidget(
            inputType: MSXSecurityCenterInputType.mobileCode,
            title: context
                    .l10n()
                    .tfa_input_phone_code_received
                    .format([item.account ?? '']) +
                (isSubAccount ? tag : ''),
            hintText: context.l10n().toast_input_code,
            onChanged: (text) {
              _mobileCode = text;
              _checkInput();
            },
            onSendCode: () async {
              return MSXSendCodeDTO(
                codeType: item.codeType ?? '',
                faCheckId: widget.faCheckId,
              );
            },
          ));
          break;
        case MSXValidateItemType.ga:
          if (isResetFlow) {
            // 重置流程：谷歌验证码使用 6 位格子输入框 + 粘贴按钮行
            list.add(_buildResetGoogleCodeWidget(context, isSubAccount ? tag : ''));
          } else {
            // 常规业务：保持原有行内输入框
            list.add(MSXSecurityCenterInputWidget(
              inputType: MSXSecurityCenterInputType.googleCode,
              title: context.l10n().tfa_ga_code_label + (isSubAccount ? tag : ''),
              hintText: context.l10n().login_safety_input_google_code,
              onChanged: (text) {
                _googleCode = text;
                _checkInput();
              },
            ));
          }
          break;
        default:
          break;
      }
    }
    return list;
  }

  /// 重置流程：邮箱验证码 6 位格子输入框区域
  ///
  /// 布局参考 MSXSecurityAuthenticationCodeMainPage._buildResendAndPasteRow：
  /// 标题 → 格子输入框 → 操作行（左侧倒计时/重新发送，右侧粘贴）。
  Widget _buildResetEmailCodeWidget(BuildContext context, MSXFaAuthItem item) {
    final sendCodeKey = GlobalKey<MSX_SendCodeWidgetState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 标题：带下划线的已发送邮箱地址
        _emailCodeTitleWidget(context, item.account ?? ''),
        const SizedBox(height: 38),
        // 6 位格子输入框
        MSXPinputExample(
          key: _emailPinKey,
          onChanage: (value) {
            _emailCode = value;
            _checkInput();
          },
          onCompleted: (value) {
            _emailCode = value;
            _checkInput();
          },
        ),
        // 操作行：左侧倒计时/重新发送，右侧粘贴（参考 MSXSecurityAuthenticationCodeMainPage）
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 左侧：发送/重新发送 + 倒计时，由 MSX_SendCodeWidget 统一管理倒计时状态
              MSX_SendCodeWidget(
                key: sendCodeKey,
                onSendCode: () async {
                  return MSXSendCodeDTO(
                    codeType: item.codeType ?? '',
                    msgType: 2,
                    faCheckId: widget.faCheckId,
                  );
                },
              ),
              // 右侧：粘贴按钮
              InkWell(
                onTap: () async {
                  final text = (await Clipboard.getData(Clipboard.kTextPlain))
                      ?.text
                      ?.trim();
                  if (text != null && RegExp(r'^\d{6}$').hasMatch(text)) {
                    _emailPinKey.currentState?.pasteFromButton(text);
                    _emailCode = text;
                    _checkInput();
                  }
                },
                child: Text(
                  context.l10n().paste,
                  style: context
                      .font15()
                      .copyWith(color: context.cvColors().textBrand),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 重置流程：谷歌验证码 6 位格子输入框区域
  ///
  /// 布局参考"添加谷歌验证器"页：标题 → 格子输入框 → 粘贴按钮行（右对齐）。
  Widget _buildResetGoogleCodeWidget(BuildContext context, String tag) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 标题
        Text(
          context.l10n().tfa_ga_code_label + tag,
          style: context.font13().copyWith(color: context.cvColors().textFirst),
        ),
        const SizedBox(height: 38),
        // 6 位格子输入框
        MSXPinputExample(
          key: _googlePinKey,
          onChanage: (value) {
            _googleCode = value;
            _checkInput();
          },
          onCompleted: (value) {
            _googleCode = value;
            _checkInput();
          },
        ),
        // 粘贴按钮（右对齐）
        Align(
          alignment: Alignment.centerRight,
          child: InkWell(
            onTap: () async {
              final text =
                  (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
              if (text != null && RegExp(r'^\d{6}$').hasMatch(text)) {
                _googlePinKey.currentState?.pasteFromButton(text);
                _googleCode = text;
                _checkInput();
              }
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.l10n().paste,
                style: context
                    .font13()
                    .copyWith(color: context.cvColors().textBrand),
              ),
            ),
          ),
        ),
      ],
    );
  }



  /// 底部提交按钮
  Widget _submitWidget(BuildContext context) {
    final buttonText = widget.faBizType == MSXFaBizType.changeEmail
        ? context.l10n().confirm
        : context.l10n().submint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        msxAuthButton(
          context,
          buttonText,
          enable: _submitEnable,
          onTap: _submitEnable
              ? () {
                  FocusScope.of(context).unfocus();
                  _onSubmit();
                }
              : null,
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
              style: context
                  .font15()
                  .copyWith(color: context.cvColors().textBrand),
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
        // 旧密码非空且新密码有效（由 MSXAuthPasswordForm 校验强度和一致性）
        dataResult = _oldPassword.isNotNullOrEmpty && _passwordValid;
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
          faCheckResults.add(_mobileCode?.length == 6);
          break;
        case MSXValidateItemType.ga:
          faCheckResults.add(_googleCode?.length == 6);
          break;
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
        // MSXAuthPasswordForm 已校验密码强度和一致性，无需额外检查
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
          eventBus
              .fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true));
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
          eventBus
              .fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true));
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
      MSXLoading.show();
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
