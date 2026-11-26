import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'msx_my_welfare_fixture.dart';

void main() {
  setUpWelfareTests();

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
    final coupon = find.byType(MSXCouponCenterCouponWidget);
    final l10n = Lt.of(tester.element(coupon));
    await tester.tap(find.descendant(
      of: coupon,
      matching: find.text(l10n.coupon_center_coupon_usage_rules),
    ));
    expect(repository.taskIds, ['first']);

    await tester.pumpWidget(const MaterialApp(home: Text('Exited')));
    repository.task.complete(MSXCouponCenterCouponTaskModel());
    await tester.pumpAndSettle();
    expect(find.text('Exited'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('不同状态页快速打开规则时，各自查询对应卡券', (tester) async {
    final pending = WelfareTestRepository();
    final using = WelfareTestRepository();
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: Row(children: [
            Expanded(
              child: MSXCouponCenterMyCouponPage(
                status: MSXCouponCenterCouponStatus.active,
                repository: pending,
              ),
            ),
            Expanded(
              child: MSXCouponCenterMyCouponPage(
                status: MSXCouponCenterCouponStatus.using,
                repository: using,
              ),
            ),
          ]),
        ),
      ),
    ));
    await tester.pump();
    pending.requests.single.complete('pending');
    using.requests.single.complete('using');
    await tester.pumpAndSettle();
    final l10n = Lt.of(tester.element(find.byType(Scaffold)));
    final rules = find.text(l10n.coupon_center_coupon_usage_rules);
    expect(rules, findsNWidgets(2));

    await tester.tap(rules.at(0));
    await tester.tap(rules.at(1));
    expect(pending.taskIds, ['pending']);
    expect(using.taskIds, ['using']);

    pending.task.complete(null);
    using.task.complete(null);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
