import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_list.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

// 保留真实列表与刷新控件，仅隔离初始化网络、缓存和全局订阅。
class _ListController extends MSXRwaFuturesQuotaListController {
  _ListController(MSXQuotaItemModel tab) : super(tabBean: tab, index: 0);

  @override
  // 测试替身刻意隔离基类 onInit 的网络、MMKV 和全局订阅，销毁仍执行基类释放。
  // ignore: must_call_super
  void onInit() {
    isLoading = false;
  }
}

void main() {
  setUp(() async {
    Get.testMode = true;
    await Lokalise.initMock();
  });
  tearDown(() => Get.reset());

  Future<void> mount(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1000, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: child),
      ),
    ));
    await tester.pumpAndSettle();
  }

  // 使用相同业务标签模拟弹窗重入或 Tab 过渡的并存列表，必须拥有独立刷新状态。
  // 删除其中一个列表后，另一列表不能被 Get.delete 一并关闭；重新打开须创建新实例。
  testWidgets('overlapping identical lists own separate refresh controllers',
      (tester) async {
    final controllers = <_ListController>[];
    Widget list(String key) => MSXRwaFuturesQuotaList(
          key: ValueKey(key),
          index: 1,
          tabBean: MSXQuotaItemModel(name: 'RWA', id: '1'),
          isPopup: true,
          inputKey: 'trade_rwa_drawer',
          controllerFactory: () {
            final controller =
                _ListController(MSXQuotaItemModel(name: 'RWA', id: '1'));
            controllers.add(controller);
            return controller;
          },
        );
    final children = ValueNotifier([list('first'), list('second')]);
    addTearDown(children.dispose);
    await mount(
      tester,
      ValueListenableBuilder<List<Widget>>(
        valueListenable: children,
        builder: (_, items, child) => Row(
          children: [
            for (final item in items) Expanded(key: item.key, child: item)
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    var refreshers =
        tester.widgetList<SmartRefresher>(find.byType(SmartRefresher));
    expect(refreshers, hasLength(2));
    expect(
        refreshers.first.controller, isNot(same(refreshers.last.controller)));
    expect(controllers, hasLength(2));

    final survivingRefreshController = refreshers.last.controller;
    children.value = [children.value.last];
    await tester.pumpAndSettle();
    expect(controllers.first.isClosed, isTrue);
    expect(controllers[1].isClosed, isFalse);
    children.value = [children.value.single, list('reopened')];
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    refreshers = tester.widgetList<SmartRefresher>(find.byType(SmartRefresher));
    expect(refreshers, hasLength(2));
    expect(refreshers.first.controller, same(survivingRefreshController));
    expect(refreshers.last.controller, isNot(same(survivingRefreshController)));
    await tester.pumpWidget(const SizedBox());
    expect(controllers.every((controller) => controller.isClosed), isTrue);
  });

  testWidgets('refresh controller follows the mounted body lifetime',
      (tester) async {
    final tab = MSXQuotaItemModel(name: 'All', id: 'all');
    final controller = _ListController(tab);
    await mount(tester, MSXRwaFuturesQuotaList(
      index: 1, tabBean: tab, isPopup: true,
      inputKey: 'trade_rwa_drawer', controllerFactory: () => controller,
    ));
    final first = tester.widget<SmartRefresher>(find.byType(SmartRefresher)).controller;
    final firstHeader = first.headerMode!;
    // 列表业务状态保留，加载占位与真实刷新列表切换时，刷新资源必须随子树销毁。
    // 新的刷新子树应使用新控制器，不能依赖帧末旧 State 的解绑时机。
    controller.isLoading = true;
    controller.update([MSXRwaFuturesQuotaListController.listUpdate]);
    await tester.pump();
    expect(find.byType(SmartRefresher), findsNothing);
    expect(controller.isClosed, isFalse);
    expect(() => firstHeader.addListener(() {}), throwsFlutterError);
    controller.isLoading = false;
    controller.update([MSXRwaFuturesQuotaListController.listUpdate]);
    await tester.pump();
    final reopened = tester.widget<SmartRefresher>(find.byType(SmartRefresher)).controller;
    expect(reopened, isNot(same(first)));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    expect(controller.isClosed, isTrue);
  });

  testWidgets(
      'switching tabs with identical business tags does not share refresh state',
      (tester) async {
    Widget list() => MSXRwaFuturesQuotaList(
          index: 1,
          tabBean: MSXQuotaItemModel(name: 'RWA', id: '1'),
          isPopup: true,
          inputKey: 'trade_rwa_drawer',
          controllerFactory: () =>
              _ListController(MSXQuotaItemModel(name: 'RWA', id: '1')),
        );
    await mount(
        tester,
        DefaultTabController(
          length: 3,
          initialIndex: 1,
          child: Column(children: [
            const TabBar(
                tabAlignment: TabAlignment.fill,
                tabs: [Tab(text: 'First'), Tab(text: 'Second'), Tab(text: 'Third')]),
            Expanded(child: ExtendedTabBarView(children: [list(), list(), list()])),
          ]),
        ));
    for (final tab in ['Third', 'First', 'Second', 'Third', 'First']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
