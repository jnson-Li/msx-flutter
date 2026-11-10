import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_page.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_list_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _firstCoupon = MSXCouponModel(
  rewardId: 'first',
  status: MSXCouponStatus.toActivate,
);
const _nextCoupon = MSXCouponModel(rewardId: 'next');

class _CouponRepository extends MSXCouponCenterRepository {
  final requestedPages = <int>[];
  final activationIds = <String>[];
  bool failNextPage = true;
  bool throwOnActivation = false;

  @override
  Future<MSXCouponPageResult?> getCouponList({
    int couponType = 0,
    int status = 0,
    int pageIndex = 0,
    int pageSize = 10,
  }) async {
    requestedPages.add(pageIndex);
    if (pageIndex == 0) {
      return const MSXCouponPageResult(list: [_firstCoupon], hasMore: true);
    }
    if (failNextPage) {
      failNextPage = false;
      throw StateError('simulated pagination failure');
    }
    return const MSXCouponPageResult(list: [_nextCoupon]);
  }

  @override
  Future<bool> activateCoupon(String rewardId) async {
    activationIds.add(rewardId);
    if (throwOnActivation) throw StateError('simulated activation failure');
    return false;
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  MSXCouponListWidget list(WidgetTester tester) =>
      tester.widget(find.byType(MSXCouponListWidget));

  Future<void> openPage(
      WidgetTester tester, _CouponRepository repository) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXCouponCenterPage(repository: repository),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('分页失败保留列表，重试同一页并追加结果', (tester) async {
    final repository = _CouponRepository();
    await openPage(tester, repository);

    list(tester).onLoading!();
    await tester.pumpAndSettle();
    expect(list(tester).data, [_firstCoupon]);

    list(tester).onLoading!();
    await tester.pumpAndSettle();

    expect(repository.requestedPages, [0, 1, 1]);
    expect(list(tester).data, [_firstCoupon, _nextCoupon]);
    expect(list(tester).onLoading, isNull);
  });

  for (final throws in [false, true]) {
    testWidgets('激活失败保留待激活状态并允许重试 (throws=$throws)', (tester) async {
      final repository = _CouponRepository()..throwOnActivation = throws;
      await openPage(tester, repository);

      list(tester).onPressAction!(list(tester).data.single);
      await tester.pumpAndSettle();
      expect(list(tester).data.single.status, MSXCouponStatus.toActivate);

      list(tester).onPressAction!(list(tester).data.single);
      await tester.pumpAndSettle();

      expect(repository.activationIds, ['first', 'first']);
      expect(repository.requestedPages, [0]);
      expect(list(tester).data.single.status, MSXCouponStatus.toActivate);
    });
  }
}
