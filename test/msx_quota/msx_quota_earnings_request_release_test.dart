import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  test('未登录发布时间固定 ALL，登录后保留所选时段', () {
    for (final release in MSXQuotaEarningsRelease.values) {
      expect(
        msxQuotaEarningsRequestRelease(loggedIn: false, release: release),
        MSXQuotaEarningsRelease.all,
      );
      expect(
        msxQuotaEarningsRequestRelease(loggedIn: false, release: release)
            .requestValue,
        'ALL',
      );
      expect(
        msxQuotaEarningsRequestRelease(loggedIn: true, release: release),
        release,
      );
    }
  });

  test('发布时间请求值覆盖全部、盘前、盘中和盘后', () {
    expect(MSXQuotaEarningsRelease.all.requestValue, 'ALL');
    expect(MSXQuotaEarningsRelease.preMarket.requestValue, 'PRE_MARKET');
    expect(MSXQuotaEarningsRelease.regular.requestValue, 'REGULAR');
    expect(MSXQuotaEarningsRelease.afterHours.requestValue, 'AFTER_HOURS');
  });
}
