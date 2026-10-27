import 'package:flutter/services.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_auth_password_policy.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';

/// 创建与重置共用四项实时校验，仍通过原输入组件提供清除、显隐和焦点处理。
class MSXAuthPasswordForm extends StatefulWidget {
  const MSXAuthPasswordForm(
      {super.key,
      required this.onChanged,
      this.enabled = true,
      this.passwordTitle,
      this.confirmationTitle});
  final void Function(String password, bool valid) onChanged;
  final bool enabled;
  final String? passwordTitle;
  final String? confirmationTitle;
  @override
  State<MSXAuthPasswordForm> createState() => _MSXAuthPasswordFormState();
}

class _MSXAuthPasswordFormState extends State<MSXAuthPasswordForm> {
  final _passwordController = MSXSecurityCenterInputController();
  final _confirm = MSXSecurityCenterInputController();
  String _password = '';
  String _confirmation = '';

  @override
  void dispose() {
    _passwordController.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // 密码校验与错误提示逻辑：
  // 1. 自动过滤空格；
  // 2. 允许 ASCII 可见字符（包括常用英文特殊符号如 !@#$%^&* 等）；
  // 3. 当检测到中文时，展示「不能输入中文」错误提示；
  // 4. 当检测到 Emoji 或其他非 ASCII 字符时，展示「密码不能包含中文、空格或表情符号」错误提示；
  // 5. 校验两次密码一致性。
  void _update() {
    final policy = MSXAuthPasswordPolicy(_password);
    final confirmPolicy = MSXAuthPasswordPolicy(_confirmation);
    final matches = _password == _confirmation;

    if (_password.isNotEmpty && policy.hasInvalidCharacters) {
      if (policy.hasChinese) {
        _passwordController.setErrorText(context.l10n().LZ_CONTAINS_CHINESE);
      } else {
        _passwordController.setErrorText(context.l10n().auth_password_invalid_chars);
      }
    } else {
      _passwordController.setErrorText(null);
    }

    if (_confirmation.isNotEmpty && !matches) {
      _confirm.setErrorText(context.l10n().tfa_two_pwd_inconsistent);
    } else if (_confirmation.isNotEmpty && confirmPolicy.hasInvalidCharacters) {
      if (confirmPolicy.hasChinese) {
        _confirm.setErrorText(context.l10n().LZ_CONTAINS_CHINESE);
      } else {
        _confirm.setErrorText(context.l10n().auth_password_invalid_chars);
      }
    } else {
      _confirm.setErrorText(null);
    }

    widget.onChanged(
        _password, policy.valid && matches);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rules = MSXAuthPasswordPolicy(_password);
    final labels = [
      context.l10n().password_check_tip1,
      context.l10n().auth_password_number,
      context.l10n().auth_password_lowercase,
      context.l10n().password_check_tip3
    ];
    final states = [
      rules.lengthValid,
      rules.hasNumber,
      rules.hasLowercase,
      rules.hasUppercase
    ];
    // 密码规则放在两次输入之间，错误和通过分别用主题错误色与成功色显示。
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      MSXSecurityCenterInputWidget(
          key: const ValueKey('auth-new-password'),
          controller: _passwordController,
          title: widget.passwordTitle ?? context.l10n().create_login_password,
          enabled: widget.enabled,
          backgroundColor: context.cvColors().bgInput,
          inputType: MSXSecurityCenterInputType.password,
          hintText: context.l10n().please_enter_login_password,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
          ],
          onChanged: (value) {
            _password = value;
            _update();
          }),
      const SizedBox(height: 12),
      // 密码规则列表：四项规则实时状态渲染，文案采用 11px 默认字重
      for (var i = 0; i < labels.length; i++)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SvgPicture.asset(MsximageAsset.assetSvgMsxLoginRegisterCheckIcon,
                  width: 14,
                  height: 14,
                  colorFilter: ColorFilter.mode(
                      states[i]
                          ? context.cvColors().textSuccess
                          : context.cvColors().textDisable,
                      BlendMode.srcIn)),
              const SizedBox(width: 4),
              Expanded(
                  child: Text(labels[i],
                      style: (states[i]
                              ? context.cvColors().textSuccess
                              : context.cvColors().textThird)
                          .s11W400)),
            ])),
      const SizedBox(height: 16),
      MSXSecurityCenterInputWidget(
          key: const ValueKey('auth-confirm-password'),
          controller: _confirm,
          enabled: widget.enabled,
          backgroundColor: context.cvColors().bgInput,
          title:
              widget.confirmationTitle ?? context.l10n().confirm_login_password,
          inputType: MSXSecurityCenterInputType.password,
          hintText: context.l10n().please_enter_login_password,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
          ],
          onChanged: (value) {
            _confirmation = value;
            _update();
          }),
    ]);
  }
}
