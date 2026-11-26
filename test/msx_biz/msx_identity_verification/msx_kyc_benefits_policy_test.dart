import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_policy.dart';

void main() {
  MSXKycBenefitsPolicy policy(int? level, {int? initialAuth, int? realAuth}) =>
      MSXKycBenefitsPolicy(
          fetchProfile: () async => MSXUserInfoModel(
              authLevel: level, initialAuth: initialAuth, realAuth: realAuth));

  test('业务能力包含 RWA 买卖、XCard 激活和卡券兑换，不再提供提现认证检查', () {
    expect(MSXKycBenefit.values, [
      MSXKycBenefit.rwaSpot,
      MSXKycBenefit.xcardActivation,
      MSXKycBenefit.couponRedeem,
    ]);
  });

  test('只认 authLevel >= 2，不被其他认证字段放行', () async {
    for (final level in [0, 1]) {
      expect(await policy(level, initialAuth: 2, realAuth: 2).check(),
          MSXKycDecision.verificationRequired);
    }
    for (final level in [2, 3, 4]) {
      expect(await policy(level).check(), MSXKycDecision.allow);
    }
    expect(await policy(null).check(), MSXKycDecision.unavailable);
  });

  test('用户资料缺失不放行', () async {
    final checker = MSXKycBenefitsPolicy(fetchProfile: () async => null);
    expect(await checker.check(), MSXKycDecision.unavailable);
  });

  test('每次操作重新拉取 userInfo，KYC 返回后不沿用旧认证缓存', () async {
    var level = 0;
    var requests = 0;
    final checker = MSXKycBenefitsPolicy(fetchProfile: () async {
      requests++;
      return MSXUserInfoModel(authLevel: level);
    });
    expect(await checker.check(), MSXKycDecision.verificationRequired);
    level = 2;
    expect(await checker.check(), MSXKycDecision.allow);
    expect(requests, 2);
  });

  test('接口异常向上抛出，由入口显示失败，不吞掉错误放行', () async {
    final checker = MSXKycBenefitsPolicy(
        fetchProfile: () async => throw StateError('fixture'));
    await expectLater(checker.check(), throwsStateError);
  });
}
