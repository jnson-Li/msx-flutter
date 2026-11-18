import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

enum MSXKycBenefit { rwaSpot, xcardActivation }

enum MSXKycDecision { allow, verificationRequired, unavailable }

/// RWA 现货和 XCard 激活仅根据最新 userInfo.authLevel 判断认证状态。
/// 不参与提现金额、行情价格或任何资金计算。
class MSXKycBenefitsPolicy {
  MSXKycBenefitsPolicy({required this.fetchProfile});
  final Future<MSXUserInfoModel?> Function() fetchProfile;

  Future<MSXKycDecision> check() async {
    final profile = await fetchProfile();
    if (profile?.authLevel == null) return MSXKycDecision.unavailable;
    return profile!.authLevel! >= 2
        ? MSXKycDecision.allow
        : MSXKycDecision.verificationRequired;
  }
}
