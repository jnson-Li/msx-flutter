import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_warning_banner.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';

class MSXResetFaItemSetPage extends StatefulWidget {
  const MSXResetFaItemSetPage({
    super.key,
    required this.faBizType,
    required this.faCheckId,
    required this.faResultId,
    this.isAnswer,
    this.verifyChallenge,
  });

  final MSXFaBizType faBizType;
  final String faCheckId;
  final String faResultId;
  final int? isAnswer;

  /// 可选注入人机验证执行器（用于单元测试隔离 WebView）
  final Future<MSXLoginChallenge?> Function()? verifyChallenge;

  @override
  State<MSXResetFaItemSetPage> createState() => MSX_ResetFaItemSetPageState();
}

class MSX_ResetFaItemSetPageState extends State<MSXResetFaItemSetPage> {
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

  /// 是否可提交
  bool _submitEnable = false;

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
    // 底部随键盘弹起时补充工具栏高度，避免输入框被键盘遮挡
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom > 0
              ? kKeyboardToolsHeight
              : 0),
      child: GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Scaffold(
          appBar: const MSXJCAppBar(title: ' '),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 顶部区域：按业务类型显示“重置邮箱/重置手机”等大标题 + 24 小时交易限制警告条
                _titleWidget(context),
                const MSXResetWarningBanner(),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      _inputWidget(context),
                      const SizedBox(height: 40),
                      // 下一步：校验通过后提交 resetFaItemAuth 进入答题/KYC 环节
                      MSXCommonButton(
                        context.l10n().copytrade_next_step,
                        height: 48,
                        borderRadius: 24,
                        btnStyle: MSXCommonButtonStyle.black,
                        onTap: _onNext,
                        enable: _submitEnable,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 大标题：按重置业务类型选用多语言文案，组合重置类型统一使用“重置安全验证”
  Widget _titleWidget(BuildContext context) {
    String title;
    switch (widget.faBizType) {
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.notLoginResetEmail:
        title = context.l10n().tfa_resetEmail;
        break;
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.notLoginResetMobile:
        title = context.l10n().reset_phone;
        break;
      default:
        title = context.l10n().tfa_reset_auth;
        break;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Text(
        title,
        style: context.font28().copyWith(fontWeight: FontWeight.w500),
      ),
    );
  }

  /// 输入框
  Widget _inputWidget(BuildContext context) {
    var list = <Widget>[];
    if (_mobileIsVisible) {
      list.addAll(_mobileWidget(context));
    }
    if (_emailIsVisible) {
      list.addAll(_emailWidget(context));
    }
    return Wrap(
      runSpacing: 24,
      children: list,
    );
  }

  /// 是否需要手机
  bool get _mobileIsVisible {
    switch (widget.faBizType) {
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.resetGaMobile:
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetMobile:
      case MSXFaBizType.notLoginResetEmailMobile:
      case MSXFaBizType.notLoginResetGaMobile:
      case MSXFaBizType.notLoginResetGaMobileEmail:
        return true;
      default:
        return false;
    }
  }

  /// 手机设置 widget
  List<Widget> _mobileWidget(BuildContext context) {
    return [
      MSXSecurityCenterInputWidget(
        inputType: MSXSecurityCenterInputType.mobile,
        title: context.l10n().new_phone_no,
        hintText: context.l10n().toast_input_phone,
        onChanged: (text) {
          _inputMobile = text;
          _checkInput();
        },
        onCountryChanged: (country) {
          _inputCountry = country;
          _checkInput();
        },
      ),
      MSXSecurityCenterInputWidget(
        inputType: MSXSecurityCenterInputType.mobileCode,
        title: context.l10n().tfa_reset_phone_code_title,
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
      ),
    ];
  }

  /// 是否需要邮箱
  bool get _emailIsVisible {
    switch (widget.faBizType) {
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.resetGaEmail:
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetEmail:
      case MSXFaBizType.notLoginResetEmailMobile:
      case MSXFaBizType.notLoginResetGaEmail:
      case MSXFaBizType.notLoginResetGaMobileEmail:
        return true;
      default:
        return false;
    }
  }

  /// 邮箱设置 widget
  List<Widget> _emailWidget(BuildContext context) {
    return [
      MSXSecurityCenterInputWidget(
        inputType: MSXSecurityCenterInputType.email,
        title: context.l10n().tfa_new_email,
        hintText: context.l10n().toast_input_email,
        onChanged: (text) {
          _inputEmail = text;
          _checkInput();
        },
      ),
      MSXSecurityCenterInputWidget(
        inputType: MSXSecurityCenterInputType.emailCode,
        title: context.l10n().tfa_reset_email_code_title,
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
            // 重置安全项向新邮箱发送验证码前触发阿里云滑块验证，未通过则阻断发码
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
      ),
    ];
  }

  /// 输入情况检测
  void _checkInput() {
    var mobileResult = true;
    var emailResult = true;
    if (_mobileIsVisible) {
      mobileResult = _inputCountry?.id != null &&
          _inputMobile.isNotNullOrEmpty &&
          _inputMobileCode?.length == 6;
    }
    if (_emailIsVisible) {
      emailResult =
          _inputEmail.isNotNullOrEmpty && _inputEmailCode?.length == 6;
    }

    setState(() {
      _submitEnable = mobileResult && emailResult;
    });
  }

  /// 下一步
  void _onNext() {
    if (!_submitEnable) return;
    FocusScope.of(context).unfocus();
    MSXLoading.show();
    MSXSecurityCenterRepository()
        .resetFaItemAuth(
      faResultId: widget.faResultId,
      mobile: _inputMobile,
      mobileCode: _inputMobileCode,
      email: _inputEmail,
      emailCode: _inputEmailCode,
      faBizType: widget.faBizType.value,
      countryId: _inputCountry?.id?.toString(),
    )
        .then((value) {
      MSXLoading.dismiss();
      if (widget.isAnswer == 1) {
        // 答题
        MSXSecurityCenterRouters.goResetFaItemAnswerPage(
          context,
          faBizType: widget.faBizType,
          faResultId: widget.faResultId,
          faCheckId: widget.faCheckId,
          faResetAuthId: value,
        );
      } else {
        // 不答题
        MSXSecurityCenterRouters.goResetFaItemKycPage(
          context,
          faBizType: widget.faBizType,
          faResultId: widget.faResultId,
          faCheckId: widget.faCheckId,
          faResetAuthId: value,
        );
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
