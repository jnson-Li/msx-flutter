import 'dart:async';

import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_future_coupon_badge_service.dart';

class _CouponRepository extends MSXCouponCenterRepository {
  Future<MSXCouponCenterCouponPaging?> Function() load = () async => null;
  MSXCouponCenterCouponPaging? Function(
    MSXCouponCenterCouponStatus?,
    MSXCouponContractScope?,
    String?,
  )? loadPage;

  @override
  Future<MSXCouponCenterCouponPaging?> welfareUserCoupon({
    MSXCouponCenterCouponStatus? status,
    MSXCouponContractScope? contractScope,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) async {
    final page = loadPage;
    return page == null ? await load() : page(status, contractScope, id);
  }
}

void main() {
  test('关闭提醒时保存 UTC 日期并清除角标', () async {
    String? savedDate;
    final service = MSXFutureCouponBadgeService(
      writeTipClosedDate: (date) async {
        savedDate = date;
        return true;
      },
    );
    service.shouldShowTipRx.value = true;
    service.badgeData.value = MSXFutureCouponBadgeModel(
      couponDistributeRecordId: 'record',
      couponId: 1,
    );

    final before = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    await service.markTipClosed();
    final after = DateTime.now().toUtc().toIso8601String().substring(0, 10);

    expect(savedDate, anyOf(before, after));
    expect(service.shouldShowTipRx.value, isFalse);
    expect(service.badgeData.value, isNull);
  });

  test('保存关闭日期抛出异常时保留提醒和角标', () async {
    final service = MSXFutureCouponBadgeService(
      writeTipClosedDate: (_) async => throw StateError('storage failed'),
    );
    final badge = MSXFutureCouponBadgeModel(
      couponDistributeRecordId: 'record',
      couponId: 1,
    );
    service.shouldShowTipRx.value = true;
    service.badgeData.value = badge;

    await service.markTipClosed();

    expect(service.shouldShowTipRx.value, isTrue);
    expect(service.badgeData.value, same(badge));
  });

  test('退出登录后的刷新清除上一账号的全部角标状态', () async {
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previousUser);

    final service = MSXFutureCouponBadgeService();
    service.badgeData.value = MSXFutureCouponBadgeModel(
      couponDistributeRecordId: 'old-record',
      couponId: 1,
    );
    service.availableCoupons.add(MSXCouponCenterCouponModel());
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
    final newCoupon = MSXCouponCenterCouponModel(
      couponType: MSXCouponCenterType.futureBonus,
      userCouponStatus: MSXCouponCenterCouponStatus.active,
    );
    repository.load =
        () async => MSXCouponCenterCouponPaging(items: [newCoupon]);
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
    repository.load = () async => MSXCouponCenterCouponPaging(items: [
          MSXCouponCenterCouponModel(
            contractScope: MSXCouponContractScope.crypto,
            userCouponStatus: MSXCouponCenterCouponStatus.active,
          ),
        ]);
    await service.refresh();
    expect(service.availableCoupons, isNotEmpty);
    expect(service.hasCouponBalance.value, isFalse);
    expect(service.isLoading.value, isFalse);
  });

  test('币币提醒按适用合约查体验金，赠金从未限定市场的列表翻页查找', () async {
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previousUser);
    session.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'test-user');
    const active = MSXCouponCenterCouponStatus.active;
    const crypto = MSXCouponContractScope.crypto;
    final cryptoCoupon = MSXCouponCenterCouponModel(
      contractScope: crypto,
      userCouponStatus: active,
    );
    final rwaCoupon = MSXCouponCenterCouponModel(
      couponDistributeRecordId: 'next',
      contractScope: MSXCouponContractScope.rwa,
      userCouponStatus: active,
    );
    final grant = MSXCouponCenterCouponModel(
      couponType: MSXCouponCenterType.futureExperience,
      userCouponStatus: active,
    );
    final queries = <List<Object?>>[];
    final repository = _CouponRepository()..loadPage = (status, scope, id) {
        if (status != active) return null;
        queries.add([scope, id]);
        if (scope == crypto) {
          return MSXCouponCenterCouponPaging(items: [cryptoCoupon, rwaCoupon]);
        }
        if (id == null) {
          return MSXCouponCenterCouponPaging(hasNext: true, items: [rwaCoupon]);
        }
        return MSXCouponCenterCouponPaging(items: [grant]);
      };
    final service = MSXFutureCouponBadgeService(
      repository: repository,
      readTipClosedDate: () async => null,
      loadCouponBalances: () async => [],
    );

    await service.refresh();

    expect(queries, [
      [crypto, null],
      [null, null],
      [null, 'next'],
    ]);
    expect(service.availableCoupons, [cryptoCoupon, grant]);
    expect(service.shouldUseTrialIcon, isTrue);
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
