import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';

/// 注册和安全验证共用六位验证码表单；输入/粘贴仅填充，点击按钮才发起验证。
class MSXAuthCodeForm extends StatefulWidget {
  const MSXAuthCodeForm(
      {super.key,
      required this.onSubmit,
      this.errorText,
      this.onChanged,
      this.resendText,
      this.onResend,
      this.onHelp,
      this.onChangeEmail,
      this.enabled = true,
      this.showHelp = true,
      this.submitLabel,
      this.submitKey});
  final Future<void> Function(String code) onSubmit;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? resendText;
  final VoidCallback? onResend;
  final VoidCallback? onHelp;
  final VoidCallback? onChangeEmail;
  final bool enabled;
  final bool showHelp;
  final Key? submitKey;
  final String? submitLabel;
  @override
  State<MSXAuthCodeForm> createState() => _MSXAuthCodeFormState();
}

class _MSXAuthCodeFormState extends State<MSXAuthCodeForm> {
  final _pin = GlobalKey<MSXPinputExampleState>();
  String _code = '';
  bool _busy = false;
  bool get _enabled => widget.enabled && !_busy;
  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || !_enabled) return;
    final value = data?.text?.trim() ?? '';
    if (RegExp(r'^\d{6}$').hasMatch(value)) {
      _pin.currentState?.pasteFromButton(value);
    }
  }

  Future<void> _submit() async {
    if (!_enabled || !RegExp(r'^\d{6}$').hasMatch(_code)) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    // 登录、注册和找回密码共用原有 loading；覆盖整个验证码提交过程。
    // 与后续 login() 的带底框 loading 保持一致，避免先出无底框再被覆盖。
    MSXLoading.show(showBackground: true);
    try {
      await widget.onSubmit(_code);
    } finally {
      if (mounted) {
        MSXLoading.dismiss();
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    if (_busy) MSXLoading.dismiss();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 错误紧贴验证码；重发/帮助与粘贴同行，更换邮箱放在提交按钮下方。
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AbsorbPointer(
          absorbing: !_enabled,
          child: MSXPinputExample(
              key: _pin,
              highlightFilled: false,
              backgroundColor: context.cvColors().bgInput,
              errorColor: widget.errorText == null
                  ? null
                  : context.cvColors().textError,
              onChanage: (value) {
                setState(() => _code = value);
                widget.onChanged?.call(value);
              })),
      if (widget.errorText != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(widget.errorText!,
                style: context.cvColors().textError.s12W400)),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        // 重新发送 / 帮助按钮：左对齐上下文，消除默认边距并配置靠左对齐约束
        if (widget.showHelp || widget.resendText != null)
          Flexible(
              child: TextButton(
                  onPressed:
                      !_enabled ? null : widget.onResend ?? widget.onHelp,
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: Alignment.centerLeft),
                  child: Text(
                      widget.resendText ?? context.l10n().auth_code_help,
                      style: (widget.onResend != null
                              ? context.cvColors().textBrand
                              : context.cvColors().textThird)
                          .s14W400))),
        if (!widget.showHelp && widget.resendText == null) const Spacer(),
        TextButton(
            style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 40),
                alignment: Alignment.centerRight),
            onPressed: _enabled ? _paste : null,
            child: Text(context.l10n().paste,
                style: context.cvColors().textBrand.s14W400)),
      ]),
      const SizedBox(height: 28),
      msxAuthButton(
          context, widget.submitLabel ?? context.l10n().copytrade_next_step,
          key: widget.submitKey,
          enable: _enabled && RegExp(r'^\d{6}$').hasMatch(_code),
          onTap: _submit),
      if (widget.onChangeEmail != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton(
                onPressed: _enabled ? widget.onChangeEmail : null,
                child: Text(context.l10n().auth_change_email,
                    style: context.cvColors().textSecond.s12W400))),
    ]);
  }
}
