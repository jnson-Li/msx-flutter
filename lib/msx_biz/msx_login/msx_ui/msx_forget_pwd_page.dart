import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_text_link.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_security_notice.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';

class MSXForgetPwdPage extends StatefulWidget {
  const MSXForgetPwdPage({super.key, this.securityService, this.challengeService, this.initialEmail = ''});
  final String initialEmail;
  final MSXAuthSecurityService? securityService;
  final MSXLoginChallengeService? challengeService;
  @override
  State<MSXForgetPwdPage> createState() => _MSXForgetPwdPageState();
}

class _MSXForgetPwdPageState extends State<MSXForgetPwdPage> {
  late final _service = widget.securityService ?? MSXAuthSecurityService();
  late final _challenge = widget.challengeService ?? MSXLoginChallengeService();
  late String _email = widget.initialEmail.trim();
  bool _busy = false;
  String? _error;
  @override
  void dispose() { _challenge.dispose(); super.dispose(); }

  // 找回密码只接受邮箱，极验通过后仍由服务端决定全部必需的安全验证项。
  Future<void> _next() async {
    if (_busy || !MSXJCRegexp.email.regexp.hasMatch(_email)) return;
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; });
    try {
      final challenge = await _challenge.verify();
      if (!mounted || challenge == null) return;
      MSXCaptchaCertificateTracker.instance
          .recordIssued(challenge.certificate);
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(challenge.certificate);
      late final dynamic factors;
      try {
        factors = await _service.getResetFactors(
            email: _email, certificate: challenge.certificate);
      } catch (error) {
        if (MSXCaptchaCertificateTracker.isCaptchaInvalidError(error)) {
          MSXCaptchaCertificateTracker.instance
              .invalidate(challenge.certificate);
        }
        rethrow;
      }
      if (!mounted) return;
      if (factors == null || factors.faCheckId?.isNotEmpty != true || factors.faAuthItems().isEmpty) {
        setState(() => _error = context.l10n().auth_request_failed);
        return;
      }
      final credential = await MSXSecurityAuthenticationRouters().flutterPushToAuth(context,
        faBizType: MSXFaBizType.forgetPassword, model: factors,
        puzzleValidateString: challenge.certificate, loginType: MSXLoginType.email);
      if (!mounted || credential?.isNotEmpty != true) return;
      MSXLoginRouters.startSetPwdPage(context, faResultId: credential, email: _email);
    } catch (_) {
      logger.w('Email password recovery failed');
      if (mounted) setState(() => _error = context.l10n().auth_request_failed);
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    // 标题、安全提醒、邮箱输入及返回登录入口均在滚动容器内避让键盘。
    return Scaffold(backgroundColor: context.cvColors().bgFirst,
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.l10n().login_register_reset_pwd, style: context.cvColors().textFirst.s28W600),
          const SizedBox(height: 16),
          const MSXAuthSecurityNotice(),
          const SizedBox(height: 32),
          MSXSecurityCenterInputWidget(text: _email, inputType: MSXSecurityCenterInputType.email,
            enabled: !_busy, backgroundColor: context.cvColors().bgInput,
            title: context.l10n().wallet_withdraw_email,
            hintText: context.l10n().please_enter_email_address,
            onChanged: (value) => setState(() { _email = value; _error = null; })),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: context.cvColors().textError.s12W400)),
          const SizedBox(height: 32),
          msxAuthButton(context, context.l10n().copytrade_next_step,
            key: const ValueKey('recovery-submit'), enable: !_busy && MSXJCRegexp.email.regexp.hasMatch(_email), onTap: _next),
          const SizedBox(height: 12),
          Align(alignment: Alignment.center, child: MSXAuthTextLink(context.l10n().auth_return_login,
            underlined: false, onTap: _busy ? null : () => MSXLoginRouters.restartEmailLogin(context))),
        ]))));
  }
}
