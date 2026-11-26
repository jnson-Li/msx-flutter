import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_policy.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_benefits_sheet.dart';

export 'msx_kyc_benefits_policy.dart';

// 同一页面的连续点击只进行一轮校验/引导，不能共同放行多个操作。
final _activeChecks = Expando<bool>();

Future<bool> ensureKycBenefit(BuildContext context, MSXKycBenefit benefit,
    {MSXKycBenefitsPolicy? policy, VoidCallback? onBeforeVerification}) async {
  if (_activeChecks[context] == true) return false;
  _activeChecks[context] = true;
  try {
    return await _checkKycBenefit(context, benefit,
        policy: policy, onBeforeVerification: onBeforeVerification);
  } finally {
    _activeChecks[context] = false;
  }
}

/// 业务入口先刷新用户资料；操作期间退出/换账号、页面销毁或数据失败均不继续操作。
/// 本弹框只引导认证，不自动重放下单或激活，返回后由用户重新点击。
Future<bool> _checkKycBenefit(BuildContext context, MSXKycBenefit benefit,
    {MSXKycBenefitsPolicy? policy, VoidCallback? onBeforeVerification}) async {
  final user = MSXUserInfoManager();
  final token = user.getUserInfo()?.token;
  if (!user.isLogin()) {
    pushToLogin();
    return false;
  }
  try {
    final decision = await (policy ??
            MSXKycBenefitsPolicy(fetchProfile: user.getUserInfoFromApi))
        .check();
    if (!context.mounted ||
        !user.isLogin() ||
        token != user.getUserInfo()?.token) {
      return false;
    }
    if (decision == MSXKycDecision.allow) return true;
    if (decision == MSXKycDecision.verificationRequired) {
      onBeforeVerification?.call();
      await showKycBenefitsSheet(context);
    } else {
      XCMToast.message(context.l10n().connection_failed_try_again);
    }
  } catch (error) {
    debugPrint(
        'KYC benefit check failed: benefit=${benefit.name}, type=${error.runtimeType}');
    if (context.mounted) {
      XCMToast.message(context.l10n().connection_failed_try_again);
    }
  }
  return false;
}
