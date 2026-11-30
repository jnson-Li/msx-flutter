import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart'
    as futures_account;
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_state_view.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 合约页「我的卡券」的未登录、失败和空数据状态，需与我的卡券页使用同一套状态视图。
void main() {
  setUp(() async => Lokalise.initMock());

  late MSXRequest http;
  late String previousHost;
  late MSXUserInfoModel? previousUser;
  late InterceptorsWrapper interceptor;
  late ValueNotifier<int> refreshVersion;
  var listRequests = 0;
  const oldCouponBody = '{"rc":0,"result":{"items":['
      '{"couponDistributeRecordId":"old-coupon","couponType":"FUTURE_BONUS",'
      '"userCouponStatus":"ACTIVE"}]}}';
  // 返回 null 表示该次列表请求失败。
  String? listBody;
  var cursorBodies = <String, String>{};
  var deferNextReply = false;
  void Function(String)? replyToDeferredRequest;

  void arrange({required bool loggedIn}) {
    final session = MSXUserInfoCase();
    previousUser = session.getUserInfoCase;
    session.setUserInfoCase =
        loggedIn ? MSXUserInfoModel(userId: 1, token: 'fixture-session') : null;
    http = MSXRequest();
    previousHost = http.host ?? "";
    http.host = 'fixture.invalid';
    listRequests = 0;
    cursorBodies = {};
    refreshVersion = ValueNotifier(0);
    addTearDown(refreshVersion.dispose);
    deferNextReply = false;
    replyToDeferredRequest = null;
    interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      void reply(String data) => handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: data));
      final path = options.uri.path;
      if (path.endsWith('/user-coupon')) {
        listRequests++;
        expectSync(options.queryParameters, isNot(contains('contractScope')));
        expectSync(options.queryParameters, isNot(contains('couponType')));
        expectSync(options.queryParameters['userCouponStatus'], 'ACTIVE');
        if (deferNextReply) {
          deferNextReply = false;
          replyToDeferredRequest = reply;
          return;
        }
        final cursor = options.queryParameters['fromId'];
        final body = cursor == null ? listBody : cursorBodies[cursor];
        if (body == null) {
          handler.reject(DioException(requestOptions: options));
        } else {
          reply(body);
        }
      } else if (path.endsWith('/coupon-task/old-coupon')) {
        reply('{"rc":0,"result":{"taskItemTypeConditions":[]}}');
      } else {
        fail('Unexpected request path: $path');
      }
    });
    http.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      http.dioForTesting.interceptors.remove(interceptor);
      http.host = previousHost;
      MSXUserInfoCase().setUserInfoCase = previousUser;
    });
  }

  Future<Lt> mount(WidgetTester tester) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: CustomScrollView(slivers: [
            ValueListenableBuilder<int>(
              valueListenable: refreshVersion,
              builder: (_, version, __) => MSXFuturesCouponsTabSliver(
                coinType: MSXKlineMarketType.uType,
                refreshVersion: version,
              ),
            ),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return Lt.of(tester.element(find.byType(CustomScrollView)));
  }

  testWidgets('未登录展示统一空态，不请求列表也不提供刷新', (tester) async {
    arrange(loggedIn: false);
    final l10n = await mount(tester);
    expect(find.text(l10n.no_data), findsOneWidget);
    expect(find.byKey(MSXStateView.iconKey), findsOneWidget);
    expect(find.byKey(MSXStateView.buttonKey), findsNothing);
    expect(listRequests, 0);
  });

  testWidgets('加载失败展示统一失败态，刷新后恢复并展示空态', (tester) async {
    arrange(loggedIn: true);
    listBody = null;
    final l10n = await mount(tester);
    expect(find.text(l10n.quota_data_load_failed), findsOneWidget);
    expect(find.text(l10n.quota_check_network_retry), findsOneWidget);
    expect(find.byKey(MSXStateView.buttonKey), findsOneWidget);
    expect(find.text(l10n.no_data), findsNothing);
    final failedRequests = listRequests;

    listBody = '{"rc":0,"result":{"items":[]}}';
    await tester.tap(find.byKey(MSXStateView.buttonKey));
    await tester.pumpAndSettle();
    expect(listRequests, greaterThan(failedRequests));
    expect(find.text(l10n.quota_data_load_failed), findsNothing);
    expect(find.byKey(MSXStateView.buttonKey), findsNothing);
    // 无券时保留列表标题，列表区展示统一空态。
    expect(find.text(l10n.futures_coupons_list_title), findsOneWidget);
    expect(find.text(l10n.no_data), findsOneWidget);
    expect(find.byKey(MSXStateView.iconKey), findsOneWidget);
    expect(find.text(l10n.futures_coupons_no_more_data), findsNothing);
    expect(find.byType(MSXCouponCenterCouponWidget), findsNothing);
  });

  testWidgets('切换账号后旧账号迟到的体验金响应不会覆盖当前列表', (tester) async {
    arrange(loggedIn: true);
    deferNextReply = true;
    final l10n = await mount(tester);
    expect(replyToDeferredRequest, isNotNull);

    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 2, token: 'other-fixture-session');
    listBody = '{"rc":0,"result":{"items":[]}}';
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(listRequests, 2);

    replyToDeferredRequest!(oldCouponBody);
    await tester.pumpAndSettle();
    expect(find.text(l10n.no_data), findsOneWidget);
    expect(find.byType(MSXCouponCenterCouponWidget), findsNothing);
  });

  testWidgets('切换账号时立即移除旧券并关闭旧规则的兑换操作', (tester) async {
    arrange(loggedIn: true);
    final previousOpen = futures_account.hasOpen;
    final previousKyc = couponRedeemKycCheckOverride;
    futures_account.hasOpen = true;
    var kycChecks = 0;
    couponRedeemKycCheckOverride = (_) async {
      kycChecks++;
      return true;
    };
    addTearDown(() {
      futures_account.hasOpen = previousOpen;
      couponRedeemKycCheckOverride = previousKyc;
    });
    listBody = oldCouponBody;
    final l10n = await mount(tester);
    await tester.tap(find.text(l10n.coupon_center_coupon_usage_rules));
    await tester.pumpAndSettle();
    final ruleAction = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(l10n.go_redeem),
    );
    expect(ruleAction, findsOneWidget);

    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 2, token: 'other-fixture-session');
    await tester.tap(ruleAction);
    await tester.pumpAndSettle();
    expect(kycChecks, 0);
    expect(find.text(l10n.redeem_trial_fund_confirm_title), findsNothing);

    deferNextReply = true;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(replyToDeferredRequest, isNotNull);
    expect(find.byType(MSXCouponCenterCouponWidget), findsNothing);
    replyToDeferredRequest!('{"rc":0,"result":{"items":[]}}');
    await tester.pumpAndSettle();
  });

  testWidgets('页面返回与待执行的兑换刷新合并为一次列表请求', (tester) async {
    arrange(loggedIn: true);
    listBody = '{"rc":0,"result":{"items":[]}}';
    await mount(tester);
    expect(listRequests, 1);

    eventBus.fire(MSXFuturesCouponRedeemedEvent(
      coinType: MSXKlineMarketType.uType,
      session: MSXUserInfoCase().sessionGeneration,
    ));
    await tester.pump();
    refreshVersion.value++;
    await tester.pumpAndSettle();
    expect(listRequests, 1);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(listRequests, 2);
  });

  testWidgets('券记录 ID 重复或缺失时仍逐张展示，刷新后无异常', (tester) async {
    arrange(loggedIn: true);
    String coupon(String? id) => '{${id == null ? '' : '"couponDistributeRecordId":"$id",'}'
        '"contractScope":"CRYPTO","userCouponStatus":"ACTIVE",'
        '"currency":"USDT","distributeAmount":1,"underlyingType":"U_BASED"}';
    listBody = '{"rc":0,"result":{"items":['
        '${coupon('dup')},${coupon('dup')},${coupon(null)},${coupon(null)},'
        '${coupon('unique')}]}}';
    await mount(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(MSXCouponCenterCouponWidget), findsNWidgets(5));

    // 刷新后重复与缺失 ID 的卡片继续正常展示。
    refreshVersion.value++;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(MSXCouponCenterCouponWidget), findsNWidgets(5));
    // 卸载后推进时间，释放卡片上的待执行定时器。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('统一列表按原始游标跨页读取两种体验金，其他市场兑换后刷新',
      (tester) async {
    arrange(loggedIn: true);
    listBody = '{"rc":0,"result":{"hasNext":true,"items":['
        '{"couponDistributeRecordId":"crypto","contractScope":"CRYPTO"},'
        '{"couponDistributeRecordId":"grant","couponType":"FUTURE_EXPERIENCE"}]}}';
    cursorBodies['grant'] = '{"rc":0,"result":{"hasNext":false,"items":['
        '{"couponDistributeRecordId":"rwa","contractScope":"RWA"}]}}';
    await mount(tester);
    final cards = find.byType(MSXCouponCenterCouponWidget);
    expect(listRequests, 2);
    expect(
      tester.widgetList<MSXCouponCenterCouponWidget>(cards).map(
            (card) => card.model.couponDistributeRecordId,
          ),
      ['crypto', 'rwa'],
    );

    listBody = '{"rc":0,"result":{"items":['
        '{"couponDistributeRecordId":"crypto","contractScope":"CRYPTO"}]}}';
    eventBus.fire(MSXFuturesCouponRedeemedEvent(
      coinType: MSXKlineMarketType.rwaFutures,
      session: MSXUserInfoCase().sessionGeneration,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(listRequests, 3);
    expect(tester.widget<MSXCouponCenterCouponWidget>(cards)
        .model.couponDistributeRecordId, 'crypto');
  });
}
