import 'package:lifecycle/lifecycle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class _Page extends MSXRwaFuturesQuotaPageController {
  _Page() : super(isPopup: true);

  @override
  Future<void> loadInitialData(
      {required String allTabName, bool force = false}) async {}

  @override
  void stopWsFollow() {}
}

class _List extends MSXRwaFuturesQuotaListController {
  _List(MSXQuotaItemModel tab, int index, String tag)
      : super(tabBean: tab, index: index, pageTag: tag);

  @override
  // 仅隔离网络、平台缓存和行情订阅，保留真实 Widget 及 Controller 释放。
  // ignore: must_call_super
  void onInit() => isLoading = false;
}

void main() {
  setUp(() async {
    Get.testMode = true;
    await Lokalise.initMock();
  });
  tearDown(() => Get.reset());

  Future<void> mount(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(600, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: child),
      ),
    ));
    await tester.pump();
  }

  final all = MSXQuotaItemModel(name: 'All', id: 'all');
  final etf = MSXQuotaItemModel(name: 'ETF', id: 'etf');
  final tech = MSXQuotaItemModel(name: 'Tech', id: 'tech');

  // 保留真实页面、TabController、ExtendedTabBarView、GetBuilder 和 SmartRefresher。
  // 用同帧两次板块通知模拟首开缓存命中后接口补齐；随后跨 Tab 切换、重排并关闭。
  testWidgets('first popup load coalesces tabs and preserves list identity',
      (tester) async {
    final page =
        Get.put<MSXRwaFuturesQuotaPageController>(_Page(), tag: 'popup');
    final lists = <_List>[];
    await mount(
        tester,
        MSXRwaFuturesQuotaPage(
          isPopup: true,
          inputKey: 'popup',
          listControllerFactory: (tab, index, tag) {
            final list = _List(tab, index, tag);
            lists.add(list);
            return list;
          },
        ));
    page.tabs.assignAll([all, etf]);
    page.tabs.assignAll([all, etf, tech]);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final name in ['Tech', 'All', 'ETF', 'Tech']) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    page.tabs.assignAll([tech, all, etf]);
    await tester.pumpAndSettle();
    for (final element in find.byType(MSXRwaFuturesQuotaList).evaluate()) {
      final widget = element.widget as MSXRwaFuturesQuotaList;
      final builder = tester
          .widget<GetBuilder<MSXRwaFuturesQuotaListController>>(find.descendant(
              of: find.byWidget(widget),
              matching:
                  find.byType(GetBuilder<MSXRwaFuturesQuotaListController>)));
      final controller =
          Get.find<MSXRwaFuturesQuotaListController>(tag: builder.tag);
      expect(controller.tabBean.id, widget.tabBean.id);
    }
    final refreshers =
        tester.widgetList<SmartRefresher>(find.byType(SmartRefresher));
    expect(refreshers.map((widget) => widget.controller).toSet().length,
        refreshers.length);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    expect(page.isClosed, isTrue);
    expect(lists.every((list) => list.isClosed), isTrue);
  });

  testWidgets(
      'closing before first tab synchronization leaves no active ticker',
      (tester) async {
    final page =
        Get.put<MSXRwaFuturesQuotaPageController>(_Page(), tag: 'popup');
    await mount(
        tester,
        MSXRwaFuturesQuotaPage(
          isPopup: true,
          inputKey: 'popup',
          listControllerFactory: (tab, index, tag) => _List(tab, index, tag),
        ));
    page.tabs.assignAll([all, etf]);
    page.tabs.assignAll([all, etf, tech]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(page.isClosed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
