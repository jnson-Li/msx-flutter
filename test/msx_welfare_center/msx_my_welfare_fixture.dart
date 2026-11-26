import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class _Request {
  _Request(this.cursor, this.scope, this.status);
  final String? cursor;
  final MSXCouponContractScope? scope;
  final MSXCouponCenterCouponStatus? status;
  final response = Completer<MSXCouponCenterCouponPaging?>();

  void complete(
    String id, {
    bool more = false,
    Decimal? deductionRatio,
  }) {
    response.complete(
      MSXCouponCenterCouponPaging(
        hasNext: more,
        hasPrev: cursor != null,
        items: [
          MSXCouponCenterCouponModel(
            couponDistributeRecordId: id,
            userCouponStatus: status,
            couponType: MSXCouponCenterType.futureBonus,
            contractScope: scope,
            deductionRatio: deductionRatio,
          ),
        ],
      ),
    );
  }
}

class WelfareTestRepository extends MSXCouponCenterRepository {
  final requests = <_Request>[];
  final task = Completer<MSXCouponCenterCouponTaskModel?>();
  final taskIds = <String>[];

  /// 页签数量接口：默认返回空列表；测试可替换为返回数量或抛错。
  Future<List<MSXCouponCenterCouponCountModel>?> Function() counts =
      () async => [];
  final countScopes = <MSXCouponContractScope?>[];
  int get countCalls => countScopes.length;

  @override
  Future<List<MSXCouponCenterCouponCountModel>?> welfareUserCouponCount({
    MSXCouponContractScope? contractScope,
  }) {
    countScopes.add(contractScope);
    return counts();
  }

  @override
  Future<MSXCouponCenterCouponPaging?> welfareUserCoupon({
    MSXCouponCenterCouponStatus? status,
    MSXCouponContractScope? contractScope,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) {
    final request = _Request(id, contractScope, status);
    requests.add(request);
    return request.response.future;
  }

  @override
  Future<MSXCouponCenterCouponTaskModel?> welfareCouponTask(String id) {
    taskIds.add(id);
    return task.future;
  }
}

void setUpWelfareTests() {
  setUp(() async {
    await Lokalise.initMock();
    couponRedeemKycCheckOverride = (_) async => true;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
    final interceptors = MSXRequest().dioForTesting.interceptors;
    final accountStatus = InterceptorsWrapper(onRequest: (options, handler) {
      if (options.uri.path == '/ex/future-u/user/rwa/account/info') {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'code': 200,
            'data': {'open': true}
          },
        ));
        return;
      }
      handler.next(options);
    });
    interceptors.insert(0, accountStatus);
    addTearDown(() => interceptors.remove(accountStatus));
  });
  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
    couponRedeemKycCheckOverride = null;
  });
}

Future<WelfareTestRepository> open(WidgetTester tester,
    {bool completeFirstPage = true,
    MSXCouponCenterCouponStatus status =
        MSXCouponCenterCouponStatus.active}) async {
  final repository = WelfareTestRepository();
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXCouponCenterMyCouponPage(
            status: status,
            repository: repository,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  if (completeFirstPage) {
    repository.requests.single.complete('first', more: true);
    await tester.pumpAndSettle();
  }
  return repository;
}

SmartRefresher list(WidgetTester tester) =>
    tester.widget(find.byType(SmartRefresher));

Iterable<String?> visibleIds(WidgetTester tester) => tester
    .widgetList<MSXCouponCenterCouponWidget>(
      find.byType(MSXCouponCenterCouponWidget),
    )
    .map((widget) => widget.model.couponDistributeRecordId);
