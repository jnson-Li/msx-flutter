import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_future_coupon_badge_model.dart';

void main() {
  test('完整发放记录保留券种和交易对，往返转换仍可显示角标', () {
    final payload = {
      'couponDistributeRecordId': 'record-1',
      'couponId': 42,
      'couponType': 'FUTURE_BONUS',
      'symbols': ['btc_usdt', 'eth_usdt'],
    };

    final model = MSXFutureCouponBadgeModel.fromJson(payload);

    expect(model.hasBadge, isTrue);
    expect(model.couponType, MSXWelfareCenterCouponType.futureBonus);
    expect(model.symbols, ['btc_usdt', 'eth_usdt']);
    expect(model.toJson(), payload);
  });

  test('缺少任一券标识时不显示角标', () {
    for (final payload in <Map<String, dynamic>>[
      {},
      {'couponDistributeRecordId': 'record-1'},
      {'couponId': 42},
    ]) {
      expect(MSXFutureCouponBadgeModel.fromJson(payload).hasBadge, isFalse);
    }
  });

  test('未知券种不映射成已有合约券种', () {
    final model = MSXFutureCouponBadgeModel.fromJson({
      'couponDistributeRecordId': 'record-1',
      'couponId': 42,
      'couponType': 'NEW_COUPON_TYPE',
    });

    expect(model.couponType, isNull);
    expect(model.symbols, isNull);
    expect(model.toJson()['couponType'], isNull);
  });
}
