import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 谷歌认证器绑定和更换的第二步：输入新认证器生成的验证码。
class MSXGoogleAuthenticatorVerificationArguments {
  const MSXGoogleAuthenticatorVerificationArguments({
    required this.faResultId,
    required this.isBind,
    required this.faBizType,
    required this.secretKey,
  });

  final String faResultId;
  final bool isBind;
  final MSXFaBizType faBizType;
  final String secretKey;
}

class MSXGoogleAuthenticatorVerificationPage extends StatefulWidget {
  const MSXGoogleAuthenticatorVerificationPage({
    super.key,
    required this.arguments,
  });

  final MSXGoogleAuthenticatorVerificationArguments arguments;

  @override
  State<MSXGoogleAuthenticatorVerificationPage> createState() =>
      MSXGoogleAuthenticatorVerificationPageState();
}

class MSXGoogleAuthenticatorVerificationPageState
    extends State<MSXGoogleAuthenticatorVerificationPage> {
  final _repository = MSXSecurityCenterRepository();
  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();
  String? _inputGoogleCode;

  // 验证码区域：输入完整 6 位验证码后才允许提交新的认证器配置。
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _pageTitle(context),
                style: context.cvColors().textFirst.s24W700,
              ),
              const SizedBox(height: 10),
              Text(
                context.l10n().tfa_input_six_v_code,
                style: context.cvColors().textThird.s12W400,
              ),
              const SizedBox(height: 38),
              Text(
                context.l10n().google_code,
                style: context.cvColors().textFirst.s12W400,
              ),
              const SizedBox(height: 10),
              MSXPinputExample(
                key: _myVerificationCode,
                onCompleted: _onCodeChanged,
                onChanage: _onCodeChanged,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: _onPaste,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      context.l10n().paste,
                      style: context.font13().copyWith(
                            color: context.cvColors().textBrand,
                          ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              MSXCommonButton(
                context.l10n().confirm,
                height: 48,
                borderRadius: 24,
                btnStyle: MSXCommonButtonStyle.black,
                enable: isGoogleAuthenticatorCodeValid(_inputGoogleCode),
                onTap: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _pageTitle(BuildContext context) {
    return widget.arguments.isBind
        ? context.l10n().install_google_authenticator
        : context.l10n().change_ga_title;
  }

  void _onCodeChanged(String value) {
    if (!mounted) {
      return;
    }
    setState(() {
      _inputGoogleCode = value;
    });
  }

  Future<void> _onPaste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (text == null || !isGoogleAuthenticatorCodeValid(text)) {
      return;
    }
    _myVerificationCode.currentState?.pasteFromButton(text);
    if (mounted) {
      setState(() {
        _inputGoogleCode = text;
      });
    }
  }

  Future<void> _submit() async {
    final googleCode = _inputGoogleCode;
    if (!isGoogleAuthenticatorCodeValid(googleCode)) {
      return;
    }

    MSXLoading.show();
    try {
      await _submitGoogleAuthenticator(googleCode!);
      MSXLoading.dismiss();
      if (!mounted) {
        return;
      }
      XCMToast.success(
        widget.arguments.isBind
            ? context.l10n().tfa_bindGoogle_ok
            : context.l10n().tfa_update_google_tip,
      );
      MSXUserInfoManager().getUserInfoFromApi();
      context.popUntil(MSXSecurityCenterRouters.faItemManagement);
    } catch (error, stackTrace) {
      MSXLoading.dismiss();
      logger.e('Failed to save Google Authenticator: $error',
          stackTrace: stackTrace);
    }
  }

  // 根据认证业务类型选择绑定或更换接口，普通账号和子账号分别使用各自服务。
  Future<void> _submitGoogleAuthenticator(String googleCode) {
    final arguments = widget.arguments;
    final operation = googleAuthenticatorOperationFor(arguments.faBizType);
    switch (operation) {
      case MSXGoogleAuthenticatorOperation.bind:
        return _repository.bindGoogleAuth(
          faResultId: arguments.faResultId,
          googleSecret: arguments.secretKey,
          googleCode: googleCode,
        );
      case MSXGoogleAuthenticatorOperation.bindSubAccount:
        return _repository.subAccountBindGoogle(
          faResultId: arguments.faResultId,
          googleSecret: arguments.secretKey,
          googleCode: googleCode,
        );
      case MSXGoogleAuthenticatorOperation.updateSubAccount:
        return _repository.subAccountUpdateGoogle(
          faResultId: arguments.faResultId,
          googleSecret: arguments.secretKey,
          googleCode: googleCode,
        );
      case MSXGoogleAuthenticatorOperation.update:
        return _repository.updateGoogleAuth(
          faResultId: arguments.faResultId,
          googleSecret: arguments.secretKey,
          googleCode: googleCode,
        );
    }
  }
}
