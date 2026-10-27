import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_security_notice.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_password_form.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';

/// 已取得服务端 2FA 凭证后才允许重置密码，页面不建立登录态。
class MSXSetPwdPage extends StatefulWidget {
  const MSXSetPwdPage({super.key, this.faResultId, this.repository, this.resetEmail});
  final String? faResultId;
  final String? resetEmail;
  final MSXLoginRepository? repository;
  @override
  State<MSXSetPwdPage> createState() => _MSXSetPwdPageState();
}
class _MSXSetPwdPageState extends State<MSXSetPwdPage> {
  late final _repository = widget.repository ?? MSXLoginRepository();
  String _password = '';
  bool _valid = false;
  bool _busy = false;
  String? _error;
  bool get _hasCredential => widget.faResultId?.isNotEmpty == true && widget.faResultId != 'null';

  Future<void> _submit() async {
    if (_busy || !_valid || !_hasCredential) return;
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; });
    try {
      final result = await _repository.resetLoginPwd(faResultId: widget.faResultId, loginPwd: _password);
      if (!mounted) return;
      if (result == null || result == false) { setState(() => _error = context.l10n().auth_request_failed); return; }
      XCMToast.success(context.l10n().reset_ok);
      // 三步重置成功后回到同一邮箱的密码页，新密码不缓存、不自动登录。
      if (widget.resetEmail?.isNotEmpty == true) {
        MSXLoginRouters.restartEmailLogin(context, email: widget.resetEmail!, passwordStep: true);
      } else if (context.canPoPLocation(MSXLoginRouters.loginPage)) {
        context.popUntil(MSXLoginRouters.loginPage);
      } else { MSXLoginRouters.restartEmailLogin(context); }
    } catch (_) {
      logger.w('Password reset failed');
      if (mounted) setState(() => _error = context.l10n().auth_request_failed);
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    // 新密码和确认输入共用注册的规则提示；无验证凭证时展示错误并禁用提交。
    return Scaffold(backgroundColor: context.cvColors().bgFirst,
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.l10n().login_register_reset_pwd, style: context.cvColors().textFirst.s28W600),
          const SizedBox(height: 16),
          const MSXAuthSecurityNotice(),
          const SizedBox(height: 32),
          MSXAuthPasswordForm(enabled: !_busy && _hasCredential,
            passwordTitle: context.l10n().safety_new_login_pwd, confirmationTitle: context.l10n().tfa_confirm_new_pwd,
            onChanged: (value, valid) => setState(() { _password = value; _valid = valid; _error = null; })),
          if (_error != null || !_hasCredential) Text(_error ?? context.l10n().auth_request_failed,
            style: context.cvColors().textError.s12W400),
          const SizedBox(height: 32),
          msxAuthButton(context, context.l10n().copytrade_next_step,
            key: const ValueKey('reset-password-submit'), enable: !_busy && _valid && _hasCredential, onTap: _submit),
        ]))));
  }
}
