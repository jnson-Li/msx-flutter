import 'package:msx/msx_widgets/msx_state_view.dart';
import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart'
    as futures_account;
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_guide_page.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_main_page.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_scope_filter.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_decimal.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_rule_sheet.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'msx_my_welfare_fixture.dart';

void main() {
  setUpWelfareTests();

  test('通用券种值保持兼容，旧体验金默认币币合约', () {
    const types = {
      'FUTURE_EXPERIENCE': MSXCouponCenterType.futureExperience,
      'FUTURE_BONUS': MSXCouponCenterType.futureBonus,
      'DEDUCTION': MSXCouponCenterType.deduction,
    };
    expect(MSXCouponCenterType.values.map((type) => type.value), types.keys);
    for (final entry in types.entries) {
      final coupon =
          MSXCouponCenterCouponModel.fromJson({'couponType': entry.key});
      expect(coupon.couponType, entry.value);
      expect(coupon.toJson()['couponType'], entry.key);
      expect(
          coupon.contractScope,
          entry.value == MSXCouponCenterType.futureBonus
              ? MSXCouponContractScope.crypto
              : null);
    }
  });

  test('卡券金额保留极小值和大额尾数，费率按十进制截断', () {
    final coupon = MSXCouponCenterCouponModel.fromJson({
      'distributeAmount': '0.00000000000000001',
      'balanceLowerLimit': '9007199254740992.001',
      'deductionRatio': '0.58',
      'currentValue': 0,
      'thresholdValue': '0',
    });
    expect(coupon.toJson()['distributeAmount'], '0.00000000000000001');
    expect(coupon.toJson()['balanceLowerLimit'], '9007199254740992.001');
    expect(
        formatCouponDeductionRatio(coupon.deductionRatio, scale: 2), '58.00%');
    expect(formatCouponDeductionRatio(Decimal.parse('0.58009'), scale: 2),
        '58.00%');
    expect(couponTaskProgress(coupon.currentValue, coupon.thresholdValue), 0);
    expect(parseCouponDecimal('NaN'), isNull);
    expect(
      () => MSXCouponCenterCouponModel.fromJson({'balanceLowerLimit': 'NaN'}),
      throwsFormatException,
    );
  });

  testWidgets('右上角打开使用说明，关闭后恢复卡券列表', (tester) async {
    final repository = WelfareTestRepository();
    final router = GoRouter(
      initialLocation: '/coupon-center',
      routes: [
        GoRoute(
          path: '/coupon-center',
          builder: (_, __) => MSXCouponCenterMainPage(repository: repository),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    );
    await tester.pump();
    repository.requests.single.complete('active');
    await tester.pumpAndSettle();

    final toolbar = tester.widget<NavigationToolbar>(find.descendant(
      of: find.byType(MSXJCAppBar),
      matching: find.byType(NavigationToolbar),
    ));
    await tester.tap(find.descendant(
      of: find.byWidget(toolbar.trailing!),
      matching: find.byType(InkWell),
    ));
    await tester.pumpAndSettle();
    final guide = find.byType(MSXCouponCenterGuidePage);
    expect(guide, findsOneWidget);
    final l10n = Lt.of(tester.element(guide));
    expect(find.text(l10n.coupon_center_guide_title), findsOneWidget);

    // 点击遮罩区域关闭弹窗
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(guide, findsNothing);
    expect(visibleIds(tester), ['active']);
    expect(repository.requests, hasLength(1));
  });

  testWidgets('我的卡券页签左对齐，默认待兑换并按状态切换请求', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = WelfareTestRepository();
    final theme = MSXAppThemeData.light();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: theme,
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCouponCenterMainPage(repository: repository),
        ),
      ),
    );
    await tester.pump();
    expect(
        repository.requests.single.status, MSXCouponCenterCouponStatus.active);
    repository.requests.single.complete('active');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['active']);

    // 使用 App 的 Material 2 主题核对页签和筛选按钮的可见左边缘。
    final filterButton = find.descendant(
      of: find.byType(MSXFilterWidget),
      matching: find.byType(Material),
    );
    expect(tester.getTopLeft(find.byType(Tab).first).dx,
        closeTo(tester.getTopLeft(filterButton).dx, 0.01));
    expect(tester.widgetList<Tab>(find.byType(Tab)).map((tab) => tab.text),
        ['待兑换', '待使用', '已使用', '已过期']);
    expect(find.widgetWithText(Tab, '待激活'), findsNothing);

    // 待使用页签请求 USING 状态。
    await tester.tap(find.widgetWithText(Tab, '待使用'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(repository.requests.last.status, MSXCouponCenterCouponStatus.using);
    repository.requests.last.complete('using');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), contains('using'));

    await tester.tap(find.widgetWithText(Tab, '待兑换'));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), contains('active'));

    const targets = {
      MSXCouponCenterCouponStatus.used: '已使用',
      MSXCouponCenterCouponStatus.expire: '已过期',
    };
    for (final entry in targets.entries) {
      final status = entry.key;
      await tester.tap(find.widgetWithText(Tab, entry.value));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repository.requests.last.status, status);
      repository.requests.last.complete(status.value);
      await tester.pumpAndSettle();
      expect(visibleIds(tester), contains(status.value));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('券面随状态和主题切换，使用与规则入口分别响应', (tester) async {
    var useTaps = 0;
    var ruleTaps = 0;
    final date = DateTime(2025, 10, 23, 11, 50, 31);
    final coupon = MSXCouponCenterCouponModel(
      couponType: MSXCouponCenterType.futureBonus,
      couponExpireTime: date.millisecondsSinceEpoch,
      distributeAmount: Decimal.parse('728.45'),
      currency: 'usdt',
    )..couponUsedTime = DateTime(2025, 10, 20, 9).millisecondsSinceEpoch;

    Future<void> show(MSXCouponCenterCouponStatus status,
        {bool dark = false, Locale locale = const Locale('zh', 'CN')}) async {
      coupon.userCouponStatus = status;
      await tester.pumpWidget(
        MSXAppTheme(
          theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 320,
                  child: MSXCouponCenterCouponWidget(
                    model: coupon,
                    useAction: () => useTaps++,
                    taskAction: () => ruleTaps++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    String ticketAsset() =>
        (tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader
                as SvgAssetLoader)
            .assetName;

    Color? textColor(String label) =>
        tester.widget<Text>(find.text(label)).style?.color;

    void expectInactiveStyle(String statusLabel, MSXAppThemeData theme,
        {required bool dark}) {
      final colors = theme.colors;
      final mutedColor = dark ? colors.textSecond : colors.textDisable;
      for (final label in ['合约券', '728.45', 'USDT', statusLabel]) {
        expect(textColor(label), mutedColor);
      }
      expect(textColor('币币合约体验金'), colors.textFirst);
      expect(textColor('使用规则'), colors.textSecond);
      final badge = tester
          .element(find.text(statusLabel))
          .findAncestorWidgetOfExactType<Material>()!;
      expect(badge.color, colors.btnSoft);
    }

    await show(MSXCouponCenterCouponStatus.active);
    expect(ticketAsset(), endsWith('/coupon_right_high_icon.svg'));
    expect(find.text('合约券'), findsOneWidget);
    expect(find.text('728.45'), findsOneWidget);
    expect(find.text('USDT'), findsOneWidget);
    expect(find.text('2025-10-23 11:50:31'), findsOneWidget);
    final ticket = tester.getRect(find.byType(SvgPicture));
    final rules = tester.getRect(find.text('使用规则'));
    final l10n =
        Lt.of(tester.element(find.byType(MSXCouponCenterCouponWidget)));
    final redeem = find.text(l10n.go_redeem);
    final action = tester.getRect(redeem);
    expect(ticket.size, const Size(101, 85));
    expect(ticket.right, lessThan(rules.left));
    expect(rules.right, lessThan(action.left));
    await tester.tap(redeem);
    await tester.tap(find.text('使用规则'));
    expect(useTaps, 1);
    expect(ruleTaps, 1);

    await show(MSXCouponCenterCouponStatus.used);
    expect(ticketAsset(), endsWith('/coupon_left_gray_icon.svg'));
    expectInactiveStyle('已使用', MSXAppThemeData.light(), dark: false);
    expect(find.text('有效期至：'), findsOneWidget);
    expect(find.text('2025-10-23 11:50:31'), findsOneWidget);
    expect(find.text('2025-10-20 09:00:00'), findsNothing);
    await tester.tap(find.text('已使用'));
    await tester.tap(find.text('使用规则'));
    expect(useTaps, 1);
    expect(ruleTaps, 2);

    await show(MSXCouponCenterCouponStatus.expire);
    expectInactiveStyle('已过期', MSXAppThemeData.light(), dark: false);
    expect(find.text('2025-10-23 11:50:31'), findsOneWidget);
    await tester.tap(find.text('已过期'));
    expect(useTaps, 1);

    coupon.couponExpireTime = null;
    await show(MSXCouponCenterCouponStatus.used, dark: true);
    expect(ticketAsset(), endsWith('/coupon_left_gray_icon_dark.svg'));
    expectInactiveStyle('已使用', MSXAppThemeData.dark(), dark: true);
    expect(find.text('有效期至：'), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    expect(find.text('2025-10-20 09:00:00'), findsNothing);

    coupon.contractScope = MSXCouponContractScope.rwa;
    await show(MSXCouponCenterCouponStatus.active);
    expect(find.text('RWA合约体验金'), findsOneWidget);
    expect(ticketAsset(), endsWith('/coupon_right_high_icon.svg'));
    expect(find.text(l10n.coupon_center_use_coming_soon), findsNothing);
    await tester.tap(find.text(l10n.go_redeem));
    await tester.tap(find.text('使用规则'));
    expect(useTaps, 2);
    expect(ruleTaps, 3);

    coupon.contractScope = null;
    for (final type in [
      MSXCouponCenterType.futureExperience,
      MSXCouponCenterType.deduction,
    ]) {
      coupon.couponType = type;
      await show(MSXCouponCenterCouponStatus.active);
      final context = tester.element(find.byType(MSXCouponCenterCouponWidget));
      expect(find.text(type.name(context)), findsOneWidget);
      // 赠金和抵扣金不支持兑换，只显示状态文案，点击不触发操作。
      await tester
          .tap(find.text(l10n.coupon_center_coupon_status_pending_redeem));
      expect(useTaps, 2);
    }

    // 待使用：币币和 RWA 合约体验金显示「去使用」并可点击，其余券种只显示状态。
    coupon.couponType = MSXCouponCenterType.futureBonus;
    for (final scope in MSXCouponContractScope.values) {
      coupon.contractScope = scope;
      await show(MSXCouponCenterCouponStatus.using);
      final before = useTaps;
      await tester.tap(find.text(l10n.coupon_center_to_use));
      expect(useTaps, before + 1, reason: '$scope');
      expect(find.text(l10n.go_redeem), findsNothing);
    }
    coupon.couponType = MSXCouponCenterType.futureExperience;
    coupon.contractScope = null;
    await show(MSXCouponCenterCouponStatus.using);
    expect(find.text(l10n.coupon_center_to_use), findsNothing);
    expect(find.text(l10n.coupon_center_coupon_status_active), findsOneWidget);

    // 在 320 px 深色英文券面上确认规则与主按钮都能点击。
    coupon.couponType = MSXCouponCenterType.futureBonus;
    coupon.contractScope = MSXCouponContractScope.crypto;
    await show(MSXCouponCenterCouponStatus.active,
        dark: true, locale: const Locale('en'));
    final english =
        Lt.of(tester.element(find.byType(MSXCouponCenterCouponWidget)));
    final englishRules = find.text(english.coupon_center_coupon_usage_rules);
    final englishRedeem = find.text(english.go_redeem);
    expect(tester.getRect(englishRules).right,
        lessThan(tester.getRect(englishRedeem).left));
    final ruleBefore = ruleTaps;
    final useBefore = useTaps;
    await tester.tap(englishRules);
    await tester.tap(englishRedeem);
    expect(ruleTaps, ruleBefore + 1);
    expect(useTaps, useBefore + 1);
  });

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

  testWidgets('首次加载失败展示统一失败态，刷新后无数据展示统一空态', (tester) async {
    final repository = await open(tester, completeFirstPage: false);
    repository.requests.single.response.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    final l10n = Lt.of(tester.element(find.byType(MSXFilterWidget)));

    // 失败态：标题、说明和刷新入口，不能当作「暂无数据」。
    expect(find.text(l10n.quota_data_load_failed), findsOneWidget);
    expect(find.text(l10n.quota_check_network_retry), findsOneWidget);
    expect(find.byKey(MSXStateView.buttonKey), findsOneWidget);
    expect(find.text(l10n.no_data), findsNothing);

    await tester.tap(find.byKey(MSXStateView.buttonKey));
    await tester.pump();
    // 点击刷新重新请求第一页，期间回到加载占位。
    expect(repository.requests, hasLength(2));
    expect(repository.requests.last.cursor, isNull);
    expect(find.byKey(MSXStateView.buttonKey), findsNothing);

    repository.requests.last.response
        .complete(MSXCouponCenterCouponPaging(hasNext: false, items: []));
    await tester.pumpAndSettle();
    expect(find.text(l10n.no_data), findsOneWidget);
    expect(find.byKey(MSXStateView.iconKey), findsOneWidget);
    expect(find.byKey(MSXStateView.buttonKey), findsNothing);
    expect(find.text(l10n.quota_data_load_failed), findsNothing);
  });

  group('页签券数量', () {
    Future<WelfareTestRepository> openMain(WidgetTester tester,
        {Future<List<MSXCouponCenterCouponCountModel>?> Function()?
            counts}) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = WelfareTestRepository();
      if (counts != null) repository.counts = counts;
      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXCouponCenterMainPage(repository: repository),
          ),
        ),
      );
      await tester.pump();
      repository.requests.single.complete('active');
      await tester.pumpAndSettle();
      return repository;
    }

    List<String?> tabTexts(WidgetTester tester) => tester
        .widgetList<Tab>(find.byType(Tab))
        .map((tab) => tab.text)
        .toList();

    MSXCouponCenterCouponCountModel count(
            MSXCouponCenterCouponStatus status, int? value) =>
        MSXCouponCenterCouponCountModel(
            userCouponStatusEnum: status, couponCount: value);

    testWidgets('有券的页签标题追加数量，数量为 0 或缺失的不显示', (tester) async {
      await openMain(tester,
          counts: () async => [
                count(MSXCouponCenterCouponStatus.active, 1),
                count(MSXCouponCenterCouponStatus.using, 2),
                count(MSXCouponCenterCouponStatus.used, 0),
                // 已过期没有返回，也不展示数量。
              ]);
      expect(tabTexts(tester), ['待兑换(1)', '待使用(2)', '已使用', '已过期']);
    });

    testWidgets('数量接口失败或没有数据时页签保持原标题，列表不受影响', (tester) async {
      await openMain(tester, counts: () async => throw StateError('offline'));
      expect(tabTexts(tester), ['待兑换', '待使用', '已使用', '已过期']);
      expect(visibleIds(tester), ['active']);
    });

    testWidgets('下拉刷新后重新读取数量，旧响应不会覆盖新响应', (tester) async {
      var calls = 0;
      final first = Completer<List<MSXCouponCenterCouponCountModel>?>();
      final repository = await openMain(tester, counts: () {
        calls++;
        return calls == 1
            ? first.future
            : Future.value([count(MSXCouponCenterCouponStatus.using, 5)]);
      });
      // 首次请求仍在途时发起刷新，新响应先返回。
      list(tester).onRefresh!();
      await tester.pumpAndSettle();
      expect(repository.countCalls, 2);
      expect(tabTexts(tester), ['待兑换', '待使用(5)', '已使用', '已过期']);
      // 旧请求之后才返回，不能覆盖已展示的新数量。
      first.complete([count(MSXCouponCenterCouponStatus.using, 9)]);
      await tester.pumpAndSettle();
      expect(tabTexts(tester), ['待兑换', '待使用(5)', '已使用', '已过期']);
    });

    testWidgets('切换适用合约后，列表与当前页签数量按同一市场查询', (tester) async {
      const active = MSXCouponCenterCouponStatus.active;
      const using = MSXCouponCenterCouponStatus.using;
      const rwa = MSXCouponContractScope.rwa;
      final repository = await openMain(tester,
          counts: () async => [
                count(active, 10),
                count(using, 8),
              ]);
      repository.counts = () async => [count(active, 2), count(using, 1)];
      final filter = find.byType(MSXFilterWidget);
      final context = tester.element(filter);
      await tester.tap(find.descendant(
        of: filter,
        matching: find.text(Lt.of(context).coupon_center_coupon_all_type),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text(rwa.label(context)));
      await tester.pumpAndSettle();

      expect(repository.countScopes, [null, rwa]);
      expect(repository.requests.last.scope, rwa);
      repository.requests.last.complete('rwa');
      await tester.pumpAndSettle();
      expect(visibleIds(tester), ['rwa']);
      expect(tabTexts(tester), ['待兑换(2)', '待使用(8)', '已使用', '已过期']);

      list(tester).onRefresh!();
      expect(repository.countScopes, [null, rwa, rwa, null]);
      expect(repository.requests.last.scope, rwa);
      repository.requests.last.complete('rwa');
      await tester.pumpAndSettle();
    });
  });

  testWidgets('待使用页签同样展示统一失败态和空态', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = WelfareTestRepository();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXCouponCenterMainPage(repository: repository),
        ),
      ),
    );
    await tester.pump();
    repository.requests.single.complete('active');
    await tester.pumpAndSettle();
    final l10n = Lt.of(tester.element(find.byType(MSXCouponCenterMainPage)));

    // 切到待使用后请求失败：展示失败态，不能显示「暂无数据」。
    await tester.tap(find.widgetWithText(Tab, '待使用'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(repository.requests.last.status, MSXCouponCenterCouponStatus.using);
    repository.requests.last.response.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.quota_data_load_failed), findsOneWidget);
    expect(find.text(l10n.no_data), findsNothing);

    // 刷新后没有待使用券：展示统一空态。
    await tester.tap(find.byKey(MSXStateView.buttonKey));
    await tester.pump();
    expect(repository.requests.last.status, MSXCouponCenterCouponStatus.using);
    repository.requests.last.response
        .complete(MSXCouponCenterCouponPaging(hasNext: false, items: []));
    await tester.pumpAndSettle();
    expect(find.text(l10n.no_data), findsOneWidget);
    expect(find.byKey(MSXStateView.buttonKey), findsNothing);
  });

  testWidgets('已有券时刷新失败保留列表，不切换成失败态', (tester) async {
    final repository = await open(tester);
    list(tester).onRefresh!();
    expect(repository.requests, hasLength(2));
    repository.requests.last.response.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['first']);
    expect(find.byKey(MSXStateView.buttonKey), findsNothing);
  });

  testWidgets('待使用的全部类型展示赠金和抵扣金，并继续分页', (tester) async {
    const status = MSXCouponCenterCouponStatus.active;
    final repository =
        await open(tester, completeFirstPage: false, status: status);
    MSXCouponCenterCouponModel coupon(String id, MSXCouponCenterType type) =>
        MSXCouponCenterCouponModel(
          couponDistributeRecordId: id,
          userCouponStatus: status,
          couponType: type,
        );

    final grant = coupon('grant', MSXCouponCenterType.futureExperience);
    final deduction = coupon('deduction', MSXCouponCenterType.deduction);
    final crypto = coupon('crypto', MSXCouponCenterType.futureBonus);
    final rwa = MSXCouponCenterCouponModel(
      couponDistributeRecordId: 'rwa',
      contractScope: MSXCouponContractScope.rwa,
      userCouponStatus: MSXCouponCenterCouponStatus.using,
    );
    final first = repository.requests.single;
    expect(first.status?.value, 'ACTIVE');
    expect(first.scope, isNull);
    first.response.complete(MSXCouponCenterCouponPaging(
      hasNext: true,
      items: [grant],
    ));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['grant']);
    expect(repository.requests, hasLength(1));

    list(tester).onLoading!();
    expect(repository.requests.last.cursor, 'grant');
    expect(repository.requests.last.scope, isNull);
    repository.requests.last.response.complete(MSXCouponCenterCouponPaging(
      hasNext: true,
      items: [crypto, deduction],
    ));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['grant', 'crypto', 'deduction']);

    list(tester).onLoading!();
    expect(repository.requests.last.cursor, 'deduction');
    repository.requests.last.response.complete(MSXCouponCenterCouponPaging(
      hasNext: false,
      items: [rwa],
    ));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['grant', 'crypto', 'deduction', 'rwa']);
    expect(list(tester).controller.footerStatus, LoadStatus.noMore);
  });

  testWidgets('赠金规则底部弹窗保留杠杆和单交易对限制', (tester) async {
    final repository = await open(
      tester,
      completeFirstPage: false,
      status: MSXCouponCenterCouponStatus.active,
    );
    repository.requests.single.response.complete(MSXCouponCenterCouponPaging(
      items: [
        MSXCouponCenterCouponModel(
          couponDistributeRecordId: 'grant',
          couponType: MSXCouponCenterType.futureExperience,
          userCouponStatus: MSXCouponCenterCouponStatus.active,
          lever: 5,
          symbol: 'btc_usdt',
          underlyingType: 'COIN_BASED',
        ),
      ],
    ));
    await tester.pumpAndSettle();

    final l10n =
        Lt.of(tester.element(find.byType(MSXCouponCenterCouponWidget)));
    await tester.tap(find.text(l10n.coupon_center_coupon_usage_rules));
    expect(repository.taskIds, ['grant']);
    repository.task.complete(MSXCouponCenterCouponTaskModel());
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(MSX_CouponRuleContent), findsOneWidget);
    expect(find.text(l10n.coupon_center_lever_limit), findsOneWidget);
    expect(find.text('5X'), findsOneWidget);
    expect(find.text(l10n.coupon_center_symbol_limit), findsOneWidget);
    expect(find.text('BTC_USDT'), findsOneWidget);
    expect(find.text(l10n.deduction_ratio), findsNothing);
    expect(find.text(l10n.type), findsNothing);
    expect(find.text(l10n.futures_coupons_coin_contract), findsNothing);
  });

  for (final status in [
    MSXCouponCenterCouponStatus.init,
    MSXCouponCenterCouponStatus.active,
  ]) {
    testWidgets('币币合约体验金规则按钮保留原操作 $status', (tester) async {
      final repository = WelfareTestRepository();
      final previousKey = Global.navigatorKey;
      final previousAccountStatus = futures_account.hasOpen;
      final previousEventBus = eventBus;
      final navigatorKey = GlobalKey<NavigatorState>();
      Global.navigatorKey = navigatorKey;
      futures_account.hasOpen = true;
      eventBus = MSXEventBus();
      final tradeSymbols = <String?>[];
      final subscription = eventBus.onSticky<MSXFuturesTabSelectEvent>().listen(
            (event) => tradeSymbols.add(event.symbol),
          );
      addTearDown(() async {
        await subscription.cancel();
        eventBus.destroy();
        eventBus = previousEventBus;
        Global.navigatorKey = previousKey;
        futures_account.hasOpen = previousAccountStatus;
      });
      final router = GoRouter(
        navigatorKey: navigatorKey,
        initialLocation: '/coupons',
        routes: [
          GoRoute(
            path: '/coupons',
            builder: (_, __) => Scaffold(
              body: MSXCouponCenterMyCouponPage(
                status: status,
                repository: repository,
              ),
            ),
          ),
          GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(body: Text('home')),
          ),
        ],
      );
      addTearDown(router.dispose);
      // 模拟已开通合约，通过真实列表入口验证按钮关闭规则后进入原流程。
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          builder: EasyLoading.init(),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ));
      await tester.pump();
      repository.requests.single.complete('trial-fund');
      await tester.pumpAndSettle();
      final l10n =
          Lt.of(tester.element(find.byType(MSXCouponCenterCouponWidget)));
      await tester.tap(find.text(l10n.coupon_center_coupon_usage_rules));
      repository.task.complete(MSXCouponCenterCouponTaskModel(
        taskItemTypeConditions: [
          MSXCouponCenterTaskConditionModel(
            isFinished: false,
            taskItemType: MSXCouponCenterTaskItemType.futuresFirstTradeVolume,
            taskItemTypeConditions: '10',
          ),
        ],
      ));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      expect(find.byType(MSX_CouponRuleContent), findsOneWidget);
      final isPending = status == MSXCouponCenterCouponStatus.init;
      final action = isPending ? l10n.coupon_center_to_active : l10n.go_redeem;
      final button = find.descendant(of: sheet, matching: find.text(action));
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      // 规则弹窗已关闭；兑换确认同样是底部弹窗，因此按规则内容判断。
      expect(find.byType(MSX_CouponRuleContent), findsNothing);
      if (isPending) {
        // 合约深链返回首页并发送交易页切换事件。
        expect(find.text('home'), findsOneWidget);
        expect(tradeSymbols, ['btc_usdt']);
      } else {
        expect(find.text(l10n.redeem_trial_fund_confirm_title), findsOneWidget);
        expect(tradeSymbols, isEmpty);
      }
    });
  }

  testWidgets('筛选只提供全部和两种合约，切换后忽略旧分页响应', (tester) async {
    final repository = await open(tester);
    list(tester).onLoading!();
    final stale = repository.requests.last;

    final filter = find.byType(MSXFilterWidget);
    final context = tester.element(filter);
    final l10n = Lt.of(context);
    const scope = MSXCouponContractScope.crypto;
    final sheet = find.byType(BottomSheet);
    Finder option(String label) =>
        find.descendant(of: sheet, matching: find.text(label));

    // 通过真实筛选入口检查共用弹窗的标题和当前选中项。
    Future<void> openFilter(String selectedLabel) async {
      await tester.tap(find.descendant(
        of: filter,
        matching: find.text(selectedLabel),
      ));
      await tester.pumpAndSettle();
      expect(option(l10n.coupon_center_filter_type_title), findsOneWidget);
      final check =
          find.descendant(of: sheet, matching: find.byType(SvgPicture));
      expect(check, findsOneWidget);
      expect(tester.getCenter(check).dy,
          closeTo(tester.getCenter(option(selectedLabel)).dy, 0.01));
    }

    await openFilter(l10n.coupon_center_coupon_all_type);
    const rwaScope = MSXCouponContractScope.rwa;
    final sheetTexts = find.descendant(of: sheet, matching: find.byType(Text));
    expect(tester.widgetList<Text>(sheetTexts).map((text) => text.data), [
      l10n.coupon_center_filter_type_title,
      l10n.coupon_center_coupon_all_type,
      scope.label(context),
      rwaScope.label(context),
    ]);
    await tester.tap(option(scope.label(context)));
    await tester.pumpAndSettle();

    final latest = repository.requests.last;
    expect(latest.scope?.value, 'CRYPTO');
    expect(latest.cursor, isNull);
    latest.complete('filtered');
    await tester.pumpAndSettle();
    stale.complete('stale');
    await tester.pumpAndSettle();

    expect(visibleIds(tester), ['filtered']);

    await openFilter(scope.label(context));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(repository.requests.last, same(latest));
    expect(sheet, findsNothing);

    await openFilter(scope.label(context));
    await tester.tap(option(rwaScope.label(context)));
    await tester.pumpAndSettle();
    final rwa = repository.requests.last;
    expect(rwa, isNot(same(latest)));
    expect(rwa.scope?.value, 'RWA');
    expect(rwa.cursor, isNull);
    // 接口若返回其他券种或市场，按原始页游标继续查同一适用合约。
    rwa.response.complete(MSXCouponCenterCouponPaging(hasNext: true, items: [
      MSXCouponCenterCouponModel(
        couponDistributeRecordId: 'crypto',
        contractScope: scope,
      ),
      MSXCouponCenterCouponModel(
        couponDistributeRecordId: 'deduction',
        couponType: MSXCouponCenterType.deduction,
      ),
    ]));
    await tester.pump();
    final rwaNext = repository.requests.last;
    expect(rwaNext.cursor, 'deduction');
    expect(rwaNext.scope?.value, 'RWA');
    rwaNext.complete('rwa', deductionRatio: Decimal.parse('0.58'));
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['rwa']);

    await tester.tap(find.text(l10n.coupon_center_coupon_usage_rules));
    expect(repository.taskIds, ['rwa']);
    repository.task.complete(MSXCouponCenterCouponTaskModel());
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: sheet, matching: find.text('58%')), findsOneWidget);
    expect(find.text(l10n.futures_balance_own_funds), findsNothing);
    expect(find.descendant(of: sheet, matching: find.text(l10n.go_redeem)),
        findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.byType(Dialog), findsNothing);

    await openFilter(rwaScope.label(context));
    await tester.tap(option(l10n.coupon_center_coupon_all_type));
    await tester.pumpAndSettle();
    final reset = repository.requests.last;
    expect(reset, isNot(same(rwa)));
    expect(reset.scope, isNull);
    expect(reset.cursor, isNull);
    reset.complete('all');
    await tester.pumpAndSettle();
    expect(visibleIds(tester), ['all']);
  });
}
