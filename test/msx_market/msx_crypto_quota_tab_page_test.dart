import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_repository/msx_spot_plate_repository.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_quota_page.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// 加密货币现货和合约行情页。板块、列表和订阅都换成替身，不访问网络。

class _FutureRepo extends MSXFuturesQuotaRepo {
  int loads = 0;

  @override
  Future<String> obtainConvertCoinUnit() async => 'USD';

  @override
  Future<List<CexFuturesPlate>?> obtainPlateListV2({
    required String typeApi,
  }) async {
    loads++;
    return [
      CexFuturesPlate(
        id: 1,
        parentId: 0,
        level: 1,
        plate: 'U本位',
        plateCode: 'U_BASED',
      ),
    ];
  }
}

class _SpotQuota extends MSXQuotaRepo {
  @override
  Future<String> obtainConvertCoinUnit() async => 'USD';
}

class _SpotPlates extends MSXSpotPlateRepository {
  int loads = 0;

  @override
  Future<List<CexSpotPlate>> getSpotPlateList({
    bool forceRefresh = false,
  }) async {
    loads++;
    return [
      CexSpotPlate(
        id: 2,
        parentId: 0,
        level: 1,
        plate: '主板',
        plateCode: 'MAIN',
      ),
    ];
  }
}

class _Tickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  int starts = 0;
  int stops = 0;

  @override
  void startTickerFollow() => starts++;

  @override
  void stopTickerFollow() => stops++;
}

void main() {
  late MSXEventBus previousBus;
  late _FutureRepo futureRepo;
  late _SpotPlates spotPlates;
  late _Tickers tickers;

  setUpAll(() async => Lokalise.initMock());

  setUp(() {
    Get.testMode = true;
    previousBus = eventBus;
    eventBus = MSXEventBus();
    futureRepo = _FutureRepo();
    spotPlates = _SpotPlates();
    tickers = _Tickers();
    final previous = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() {
      VisibilityDetectorController.instance.updateInterval = previous;
      eventBus = previousBus;
      Get.reset();
    });
  });

  Widget host(Widget child) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        navigatorObservers: [defaultLifecycleObserver],
        home: Scaffold(body: SizedBox(width: 390, height: 700, child: child)),
      ),
    );
  }

  Future<void> mount(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(child));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 350));
  }

  Widget placeholder(MSXQuotaItemModel tab, int index) {
    return SizedBox(key: ValueKey(tab.id), height: 20);
  }

  group('合约行情页', () {
    late MSXFutureQuotaPageController controller;

    Widget page({bool isPopup = false}) {
      return MSXFutureQuotaPage(
        isPopup: isPopup,
        inputKey: 'future-page',
        controllerBuilder: () {
          controller = MSXFutureQuotaPageController(
            isPopup: isPopup,
            apiRepo: futureRepo,
            tickersRepository: tickers,
          );
          return controller;
        },
        tabListBuilder: placeholder,
      );
    }

    testWidgets('板块回来后同步 Tab，点选和外部跳转更新当前板块', (tester) async {
      await mount(tester, page());

      expect(find.text('全部'), findsOneWidget);
      expect(find.text('U本位'), findsOneWidget);
      expect(controller.currentTabIndex.value, 0);
      expect(controller.currentTab.value?.id, MSXQuotaItemIdEnum.all.value);
      expect(tickers.starts, 1);

      await tester.tap(find.text('U本位'));
      await tester.pump();
      expect(controller.currentTab.value?.plateCode, 'U_BASED');

      eventBus.fire(
        MSXMarketTabSelectEvent(
          firstTab: 'futures',
          thirdTab: 'all',
        ),
        sticky: true,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(controller.currentTabIndex.value, 0);
      expect(controller.currentTab.value?.id, MSXQuotaItemIdEnum.all.value);

      await finish(tester);
    });

    testWidgets('弹层默认停在全部，底部切换和被覆盖都不停订阅', (tester) async {
      await mount(tester, page(isPopup: true));

      expect(find.text('自选'), findsOneWidget);
      expect(controller.currentTab.value?.id, MSXQuotaItemIdEnum.all.value);
      expect(tickers.starts, 1);

      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pump();
      final context = tester.element(find.byType(MSXFutureQuotaPage));
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const Text('cover')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tickers.stops, 0);
      expect(controller.isWsSubscribed.value, isTrue);
      await finish(tester);
    });

    testWidgets('行情页离开时停止订阅，语言切换重新加载板块', (tester) async {
      await mount(tester, page());
      expect(futureRepo.loads, 1);
      expect(tickers.starts, 1);

      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pump();
      expect(tickers.stops, 1);
      expect(controller.isWsSubscribed.value, isFalse);

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();
      expect(futureRepo.loads, 2);
      expect(find.text('U本位'), findsOneWidget);

      await finish(tester);
    });
  });

  group('现货行情页', () {
    late MSXSpotQuotaPageController controller;

    Widget page({bool isPopup = false}) {
      return MSXSpotQuotaPage(
        isPopup: isPopup,
        inputKey: 'spot-page',
        controllerBuilder: () {
          controller = MSXSpotQuotaPageController(
            isPopup: isPopup,
            quotaRepository: _SpotQuota(),
            plateRepository: spotPlates,
            tickersRepository: tickers,
          );
          return controller;
        },
        tabListBuilder: placeholder,
      );
    }

    testWidgets('行情页停在第一项', (tester) async {
      await mount(tester, page());
      expect(find.text('全部'), findsOneWidget);
      expect(find.text('主板'), findsOneWidget);
      expect(controller.currentTabIndex.value, 0);
      expect(tickers.starts, 1);
      await finish(tester);
    });

    testWidgets('弹层默认停在全部，粘性跳转回到第一项', (tester) async {
      await mount(tester, page(isPopup: true));
      expect(find.text('自选'), findsOneWidget);
      expect(controller.currentTab.value?.id, MSXQuotaItemIdEnum.all.value);

      eventBus.fire(
        MSXMarketTabSelectEvent(
          firstTab: 'spot',
          secondTab: 'all',
        ),
        sticky: true,
      );
      await tester.pumpAndSettle();
      expect(controller.currentTabIndex.value, 0);
      expect(
          controller.currentTab.value?.id, MSXQuotaItemIdEnum.optional.value);

      await finish(tester);
    });

    testWidgets('弹层忽略底部切换，行情页离开时停止订阅并在语言切换后重载', (tester) async {
      await mount(tester, page(isPopup: true));
      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pump();
      expect(tickers.stops, 0);
      expect(controller.isWsSubscribed.value, isTrue);
      await finish(tester);

      tickers = _Tickers();
      await mount(tester, page());
      expect(spotPlates.loads, greaterThan(0));
      final loads = spotPlates.loads;
      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pump();
      expect(tickers.stops, 1);

      eventBus.fire(MSXLanChangeNotify());
      await tester.pump();
      await tester.pump();
      expect(spotPlates.loads, loads + 1);
      await finish(tester);
    });
  });
}
