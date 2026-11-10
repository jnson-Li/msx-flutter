import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:msx/msx_welfare_center/msx_welfare_center_my_task_page.dart';
import 'package:msx/msx_welfare_center/msx_welfare_center_my_welfare_page.dart';
import 'package:msx/msx_welfare_center/msx_widget/msx_welfare_center_coupon_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class _Request {
  _Request(this.cursor, this.type);
  final String? cursor;
  final MSXWelfareCenterCouponType? type;
  final response = Completer<MSXWelfareCenterCouponPaging?>();

  void complete(String id, {bool more = false}) {
    response.complete(
      MSXWelfareCenterCouponPaging(
        hasNext: more,
        hasPrev: cursor != null,
        items: [
          MSXWelfareCenterCouponModel(
            couponDistributeRecordId: id,
            userCouponStatus: MSXWelfareCenterCouponStatus.init,
            couponType: MSXWelfareCenterCouponType.futureExperience,
          ),
        ],
      ),
    );
  }
}

class _Repository extends MSXWelfareCenterRepository {
  final requests = <_Request>[];
  final task = Completer<MSXWelfareCenterCouponTaskModel?>();
  final taskIds = <String>[];

  @override
  Future<MSXWelfareCenterCouponPaging?> welfareUserCoupon({
    MSXWelfareCenterCouponStatus? status,
    MSXWelfareCenterCouponType? type,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) {
    final request = _Request(id, type);
    requests.add(request);
    return request.response.future;
  }

  @override
  Future<MSXWelfareCenterCouponTaskModel?> welfareCouponTask(String id) {
    taskIds.add(id);
    return task.future;
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
  });
  tearDown(() => MSXUserInfoCase().setUserInfoCase = null);

  Future<_Repository> open(WidgetTester tester) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXWelfareCenterMyWelfarePage(
              status: MSXWelfareCenterCouponStatus.init,
              repository: repository,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    repository.requests.single.complete('first', more: true);
    await tester.pumpAndSettle();
    return repository;
  }

  SmartRefresher list(WidgetTester tester) =>
      tester.widget(find.byType(SmartRefresher));

  Iterable<String?> visibleIds(WidgetTester tester) => tester
      .widgetList<MSXWelfareCenterCouponWidget>(
        find.byType(MSXWelfareCenterCouponWidget),
      )
      .map((widget) => widget.model.couponDistributeRecordId);

  testWidgets('分页失败保留券列表，重试沿用同一游标', (tester) async {
    final repository = await open(tester);
    list(tester).onLoading!();
    list(tester).onLoading!();
    expect(repository.requests, hasLength(2));
    repository.requests.last.response.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['first']);
    expect(list(tester).controller.footerStatus, LoadStatus.failed);

    list(tester).onLoading!();
    repository.requests.last.complete('second');
    await tester.pumpAndSettle();
    expect(repository.requests.map((r) => r.cursor), [null, 'first', 'first']);
    expect(visibleIds(tester), ['first', 'second']);
  });

  testWidgets('切换券类型后，旧分页响应不会混入新列表', (tester) async {
    final repository = await open(tester);
    list(tester).onLoading!();
    final stale = repository.requests.last;

    final filter = find.byType(MSXFilterWidget);
    final context = tester.element(filter);
    const type = MSXWelfareCenterCouponType.futureBonus;
    tester.widget<MSXFilterWidget>(filter).tapAction!();
    await tester.pumpAndSettle();
    await tester.tap(find.text(type.name(context)).last);
    await tester.pumpAndSettle();

    final latest = repository.requests.last;
    expect(latest.type, type);
    expect(latest.cursor, isNull);
    latest.complete('filtered');
    await tester.pumpAndSettle();
    stale.complete('stale');
    await tester.pumpAndSettle();

    expect(visibleIds(tester), ['filtered']);
  });

  testWidgets('退出登录后，迟到的列表响应不会展示旧账号券', (tester) async {
    final repository = await open(tester);
    list(tester).onRefresh!();
    MSXUserInfoCase().setUserInfoCase = null;
    repository.requests.last.complete('stale');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), isEmpty);
  });

  testWidgets('同账号换令牌后保留列表并接收在途分页', (tester) async {
    final repository = await open(tester);
    list(tester).onLoading!();
    MSXUserInfoCase().setUserAccessToken = 'fixture-rotated';
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-reloaded');
    repository.requests.last.complete('second');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['first', 'second']);
  });

  testWidgets('切换子账号后丢弃在途分页，并从首页加载新账号', (tester) async {
    final userCase = MSXUserInfoCase();
    userCase.setUserInfoCase =
        MSXUserInfoModel(userId: 1, accountId: 10, token: 'fixture-session');
    final repository = await open(tester);
    list(tester).onLoading!();
    final stale = repository.requests.last;
    expect(stale.cursor, 'first');

    userCase.setUserInfoCase =
        MSXUserInfoModel(userId: 1, accountId: 11, token: 'fixture-subaccount');
    stale.complete('old-account');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), isEmpty);

    list(tester).onRefresh!();
    final fresh = repository.requests.last;
    expect(fresh, isNot(same(stale)));
    expect(fresh.cursor, isNull);
    fresh.complete('new-account');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['new-account']);
  });

  testWidgets('页面销毁后，迟到的任务详情不会弹窗', (tester) async {
    final repository = await open(tester);
    tester
        .widget<MSXWelfareCenterCouponWidget>(
          find.byType(MSXWelfareCenterCouponWidget),
        )
        .taskAction!();
    expect(repository.taskIds, ['first']);

    await tester.pumpWidget(const MaterialApp(home: Text('Exited')));
    repository.task.complete(MSXWelfareCenterCouponTaskModel());
    await tester.pumpAndSettle();
    expect(find.text('Exited'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
