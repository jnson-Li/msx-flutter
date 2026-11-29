import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_new_funding_history_page.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 页面交互测试用内存仓储：隔离网络，提供各业务 Tab 的样例数据。
class _MockHistoryPageRepository extends MSXWalletRepository {
  int airdropCalls = 0;

  @override
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) async {
    if (query.bizScene == 'WELFARE') {
      return const MSXNewFundingRecordPage(
        hasNext: false,
        items: [
          MSXNewFundingRecord(
            id: 'welfare-1',
            currency: 'USDT',
            amount: '0.02400000',
            side: 'ADD',
            type: 'FUND_STD_ADD',
            bizType: 'FUND',
            toBizType: null,
            timestamp: 1791247923000,
            bizScene: 'WELFARE.BLIND_BOX',
            remark: '{BlindBox}{刷卡任务}',
            state: 'SUCCESS',
          ),
        ],
      );
    }
    if (query.bizScene == 'XCARD') {
      return const MSXNewFundingRecordPage(
        hasNext: false,
        items: [
          MSXNewFundingRecord(
            id: 'xc-manual',
            currency: 'USDT',
            amount: '10.00000000',
            side: 'ADD',
            type: 'FUND_STD_ADD',
            bizType: 'FUND',
            toBizType: null,
            timestamp: 1791247926000,
            bizScene: 'XCARD.MANUAL_RECHARGE',
            remark: 'ignored-backend-remark',
            state: 'SUCCESS',
          ),
          MSXNewFundingRecord(
            id: 'xc-first',
            currency: 'USDT',
            amount: '20.00000000',
            side: 'SUB',
            type: 'FUND_STD_SUB',
            bizType: 'FUND',
            toBizType: null,
            timestamp: 1791247925000,
            bizScene: 'XCARD.FIRST_RECHARGE',
            remark: '0098',
            state: 'SUCCESS',
          ),
          MSXNewFundingRecord(
            id: 'xc-withdraw',
            currency: 'USDT',
            amount: '30.00000000',
            side: 'ADD',
            type: 'FUND_STD_ADD',
            bizType: 'FUND',
            toBizType: null,
            timestamp: 1791247924000,
            bizScene: 'XCARD.CARD_WITHDRAW',
            remark: '3344',
            state: 'SUCCESS',
          ),
          MSXNewFundingRecord(
            id: 'xc-remit',
            currency: 'USDT',
            amount: '40.00000000',
            side: 'SUB',
            type: 'FUND_STD_SUB',
            bizType: 'FUND',
            toBizType: null,
            timestamp: 1791247923000,
            bizScene: 'XCARD.GLOBAL_REMITTANCE',
            remark: 'Ryan',
            state: 'SUCCESS',
          ),
          MSXNewFundingRecord(
            id: 'xc-cashback',
            currency: 'USDT',
            amount: '1.50000000',
            side: 'ADD',
            type: 'FUND_STD_ADD',
            bizType: 'FUND',
            toBizType: null,
            timestamp: 1791247922000,
            bizScene: 'XCARD.CASHBACK',
            remark: '5566',
            state: 'SUCCESS',
          ),
        ],
      );
    }
    return const MSXNewFundingRecordPage(
      hasNext: false,
      items: [
        MSXNewFundingRecord(
          id: 'fund-1',
          currency: 'USDT',
          amount: '100.00000000',
          side: 'SUB',
          type: 'FUND_STD_SUB',
          bizType: 'FUND',
          toBizType: null,
          timestamp: 1791247923000,
          bizScene: 'XCARD.GLOBAL_REMITTANCE',
          remark: 'Ryan',
          state: 'SUCCESS',
        ),
        MSXNewFundingRecord(
          id: 'fund-2',
          currency: 'USDT',
          amount: '12.50000000',
          side: null,
          type: null,
          bizType: 'FUND',
          toBizType: null,
          timestamp: 1791247922000,
          bizScene: 'REBATE',
          remark: '20261005',
          state: 'SUCCESS',
        ),
        MSXNewFundingRecord(
          id: 'fund-3',
          currency: 'USDT',
          amount: '0.00000000',
          side: 'SUB',
          type: 'FUND_STD_SUB',
          bizType: 'FUND',
          toBizType: null,
          timestamp: 1791247921000,
          bizScene: 'IPO.SUBSCRIBE',
          remark: 'SpaceX',
          state: 'SUCCESS',
        ),
        MSXNewFundingRecord(
          id: 'fund-4',
          currency: 'USDT',
          amount: null,
          side: 'SUB',
          type: 'FUND_STD_SUB',
          bizType: 'FUND',
          toBizType: null,
          timestamp: 1791247920000,
          bizScene: 'IPO.SUBSCRIBE',
          remark: 'MissingAmt',
          state: 'SUCCESS',
        ),
      ],
    );
  }

  @override
  Future<MSXFundingDepositPage?> getFundingDepositOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    return const MSXFundingDepositPage(
      hasNext: false,
      items: [
        MSXFundingDepositRecord(
          id: 'dep-9001',
          type: 0,
          currency: 'USDT',
          amount: '199.90000000',
          status: 3,
          createdTimes: 1791247923000,
        ),
      ],
    );
  }

  @override
  Future<MSXFundingWithdrawPage?> getFundingWithdrawOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    return const MSXFundingWithdrawPage(
      hasNext: false,
      items: [
        MSXFundingWithdrawRecord(
          id: 'wd-9002',
          type: 1,
          currency: 'USDT',
          amount: '50.00000000',
          status: 3,
          createdTimes: 1791247923000,
          address: '30293920101',
        ),
      ],
    );
  }

  @override
  Future<MSXFundingTransferPage?> getFundingTransferRecords(
    MSXFundingTransferQuery query,
  ) async {
    return const MSXFundingTransferPage(
      hasNext: false,
      items: [
        MSXFundingTransferRecord(
          id: 'tr-9003',
          currency: 'USDT',
          amount: '25.00000000',
          bizType: 'FUND',
          toBizType: 'FUTURES_RWA_U',
          state: 1,
          createdTime: 1791247923000,
        ),
        MSXFundingTransferRecord(
          id: 'tr-9004',
          currency: 'USDT',
          amount: '30.00000000',
          bizType: 'SPOT',
          toBizType: 'FUND',
          state: 1,
          createdTime: 1791247924000,
        ),
      ],
    );
  }
}

/// 可控延迟仓储：挂起首屏列表请求，便于断言加载态 UI。
class _DelayedFundRecordsRepository extends MSXWalletRepository {
  final Completer<MSXNewFundingRecordPage?> completer =
      Completer<MSXNewFundingRecordPage?>();

  @override
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) {
    return completer.future;
  }
}

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() async {
    await Lokalise.initMock();
    // 默认置为未登录，验证空态时不触发真实请求。
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = null;
  });

  tearDown(() {
    if (Get.isRegistered<MSXWalletNewFundingHistoryController>()) {
      Get.delete<MSXWalletNewFundingHistoryController>();
    }
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  Future<void> mountEntry(WidgetTester tester) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => pushNewFundingHistory(context),
              child: const Text('entry'),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('充值、提现等入口打开资金记录页，移除全部下拉与导出按钮', (tester) async {
    await mountEntry(tester);

    await tester.tap(find.text('entry'));
    await tester.pumpAndSettle();

    expect(find.byType(MSXWalletNewFundingHistoryPage), findsOneWidget);
    expect(find.byType(MSXSpotFundsHistoryMainPage), findsNothing);
    final strings =
        Lt.of(tester.element(find.byType(MSXWalletNewFundingHistoryPage)));
    expect(find.text(strings.wallet_new_funding_history_title), findsOneWidget);
    expect(find.text(strings.wallet_new_funding_any_time), findsOneWidget);
    expect(find.text(strings.all), findsNothing);
    expect(find.text('导出'), findsNothing);
    expect(find.text(strings.wallet_new_funding_no_record), findsWidgets);
  });

  testWidgets('从资金记录页返回后释放页面 Controller', (tester) async {
    await mountEntry(tester);

    await tester.tap(find.text('entry'));
    await tester.pumpAndSettle();
    expect(Get.isRegistered<MSXWalletNewFundingHistoryController>(), isTrue);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();

    expect(find.byType(MSXWalletNewFundingHistoryPage), findsNothing);
    expect(Get.isRegistered<MSXWalletNewFundingHistoryController>(), isFalse);
  });

  testWidgets('GoRouter 路由表按入口来源定位总览、充值、提现 Tab 并校验非法参数回退',
      (tester) async {
    expect(
      MSXWalletMainRouters.walletNewFundingHistoryRoute(),
      '/wallet/new-funding/history',
    );
    expect(
      MSXWalletMainRouters.walletNewFundingHistoryRoute(
        initialTab: MSXFundingHistoryTab.deposit,
      ),
      '/wallet/new-funding/history?tab=deposit',
    );
    expect(
      MSXWalletMainRouters.walletNewFundingHistoryRoute(
        initialTab: MSXFundingHistoryTab.withdraw,
      ),
      '/wallet/new-funding/history?tab=withdraw',
    );

    final router = GoRouter(
      initialLocation: '/root',
      routes: [
        GoRoute(
          path: '/root',
          builder: (context, state) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => pushNewFundingHistory(context),
                  child: const Text('go-funding-tab'),
                ),
                TextButton(
                  onPressed: () => pushNewFundingHistory(
                    context,
                    initialTab: MSXFundingHistoryTab.deposit,
                  ),
                  child: const Text('go-deposit-page'),
                ),
                TextButton(
                  onPressed: () => pushNewFundingHistory(
                    context,
                    initialTab: MSXFundingHistoryTab.withdraw,
                  ),
                  child: const Text('go-withdraw-page'),
                ),
                TextButton(
                  onPressed: () =>
                      context.push('/wallet/new-funding/history?tab=unknown'),
                  child: const Text('go-invalid-query'),
                ),
              ],
            ),
          ),
        ),
        ...MSXWalletMainRouters.mainRouters,
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();

    Future<void> verifyEntryTap(
      String triggerText,
      MSXFundingHistoryTab expectedTab,
    ) async {
      await tester.tap(find.text(triggerText));
      await tester.pumpAndSettle();

      expect(find.byType(MSXWalletNewFundingHistoryPage), findsOneWidget);
      final controller = Get.find<MSXWalletNewFundingHistoryController>();
      expect(controller.activeTab.value, expectedTab);
      final tabBar = tester.widget<TabBar>(find.byType(TabBar));
      expect(tabBar.controller?.index, expectedTab.index);

      router.pop();
      await tester.pumpAndSettle();
    }

    // 资金账户 Tab 入口默认落到「总览」，充值页落到「充值」，提现页落到「提现」，非法参数回退「总览」。
    await verifyEntryTap('go-funding-tab', MSXFundingHistoryTab.overview);
    await verifyEntryTap('go-deposit-page', MSXFundingHistoryTab.deposit);
    await verifyEntryTap('go-withdraw-page', MSXFundingHistoryTab.withdraw);
    await verifyEntryTap('go-invalid-query', MSXFundingHistoryTab.overview);
  });

  testWidgets('展示 9 个业务 Tab、正负金额配色与零值无符号、横滑切换、充提跳转详情与空投空状态',
      (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    final repository = _MockHistoryPageRepository();
    final openedDetails = <String>[];

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletNewFundingHistoryPage(
          repository: repository,
          onOpenBillDetail: (
            context, {
            required type,
            required bizId,
            required fromHistory,
          }) {
            openedDetails.add('$type:$bizId:$fromHistory');
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final pageContext =
        tester.element(find.byType(MSXWalletNewFundingHistoryPage));
    final colors = MSXAppTheme.of(pageContext).colors;

    // 1. 总览双行四象限渲染：+ 金额 #22C55E，- 金额 #EF4444，无符号 0 为 textFirst，点击总览项不跳转。
    expect(find.text('Xcard-全球速汇'), findsOneWidget);
    expect(find.text('转账给Ryan'), findsOneWidget);
    final overviewMinusFinder = find.text('-100.00000000 USDT');
    expect(overviewMinusFinder, findsOneWidget);
    final minusWidget = tester.widget<Text>(overviewMinusFinder);
    expect(minusWidget.style?.fontSize, 14);
    expect(minusWidget.style?.color, const Color(0xFFEF4444));

    final overviewPlusFinder = find.text('+12.50000000 USDT');
    expect(overviewPlusFinder, findsOneWidget);
    expect(
      tester.widget<Text>(overviewPlusFinder).style?.color,
      const Color(0xFF22C55E),
    );

    final overviewZeroFinder = find.text('0.00000000 USDT');
    expect(overviewZeroFinder, findsOneWidget);
    expect(
      tester.widget<Text>(overviewZeroFinder).style?.color,
      colors.textFirst,
    );

    final missingRow = find.ancestor(
      of: find.text('MissingAmt'),
      matching: find.byType(Column),
    );
    final missingAmountFinder = find.descendant(
      of: missingRow.first,
      matching: find.text('--'),
    );
    expect(
      tester.widget<Text>(missingAmountFinder).style?.color,
      colors.textFirst,
    );

    await tester.tap(find.text('Xcard-全球速汇'));
    await tester.pumpAndSettle();
    expect(openedDetails, isEmpty);

    // 2. 向左横滑 TabBarView 切换到「充币」Tab，+ 金额 #22C55E，点击列表项跳转充值详情（type=1, fromHistory=false）。
    await tester.drag(find.byType(TabBarView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    final depositAmountFinder = find.text('+199.90000000 USDT');
    expect(depositAmountFinder, findsOneWidget);
    expect(
      tester.widget<Text>(depositAmountFinder).style?.color,
      const Color(0xFF22C55E),
    );

    await tester.tap(depositAmountFinder);
    await tester.pumpAndSettle();
    expect(openedDetails, ['1:dep-9001:false']);

    // 3. 点击提币 Tab，内部转账转出展示「转账给 ...」，- 金额 #EF4444，点击列表项跳转提现详情（type=2, fromHistory=true）。
    await tester.tap(find.byType(Tab).at(2));
    await tester.pumpAndSettle();
    expect(find.text('内部转账-转出'), findsOneWidget);
    expect(find.text('转账给 30293920101'), findsOneWidget);
    final withdrawAmountFinder = find.text('-50.00000000 USDT');
    expect(
      tester.widget<Text>(withdrawAmountFinder).style?.color,
      const Color(0xFFEF4444),
    );

    await tester.tap(withdrawAmountFinder);
    await tester.pumpAndSettle();
    expect(openedDetails, ['1:dep-9001:false', '2:wd-9002:true']);

    // 4. 点击「划转」Tab，展示资金账户转出（-，#EF4444）与转入（+，#22C55E），点击不跳转。
    await tester.tap(find.widgetWithText(Tab, '划转'));
    await tester.pumpAndSettle();
    final transferOutFinder = find.text('-25.00000000 USDT');
    final transferInFinder = find.text('+30.00000000 USDT');
    expect(transferOutFinder, findsOneWidget);
    expect(transferInFinder, findsOneWidget);
    expect(find.text('资金账户 > 合约账户'), findsOneWidget);
    expect(find.text('现货账户 > 资金账户'), findsOneWidget);
    expect(find.textContaining('RWA合约'), findsNothing);
    expect(
      tester.widget<Text>(transferOutFinder).style?.color,
      const Color(0xFFEF4444),
    );
    expect(
      tester.widget<Text>(transferInFinder).style?.color,
      const Color(0xFF22C55E),
    );
    await tester.tap(transferOutFinder);
    await tester.pumpAndSettle();
    expect(openedDetails, hasLength(2));

    // 5. 横滑顶部 TabBar 至末尾：展示「活动奖励」「返佣」，隐藏末尾「空投」Tab；
    // 活动奖励右下角固定展示「盲盒」（忽略接口 remark）。
    await tester.drag(find.byType(TabBar), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, '活动奖励'));
    await tester.pumpAndSettle();
    expect(find.text('活动奖励-福利中心'), findsOneWidget);
    expect(find.text('盲盒'), findsOneWidget);
    expect(find.text('盲盒-刷卡任务'), findsNothing);
    expect(find.widgetWithText(Tab, '返佣'), findsOneWidget);
    expect(find.widgetWithText(Tab, '空投'), findsNothing);
    expect(
      tester.widget<TabBar>(find.byType(TabBar)).tabs,
      hasLength(MSXFundingHistoryTab.visibleTabs.length),
    );
  });

  testWidgets('传入已隐藏的空投 Tab 时回退总览，且顶部有公司行动', (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    final repository = _MockHistoryPageRepository();

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletNewFundingHistoryPage(
          repository: repository,
          initialTab: MSXFundingHistoryTab.airdrop,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // 顶部 Tab 回退到总览；控制器当前 Tab 不能停留在已隐藏的空投上，
    // 否则顶部显示总览、加载的却是空投数据
    final controller = Get.find<MSXWalletNewFundingHistoryController>();
    expect(controller.activeTab.value, MSXFundingHistoryTab.overview);
    expect(repository.airdropCalls, 0);
    // 公司行动在可见 Tab 里，顶部能看到它
    expect(find.widgetWithText(Tab, '公司行动'), findsOneWidget);
    expect(find.widgetWithText(Tab, '空投'), findsNothing);
  });

  testWidgets('活动奖励右下角固定展示盲盒并覆盖 11 语种本地化文案', (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    final repository = _MockHistoryPageRepository();

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletNewFundingHistoryPage(
          repository: repository,
          initialTab: MSXFundingHistoryTab.activityReward,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Blind Box'), findsOneWidget);

    const expectedBlindBoxByLocale = <String, String>{
      'en': 'Blind Box',
      'es': 'Caja ciega',
      'id': 'Kotak Buta',
      'ja': 'ブラインドボックス',
      'ko': '블라인드 박스',
      'ms': 'Kotak Buta',
      'th': 'กล่องตาบอด',
      'tr': 'Kör Kutu',
      'vi': 'Hộp mù',
      'zh_CN': '盲盒',
      'zh_TW': '盲盒',
    };
    for (final entry in expectedBlindBoxByLocale.entries) {
      final parts = entry.key.split('_');
      final locale =
          parts.length == 2 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
      final localized = await Lt.delegate.load(locale);
      expect(localized.wallet_new_funding_remark_sub_biz_blind_box, entry.value);
    }
  });

  testWidgets('Xcard Tab 标题与右下角备注拼接规则及 11 语种本地化校验', (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    final repository = _MockHistoryPageRepository();

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletNewFundingHistoryPage(
          repository: repository,
          initialTab: MSXFundingHistoryTab.xcard,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Xcard-后台充值'), findsOneWidget);
    expect(find.text('系统调账'), findsOneWidget);
    expect(find.text('ignored-backend-remark'), findsNothing);
    expect(find.text('Xcard-充卡'), findsOneWidget);
    expect(find.text('尾号0098'), findsOneWidget);
    expect(find.text('Xcard-卡提现'), findsOneWidget);
    expect(find.text('尾号3344'), findsOneWidget);
    expect(find.text('Xcard-全球速汇'), findsOneWidget);
    expect(find.text('转账给Ryan'), findsOneWidget);
    expect(find.text('Xcard-刷卡返现'), findsOneWidget);
    expect(find.text('尾号5566-消费返现'), findsOneWidget);

    const expectedSystemAdjustmentByLocale = <String, String>{
      'en': 'System Adjustment',
      'es': 'Ajuste del sistema',
      'id': 'Penyesuaian Sistem',
      'ja': 'システム調整',
      'ko': '시스템 조정',
      'ms': 'Pelarasan Sistem',
      'th': 'ปรับปรุงยอดโดยระบบ',
      'tr': 'Sistem Düzeltmesi',
      'vi': 'Điều chỉnh hệ thống',
      'zh_CN': '系统调账',
      'zh_TW': '系統調帳',
    };
    for (final entry in expectedSystemAdjustmentByLocale.entries) {
      final parts = entry.key.split('_');
      final locale =
          parts.length == 2 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
      final localized = await Lt.delegate.load(locale);
      expect(localized.wallet_new_funding_xcard_system_adjustment, entry.value);
      expect(
        localized.wallet_new_funding_xcard_first_recharge_title,
        localized.wallet_new_funding_xcard_recharge_card_title,
      );
      expect(localized.wallet_new_funding_xcard_tail_prefix, isNotEmpty);
      expect(localized.wallet_new_funding_xcard_transfer_to_prefix, isNotEmpty);
      expect(localized.wallet_new_funding_xcard_cashback_suffix, isNotEmpty);
    }
  });

  testWidgets('首屏加载展示 Logo 描边 loading，不展示 Material 转圈', (tester) async {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    final repository = _DelayedFundRecordsRepository();

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletNewFundingHistoryPage(repository: repository),
      ),
    ));
    // 首帧后仍挂起请求，应看到品牌 Logo loading，而非原生小菊花。
    await tester.pump();
    await tester.pump();

    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    repository.completer.complete(
      const MSXNewFundingRecordPage(hasNext: false, items: []),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
  });
}
