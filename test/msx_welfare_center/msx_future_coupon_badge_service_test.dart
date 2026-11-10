import 'dart:async';

import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

class _CouponRepository extends MSXWelfareCenterRepository {
  Future<MSXWelfareCenterCouponPaging?> Function() load = () async => null;

  @override
  Future<MSXWelfareCenterCouponPaging?> welfareUserCoupon({
    MSXWelfareCenterCouponStatus? status,
    MSXWelfareCenterCouponType? type,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) =>
      load();
}

void main() {
  test('退出登录后的刷新清除上一账号的全部角标状态', () async {
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previousUser);

    final service = MSXFutureCouponBadgeService();
    service.badgeData.value = MSXFutureCouponBadgeModel(
      couponDistributeRecordId: 'old-record',
      couponId: 1,
    );
    service.availableCoupons.add(MSXWelfareCenterCouponModel());
    service.hasCouponBalance.value = true;
    service.shouldShowTipRx.value = true;
    service.isLoading.value = true;
    session.setUserInfoCase = null;

    await service.refresh();

    expect(service.badgeData.value, isNull);
    expect(service.availableCoupons, isEmpty);
    expect(service.hasCouponBalance.value, isFalse);
    expect(service.shouldShowTipRx.value, isFalse);
    expect(service.isLoading.value, isFalse);
  });

  test('切换账号后，旧余额响应不会覆盖新账号卡券和抵扣金', () async {
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previousUser);

    final repository = _CouponRepository();
    final oldBalance = Completer<List<String>>();
    final oldBalanceStarted = Completer<void>();
    var balanceRequests = 0;
    final service = MSXFutureCouponBadgeService(
      repository: repository,
      readTipClosedDate: () async => null,
      loadCouponBalances: () {
        if (++balanceRequests == 1) {
          oldBalanceStarted.complete();
          return oldBalance.future;
        }
        return Future.value([]);
      },
    );
    session.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'test-a');
    final oldRefresh = service.refresh();
    await oldBalanceStarted.future;

    session.setUserInfoCase = MSXUserInfoModel(userId: 2, token: 'test-b');
    final newCoupon = MSXWelfareCenterCouponModel(
      couponType: MSXWelfareCenterCouponType.futureBonus,
      userCouponStatus: MSXWelfareCenterCouponStatus.active,
    );
    repository.load =
        () async => MSXWelfareCenterCouponPaging(items: [newCoupon]);
    await service.refresh();
    oldBalance.complete(['10']);
    await oldRefresh;

    expect(service.availableCoupons, isNotEmpty);
    expect(service.availableCoupons, everyElement(same(newCoupon)));
    expect(service.hasCouponBalance.value, isFalse);
    expect(service.isLoading.value, isFalse);
  });

  test('已登录时卡券和抵扣金接口分别失败，仍能完成刷新并恢复', () async {
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previousUser);
    session.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'test-user');

    final repository = _CouponRepository();
    var balanceFails = false;
    final service = MSXFutureCouponBadgeService(
      repository: repository,
      readTipClosedDate: () async => null,
      loadCouponBalances: () async {
        if (balanceFails) throw StateError('balance failed');
        return ['invalid', '0.01'];
      },
    );
    repository.load = () async => throw StateError('coupons failed');
    await service.refresh();
    expect(service.availableCoupons, isEmpty);
    expect(service.hasCouponBalance.value, isTrue);
    expect(service.isLoading.value, isFalse);

    balanceFails = true;
    repository.load = () async => MSXWelfareCenterCouponPaging(
          items: [MSXWelfareCenterCouponModel()],
        );
    await service.refresh();
    expect(service.availableCoupons, isNotEmpty);
    expect(service.hasCouponBalance.value, isFalse);
    expect(service.isLoading.value, isFalse);
  });

  test('当天关闭过提醒时，刷新有可用卡券也不重复显示提醒', () async {
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previousUser);
    session.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'test-user');
    final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final service = MSXFutureCouponBadgeService(
      repository: _CouponRepository(),
      loadCouponBalances: () async => ['0.01'],
      readTipClosedDate: () async => today,
    );

    await service.refresh();

    expect(service.hasBadge, isTrue);
    expect(service.shouldShowTipRx.value, isFalse);
    expect(service.isLoading.value, isFalse);
  });
}
