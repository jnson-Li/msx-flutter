import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_page.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _Source extends MSXRwaFuturesHttpMarketSource {
  _Source(MSXFuturesMarketDataRepository configs, MSXFuturesTickerStore tickers)
      : super(configRepository: configs, tickerStore: tickers);

  final metadata = Completer<void>();
  @override
  Future<List<CexFuturesPlate>> fetchPlates() async {
    await metadata.future;
    return [
      CexFuturesPlate(
          id: 1, parentId: 0, level: 1, plate: '科技', plateCode: 'TECH')
    ];
  }

  @override
  Future<List<MSXRwaFuturesCoin>> fetchCoins() async {
    await metadata.future;
    return [];
  }

  @override
  Future<Map<String, String>> fetchLogos() async {
    await metadata.future;
    return {};
  }
}

class _Stars extends MSXRwaFuturesStarRepository {
  _Stars() : super(isLoggedIn: () => false);
  final pending = <Completer<List<String>>>[];
  @override
  Future<List<String>> symbols() {
    final request = Completer<List<String>>();
    pending.add(request);
    return request.future;
  }
}

// 保留真实首屏加载和页面/列表生命周期，只隔离网络、原生行情连接和收藏接口。
class _Page extends MSXRwaFuturesQuotaPageController {
  _Page(MSXRwaFuturesQuotaRepository repository)
      : super(isPopup: true, repository: repository);
  @override
  void startWsFollow() {}
  @override
  void stopWsFollow() {}
}

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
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
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  for (final scenario in [
    [false, false],
    [true, false],
    [false, true]
  ]) {
    final closeEarly = scenario[0];
    final metadataFails = scenario[1];
    testWidgets('缓存首开列表 close=$closeEarly metadataFails=$metadataFails',
        (tester) async {
      final configs = MSXFuturesMarketDataRepository(
          loader: (_) async => [
                MSXFuturesSymbolModel.fromMap({
                  'symbol': 'aapl_usdt',
                  'baseCoin': 'aapl',
                  'quoteCoin': 'usdt',
                  'contractType': 'RWA',
                  'isDisplay': true,
                  'plates': [1],
                }),
              ]);
      final tickers = MSXFuturesTickerStore(
          loader: (_) async => [
                MSXFuturesTicker.fromJson({'s': 'aapl_usdt', 'c': '190'},
                    applyOpenPrice: false),
              ]);
      await configs.load(MSXKlineMarketType.rwaFutures);
      await tickers.load(MSXKlineMarketType.rwaFutures);
      final source = _Source(configs, tickers);
      final repository = MSXRwaFuturesQuotaRepository(
          source: source,
          convertQuote: (_, amount) => amount,
          logoOf: (_) => null);
      final stars = _Stars();
      final page = Get.put<MSXRwaFuturesQuotaPageController>(_Page(repository),
          tag: 'first');
      final lists = <MSXRwaFuturesQuotaListController>[];
      final selected = <String>[];
      await mount(
          tester,
          MSXRwaFuturesQuotaPage(
            isPopup: true,
            inputKey: 'first',
            onSymbolSelected: selected.add,
            listControllerFactory: (tab, index, tag) {
              final list = MSXRwaFuturesQuotaListController(
                  tabBean: tab,
                  index: index,
                  pageTag: tag,
                  repository: repository,
                  starRepository: stars,
                  preferCachedCatalog: true);
              lists.add(list);
              return list;
            },
          ));
      final all = lists.singleWhere((list) => list.tabBean.id == 'all');
      expect(all.isLoading, isFalse);
      expect(all.listData.single.symbol, 'aapl_usdt');
      expect(find.text('AAPLUSDT'), findsOneWidget);
      await tester.tap(find.text('AAPLUSDT'));
      expect(selected, ['aapl_usdt']);
      expect(repository.cachedSymbol('AAPL-USDT')?.symbol, 'aapl_usdt');
      expect(source.metadata.isCompleted, isFalse);
      expect(stars.pending.every((request) => !request.isCompleted), isTrue);
      expect(tester.takeException(), isNull);
      if (closeEarly) await tester.pumpWidget(const SizedBox());
      if (metadataFails) {
        source.metadata.completeError(StateError('metadata offline'));
      } else {
        source.metadata.complete();
      }
      for (final request in stars.pending.toList()) {
        request.complete(['aapl_usdt']);
      }
      await tester.pump(const Duration(milliseconds: 350));
      // 板块补齐会挂载新列表并发布 revision；逐帧完成随后发起的收藏请求。
      for (var frame = 0; frame < 5; frame++) {
        for (final request in stars.pending
            .where((request) => !request.isCompleted)
            .toList()) {
          request.complete(['aapl_usdt']);
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
      if (closeEarly) {
        expect(page.isClosed, isTrue);
        expect(lists.every((list) => list.isClosed), isTrue);
      } else {
        expect(page.tabs.any((tab) => tab.name == '科技'), !metadataFails);
        final activeAll = lists
            .lastWhere((list) => !list.isClosed && list.tabBean.id == 'all');
        expect(activeAll.listData.single.isOptional, isTrue,
            reason: '补齐板块后验证当前挂载的列表，旧列表可能已随 TabController 重建释放');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
