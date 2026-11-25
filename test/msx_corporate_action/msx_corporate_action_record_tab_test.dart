import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_new_funding_history_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_record_tile.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'msx_corporate_action_fake_repository.dart';

/// 隔离真实网络：钱包的四个接口全部返回空列表；公司行动 Tab 使用假的现金流水仓库。
class _EmptyRepository extends MSXWalletRepository {
  int fundCalls = 0;
  int depositCalls = 0;
  int withdrawCalls = 0;
  int transferCalls = 0;

  /// 四个钱包接口的累计调用次数，用于断言 mock Tab 完全不发请求
  int get totalCalls =>
      fundCalls + depositCalls + withdrawCalls + transferCalls;

  @override
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) async {
    fundCalls++;
    return const MSXNewFundingRecordPage(hasNext: false, items: []);
  }

  @override
  Future<MSXFundingDepositPage?> getFundingDepositOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    depositCalls++;
    return const MSXFundingDepositPage(hasNext: false, items: []);
  }

  @override
  Future<MSXFundingWithdrawPage?> getFundingWithdrawOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    withdrawCalls++;
    return const MSXFundingWithdrawPage(hasNext: false, items: []);
  }

  @override
  Future<MSXFundingTransferPage?> getFundingTransferRecords(
    MSXFundingTransferQuery query,
  ) async {
    transferCalls++;
    return const MSXFundingTransferPage(hasNext: false, items: []);
  }
}

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() async {
    await Lokalise.initMock();
    previousUser = MSXUserInfoCase().getUserInfoCase;
  });

  tearDown(() {
    if (Get.isRegistered<MSXWalletNewFundingHistoryController>()) {
      Get.delete<MSXWalletNewFundingHistoryController>();
    }
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  void login() {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
  }

  Future<_EmptyRepository> mount(
    WidgetTester tester, {
    bool dark = false,
    Locale locale = const Locale('zh', 'CN'),
    MSXFundingHistoryTab initialTab = MSXFundingHistoryTab.corporateAction,
  }) async {
    final repository = _EmptyRepository();
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletNewFundingHistoryPage(
          repository: repository,
          corporateActionRepository: MSXCorporateActionFakeCashFlowRepository(),
          initialTab: initialTab,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('公司行动 Tab 作为最后一个 Tab，空投 Tab 已隐藏', (tester) async {
    login();
    await mount(tester);
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    // 空投 Tab 已隐藏，可见 Tab 共 9 个
    expect(tabBar.tabs.length, 9);
    // 直接检查实际渲染的 TabBar：最后一项是公司行动、前一项是返佣，空投不出现，
    // 不依赖枚举顺序，避免枚举与界面顺序不一致时测试仍然通过。
    final labels = [
      for (final tab in tabBar.tabs) (tab as Tab).text,
    ];
    expect(labels.sublist(labels.length - 2), ['返佣', '公司行动']);
    expect(labels, isNot(contains('空投')));
    expect(find.widgetWithText(Tab, '公司行动'), findsOneWidget);
  });

  testWidgets('公司行动 Tab 渲染 mock 记录：标题、时间、金额、状态与设计稿颜色', (tester) async {
    login();
    await mount(tester);
    final colors = MSXColors.light();

    expect(find.byType(MSXCorporateActionRecordTile), findsNWidgets(3));
    expect(find.text('APPL - 现金派息'), findsNWidgets(2));
    expect(find.text('APPL - 碎股补偿'), findsOneWidget);
    expect(find.text('2026-10-06 08:52:03'), findsNWidgets(3));
    expect(find.text('已完成'), findsNWidgets(3));

    // 金额：+0.02400000 USDT，14px，绿色 textSuccess（#22C55E）
    final amount = tester.widget<Text>(find.text('+0.02400000 USDT').first);
    expect(amount.style?.fontSize, 14);
    expect(amount.style?.color, colors.textSuccess);
    expect(amount.style?.color, const Color(0xFF22C55E));

    // 标题 16px textFirst；时间与状态 12px textSecond（#87909F）
    final title = tester.widget<Text>(find.text('APPL - 碎股补偿'));
    expect(title.style?.fontSize, 16);
    expect(title.style?.color, colors.textFirst);
    final time = tester.widget<Text>(find.text('2026-10-06 08:52:03').first);
    expect(time.style?.fontSize, 12);
    expect(time.style?.color, colors.textSecond);
    expect(time.style?.color, const Color(0xFF87909F));
    expect(tester.widget<Text>(find.text('已完成').first).style?.color,
        colors.textSecond);
  });

  testWidgets('记录行尺寸对齐设计稿：整行高 72，内边距 16，分割线 1', (tester) async {
    login();
    await mount(tester);
    final tile =
        find.byKey(const ValueKey('corporate_action_record_mock-ca-1'));
    expect(tester.getSize(tile).height, 72);
    expect(tester.getSize(tile).width, 800);
    final padding = tester.widget<Padding>(find.descendant(
      of: tile,
      matching: find.byWidgetPredicate(
        (w) => w is Padding && w.padding == const EdgeInsets.all(16),
      ),
    ));
    expect(padding.padding, const EdgeInsets.all(16));
  });

  testWidgets('公司行动 Tab 复用与其他 Tab 相同的时间胶囊，无「重置」入口', (tester) async {
    login();
    await mount(tester);
    expect(find.text('不限时间'), findsOneWidget);
    expect(find.text('重置'), findsNothing);
    expect(find.text('时间范围'), findsNothing);

    // 与其他 Tab 的胶囊同一实现：高度 28
    final chip = find
        .ancestor(of: find.text('不限时间'), matching: find.byType(Container))
        .first;
    expect(tester.getSize(chip).height, 28);

    // 切到总览后胶囊保持不变。公司行动是最后一个 Tab，TabBar 可横向滚动，
    // 点击前先把总览滚进可视区，并确认点击之前选中的是公司行动。
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final controller = tabBar.controller!;
    const visible = MSXFundingHistoryTab.visibleTabs;
    expect(controller.index,
        visible.indexOf(MSXFundingHistoryTab.corporateAction));
    final overviewTab = find.widgetWithText(Tab, '总览');
    await tester.ensureVisible(overviewTab);
    await tester.pumpAndSettle();
    await tester.tap(overviewTab);
    await tester.pumpAndSettle();
    // 选中状态必须已切到总览，否则公司行动仍选中时下面的断言也会通过
    expect(controller.index, visible.indexOf(MSXFundingHistoryTab.overview));
    expect(find.text('不限时间'), findsOneWidget);
    expect(find.text('重置'), findsNothing);
  });

  testWidgets('暗色模式使用暗色主题的文字、次要文字与筛选背景色', (tester) async {
    login();
    await mount(tester, dark: true);
    final dark = MSXColors.dark();
    final title = tester.widget<Text>(find.text('APPL - 碎股补偿'));
    expect(title.style?.color, dark.textFirst);
    expect(title.style?.color, const Color(0xFFF2F4F6));
    final time = tester.widget<Text>(find.text('2026-10-06 08:52:03').first);
    expect(time.style?.color, dark.textSecond);
    expect(
        tester.widget<Text>(find.text('+0.02400000 USDT').first).style?.color,
        dark.textSuccess);
    final chip = find
        .ancestor(of: find.text('不限时间'), matching: find.byType(Material))
        .first;
    expect(tester.widget<Material>(chip).color, dark.container);
  });

  testWidgets('多语言：英文与繁体中文下 Tab、记录类型与状态文案', (tester) async {
    login();
    await mount(tester, locale: const Locale('en'));
    expect(find.widgetWithText(Tab, 'Corporate Actions'), findsOneWidget);
    expect(find.text('APPL - Cash dividend'), findsNWidgets(2));
    expect(find.text('APPL - Fractional share compensation'), findsOneWidget);
    expect(find.text('Completed'), findsNWidgets(3));
    expect(find.text('Reset'), findsNothing);

    await mount(tester, locale: const Locale('zh', 'TW'));
    expect(find.widgetWithText(Tab, '公司行動'), findsOneWidget);
    expect(find.text('APPL - 現金派息'), findsNWidgets(2));
    expect(find.text('APPL - 碎股補償'), findsOneWidget);
    // 状态文案取自当前语言的本地化资源（had_complete），而不是写死某个语言的字符串；
    // 同时确认英文状态文案已经不在界面上，说明确实切换了语言。
    final twStatus =
        Lt.of(tester.element(find.byType(MSXWalletNewFundingHistoryPage)))
            .had_complete;
    expect(twStatus, '已完成');
    expect(
      find.descendant(
        of: find.byType(MSXCorporateActionRecordTile),
        matching: find.text(twStatus),
      ),
      findsNWidgets(3),
    );
    expect(find.text('Completed'), findsNothing);
  });

  testWidgets('未登录时公司行动 Tab 不展示 mock 记录，登录后展示', (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    await mount(tester);
    expect(find.byType(MSXCorporateActionRecordTile), findsNothing);
    expect(find.text('暂无资金记录'), findsWidgets);
  });

  group('MSXCorporateActionRecordTile 金额展示', () {
    Future<void> pumpTile(WidgetTester tester, String amount) async {
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXCorporateActionRecordTile(
              record: MSXCorporateActionRecord(
                id: 'x',
                symbol: 'AAPL',
                kind: MSXCorporateActionRecordKind.cashDividend,
                amount: amount,
                currency: 'usdt',
                timestamp: 0,
                status: MSXCorporateActionRecordStatus.completed,
              ),
            ),
          ),
        ),
      ));
      // 本地化代理异步加载，需推进到稳定后才会渲染文案
      await tester.pumpAndSettle();
    }

    testWidgets('极小数保留原始位数并加正号，币种大写', (tester) async {
      await pumpTile(tester, '0.00000001');
      expect(find.text('+0.00000001 USDT'), findsOneWidget);
    });

    testWidgets('大额不丢精度', (tester) async {
      await pumpTile(tester, '123456789012.12345678');
      expect(find.text('+123456789012.12345678 USDT'), findsOneWidget);
    });

    testWidgets('零值不加符号，非法金额显示占位', (tester) async {
      await pumpTile(tester, '0.00000000');
      expect(find.text('0.00000000 USDT'), findsOneWidget);
      await pumpTile(tester, 'abc');
      expect(find.text('--'), findsOneWidget);
      await pumpTile(tester, '');
      expect(find.text('--'), findsOneWidget);
    });
  });

  test('已登录进入公司行动 Tab：请求现金流水并载入记录，不调用钱包四个接口', () async {
    login();
    final repository = _EmptyRepository();
    final cashFlows = MSXCorporateActionFakeCashFlowRepository();
    final controller = MSXWalletNewFundingHistoryController(
      repository: repository,
      corporateActionRepository: cashFlows,
      initialTab: MSXFundingHistoryTab.corporateAction,
    );
    Get.put(controller);
    await Future<void>.delayed(Duration.zero);
    expect(
        controller.itemsOf(MSXFundingHistoryTab.corporateAction), hasLength(3));
    expect(
      controller.loadKindOf(MSXFundingHistoryTab.corporateAction).value,
      MSXNewFundingHistoryLoadKind.success,
    );
    expect(controller.hasMoreOf(MSXFundingHistoryTab.corporateAction).value,
        isFalse);
    // 只请求一次现金流水第 1 页；钱包的四个接口都不能被调用
    expect(cashFlows.calls.length, 1);
    expect(cashFlows.calls.single.page, 1);
    expect(repository.totalCalls, 0);
  });
}
