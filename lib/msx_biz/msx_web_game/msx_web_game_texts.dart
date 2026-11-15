import 'package:flutter/widgets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// WebGame 控制器需要的本地化文案。
///
/// 控制器不依赖 BuildContext，由页面层用 [MSXWebGameL10nTexts] 提供实际文案，
/// 单测可提供自己的实现。
abstract class MSXWebGameTexts {
  String domainUnauthorized(String hostname);
  String get invalidUrl;
  String get oauthPermOpenId;
  String get oauthPermPrivacy;
  String get oauthPermDefault;
  String get oauthConfigLoadFailed;
  String get oauthFailed;
  String get privacyStatusFailed;
  String get privacyAgreeFailed;
  String get confirmTransfer;
  String get transferSubtitle;
  String get confirmRecharge;
  String get confirmWithdraw;
  String depositRisk1(String appName);
  String get depositRisk2;
  String withdrawRisk1(String appName);
  String get withdrawRisk2;
  String get transferDuplicateRequest;
  String get transferPrecheckFailed;
  String get transferFailed;
  String get transferFailedRetry;

  /// 验证码换票失败的提示：验证码错误、未绑定谷歌验证器或网络/服务异常。
  String twoFaExchangeError(MSXXCard2FaExchangeResult result);
}

/// 基于 `context.l10n()` 的实际文案。
class MSXWebGameL10nTexts implements MSXWebGameTexts {
  MSXWebGameL10nTexts(BuildContext context)
      : _context = context,
        _l10n = context.l10n();

  /// 仅用于解析 2FA 换票错误文案；调用时页面仍挂载（控制器随页面释放）。
  final BuildContext _context;
  final Lt _l10n;

  @override
  String domainUnauthorized(String hostname) =>
      _l10n.web_game_domain_unauthorized(hostname);

  @override
  String get invalidUrl => _l10n.web_game_invalid_url;

  @override
  String get oauthPermOpenId => _l10n.web_game_oauth_perm_openid;

  @override
  String get oauthPermPrivacy => _l10n.web_game_oauth_perm_privacy;

  @override
  String get oauthPermDefault => _l10n.web_game_oauth_perm_default;

  @override
  String get oauthConfigLoadFailed => _l10n.web_game_oauth_config_load_failed;

  @override
  String get oauthFailed => _l10n.web_game_oauth_failed;

  @override
  String get privacyStatusFailed => _l10n.web_game_privacy_status_failed;

  @override
  String get privacyAgreeFailed => _l10n.web_game_privacy_agree_failed;

  @override
  String get confirmTransfer => _l10n.web_game_confirm_transfer;

  @override
  String get transferSubtitle => _l10n.web_game_transfer_subtitle;

  @override
  String get confirmRecharge => _l10n.xcard_confirm_recharge;

  @override
  String get confirmWithdraw => _l10n.stonks_withdraw_confirm;

  @override
  String depositRisk1(String appName) => _l10n.web_game_deposit_risk_1(appName);

  @override
  String get depositRisk2 => _l10n.web_game_deposit_risk_2;

  @override
  String withdrawRisk1(String appName) =>
      _l10n.web_game_withdraw_risk_1(appName);

  @override
  String get withdrawRisk2 => _l10n.web_game_withdraw_risk_2;

  @override
  String get transferDuplicateRequest =>
      _l10n.web_game_transfer_duplicate_request;

  @override
  String get transferPrecheckFailed => _l10n.web_game_transfer_precheck_failed;

  @override
  String get transferFailed => _l10n.web_game_transfer_failed;

  @override
  String get transferFailedRetry => _l10n.web_game_transfer_failed_retry;

  @override
  String twoFaExchangeError(MSXXCard2FaExchangeResult result) {
    // 账号未绑定谷歌验证器：提示先开启 2FA，与预检阻断时的文案一致。
    if (result.requiresBindGoogle) return _l10n.web_game_transfer_2fa_required;
    return MSXXCard2FaService.resolveErrorMessage(_context, result);
  }
}
