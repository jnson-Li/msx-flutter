import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_trade_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_main_trade_page.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('Duo 左右横屏和外屏现货 Tab 左对齐且两侧都可点击', (tester) async {
    final previousConfig = Global.channelConfigModel;
    addTearDown(() => Global.channelConfigModel = previousConfig);
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(
        hideFutures: false,
        hideStock: true,
        hideOnChain: true,
      ),
    );
    final symbolController = MSXSymbolChangeController();
    addTearDown(symbolController.dispose);
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    const spotPage = ValueKey('duo-spot-page');

    // 保留交易页、安全区和可点击的市场 Tab，仅替换需要请求的市场子页。
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [defaultLifecycleObserver],
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXMainTradeLayout(
          child: MSXMainSpotTradePage(
            openSpotDrawer: (_) {},
            symbolChangeController: symbolController,
            stockNoticeRepository:
                MSXKlineStockNoticeRepository(fetcher: () async => []),
            tabPagesOverride: (_) => const [
              ColoredBox(key: spotPage, color: Colors.white),
              SizedBox(),
              SizedBox(),
              SizedBox(),
            ],
          ),
        ),
      ),
    ));

    final tabs = find.byType(TabBar);
    final spotTab = find.ancestor(
      of: find.descendant(of: tabs, matching: find.text('现货')),
      matching: find.byType(InkWell),
    ).first;
    for (final window in const [
      MapEntry(Size(951, 669), FakeViewPadding(top: 24, left: 64, right: 20)),
      MapEntry(Size(951, 669), FakeViewPadding(top: 24, left: 20, right: 64)),
      MapEntry(Size(466, 678), FakeViewPadding(top: 24, right: 84, bottom: 34)),
    ]) {
      final size = window.key;
      final insets = window.value;
      tester.view.physicalSize = size;
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      await tester.pumpAndSettle();
      final rect = tester.getRect(spotTab);
      expect(rect.left, insets.left + 16);
      expect(rect.top, greaterThanOrEqualTo(insets.top));
      expect(rect.right, lessThanOrEqualTo(size.width - insets.right));
      for (final x in [rect.left + 2, rect.right - 2]) {
        await tester.tap(find.text('RWA合约'));
        await tester.pumpAndSettle();
        expect(tester.widget<TabBar>(tabs).controller!.index, 3);
        await tester.tapAt(Offset(x, rect.center.dy));
        await tester.pumpAndSettle();
        expect(tester.widget<TabBar>(tabs).controller!.index, 0);
        expect(find.byKey(spotPage).hitTestable(), findsOneWidget);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('旧配置开启法币时仍可切到最后一个 RWA 合约 Tab', (tester) async {
    final previousConfig = Global.channelConfigModel;
    addTearDown(() => Global.channelConfigModel = previousConfig);
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: true, hindLegalTender: false),
    );
    final symbolController = MSXSymbolChangeController();
    addTearDown(symbolController.dispose);
    const rwaFuturesPage = ValueKey('retired_fiat_rwa_futures_page');
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [defaultLifecycleObserver],
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: const [
        Lt.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXMainSpotTradePage(
          openSpotDrawer: (_) {},
          symbolChangeController: symbolController,
          stockNoticeRepository:
              MSXKlineStockNoticeRepository(fetcher: () async => []),
          tabPagesOverride: (_) => const [
            SizedBox(),
            SizedBox(),
            ColoredBox(key: rwaFuturesPage, color: Colors.white),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final labels = Lt.of(tester.element(find.byType(MSXMainSpotTradePage)));
    expect(find.text(labels.legal_tender), findsNothing);
    await tester.tap(find.text(labels.home_rwa_futures));
    await tester.pumpAndSettle();
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 2);
    expect(find.byKey(rwaFuturesPage).hitTestable(), findsOneWidget);
  });

  group('MSXMainSpotTradePage 底部交易 Tab 休市提醒同步展示与交互测试', () {
    testWidgets('底部交易 Tab 顶部同步展示休市提醒单行标题，点击弹出底部弹框，点击关闭隐藏横幅并在新公告上架时恢复展示',
        (tester) async {
      final persistedStore = <String, List<String>>{};
      MSXKlineStockNoticeRepository.configureDismissStorageForTest(
        reader: (key) => persistedStore[key],
        writer: (key, value) => persistedStore[key] = List<String>.from(value),
        clearMemory: true,
      );
      addTearDown(MSXKlineStockNoticeRepository.configureDismissStorageForTest);

      const noticeTitle = 'MSX 关于 2026 年冬令时美股代币及合约交易时间调整的通知';
      const noticeContent =
          '美国将于 2026 年 11 月 1 日（周日）结束夏令时。\n•常规交易（美股代币现货及合约）：22:30 - 次日 05:00';
      int currentId = 3;
      String currentTitle = noticeTitle;

      final fakeRepo = MSXKlineStockNoticeRepository(
        fetcher: () async => <Map<String, dynamic>>[
          <String, dynamic>{
            'id': currentId,
            'status': 1,
            'title': currentTitle,
            'content': noticeContent,
          },
        ],
      );
      final symbolController = MSXSymbolChangeController();
      addTearDown(symbolController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: <NavigatorObserver>[defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            Lt.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXMainSpotTradePage(
              openSpotDrawer: (Pair<MSXBizType, int> _) {},
              symbolChangeController: symbolController,
              stockNoticeRepository: fakeRepo,
              tabPagesOverride: (context) => const <Widget>[
                SizedBox(key: ValueKey('fake_spot_tab')),
                SizedBox(key: ValueKey('fake_rwa_spot_tab')),
                SizedBox(key: ValueKey('fake_rwa_futures_tab')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证底部交易 Tab 顶部渲染了休市提醒横幅且完整展示标题（不使用 ellipsis 省略）
      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsOneWidget,
      );
      final bannerText = tester.widget<Text>(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      expect(bannerText.data, noticeTitle);
      expect(bannerText.maxLines, isNull);
      expect(bannerText.overflow, isNot(TextOverflow.ellipsis));
      expect(bannerText.softWrap, isTrue);

      // 2. 点击横幅弹出底部弹框并展示完整休市提醒内容
      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsOneWidget,
      );
      final modalText = tester.widget<Text>(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
      );
      expect(modalText.data, noticeContent);

      // 3. 点击底部弹框「确定」按钮关闭弹框
      await tester.tap(find.byKey(MSXModal.confirmButtonKey));
      await tester.pumpAndSettle();
      expect(
        find.byKey(MSXKlineStockNoticeModalBody.contentKey),
        findsNothing,
      );

      // 4. 点击横幅右侧关闭按钮隐藏横幅
      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_close_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsNothing,
      );

      // 5. 切回交易 Tab 或模拟重启 App 后，若仍是同一条休市提醒（id=3），均保持隐藏；当后台切换为新休市提醒（id=4）时恢复展示
      MSXKlineStockNoticeRepository.configureDismissStorageForTest(
        reader: (key) => persistedStore[key],
        writer: (key, value) => persistedStore[key] = List<String>.from(value),
        clearMemory: true,
      );
      eventBus.fire(MSXAppTabSelectEvent(type: 'trade', index: 2));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsNothing,
      );

      currentId = 4;
      currentTitle = 'MSX 关于 2026 年圣诞节休市安排的最新通知';
      eventBus.fire(MSXAppTabSelectEvent(type: 'trade', index: 2));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsOneWidget,
      );
      expect(find.text(currentTitle), findsOneWidget);
    });
  });
}
