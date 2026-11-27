import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_future_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_future/msx_fav_future_list.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_spot/msx_fav_spot_list.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';

/// 加密货币自选列表的控制器归属。
/// 列表换成假仓库，只验证创建、销毁，以及先建新页再销毁旧页时新列表仍能刷新。

class _FutureRepo extends MSXFuturesQuotaRepo {
  int listLoads = 0;

  @override
  Future<String> obtainConvertCoinUnit() async => 'USD';

  @override
  Future<Pair<bool?, List<MSXFuturesQuotaListBean>>> obtainTypeSymbolList({
    required MSXQuotaItemModel quotaBean,
    required bool uFutures,
    MSXKlineMarketType? marketType,
    required bool isOptional,
    required int currentIndex,
    // 与生产签名保持一致。这些测试自己准备行数据，不使用传入的目录和自选。
    List<MSXFuturesSymbolModel>? configs,
    List<MSXSpotSymbolStar>? optionals,
    bool useProvidedOptionals = false,
    String? Function(String currency)? logoOf,
  }) async {
    listLoads++;
    return const Pair(false, []);
  }

  @override
  Future<List<MSXFuturesQuotaListBean>> obtainTabSymbolTickers({
    required List<MSXFuturesQuotaListBean> tabList,
    required String typeApi,
    required bool isOptional,
    bool refresh = false,
  }) async {
    return tabList;
  }
}

class _SpotRepo extends MSXQuotaRepo {
  int listLoads = 0;

  @override
  Future<String> obtainConvertCoinUnit() async => 'USD';

  @override
  Future<Pair<bool?, List<MSXSpotQuotaListModel>>> obtainTabSymbolList({
    required MSXQuotaItemModel quotaBean,
    required MSXBizType bizType,
    required bool isPopup,
  }) async {
    listLoads++;
    return const Pair(false, []);
  }

  @override
  Future<List<MSXSpotQuotaListModel>> getTabSymbolTickers({
    required List<MSXSpotQuotaListModel> tabList,
    bool isToConverIn = true,
  }) async {
    return tabList;
  }

  @override
  Future<List<MSXSpotQuotaListModel>> sortSpotQuotaList(
    List<MSXSpotQuotaListModel> originList,
    MSXQuotaSortTypeEnum type,
    bool isOptionalSort, {
    bool sortDefault = true,
  }) async {
    return originList;
  }
}

class _Tickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  @override
  void startTickerFollow() {}

  @override
  void stopTickerFollow() {}
}

void main() {
  setUpAll(() async => Lokalise.initMock());

  setUp(() {
    Get.testMode = true;
  });

  tearDown(Get.reset);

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
    await tester.pump(const Duration(milliseconds: 20));
  }

  group('合约自选列表', () {
    testWidgets('挂载时注册注入的控制器，销毁后注销，再挂载是新实例', (tester) async {
      final created = <MSXFavFutureController>[];
      Widget list() {
        return MSXFavFutureList(
          index: 1,
          controllerBuilder: () {
            final controller = MSXFavFutureController(
              quotaRepository: _FutureRepo(),
              tickersRepository: _Tickers(),
            );
            created.add(controller);
            return controller;
          },
        );
      }

      await mount(tester, list());
      expect(created, hasLength(1));
      expect(Get.find<MSXFavFutureController>(), same(created.single));
      expect(find.byKey(MSXQuoteListPlaceholder.emptyKey), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(Get.isRegistered<MSXFavFutureController>(), isFalse);
      expect(created.single.isClosed, isTrue);

      await mount(tester, list());
      expect(created, hasLength(2));
      expect(Get.find<MSXFavFutureController>(), same(created.last));
      expect(created.first.isClosed, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('先创建新列表再销毁旧列表时，留下的列表仍可刷新', (tester) async {
      final created = <MSXFavFutureController>[];
      final repo = _FutureRepo();
      Widget list(Key key) {
        return KeyedSubtree(
          key: key,
          child: MSXFavFutureList(
            index: 1,
            controllerBuilder: () {
              final controller = MSXFavFutureController(
                quotaRepository: repo,
                tickersRepository: _Tickers(),
              );
              created.add(controller);
              return controller;
            },
          ),
        );
      }

      await mount(tester, list(const ValueKey('first')));
      await tester.pumpWidget(host(list(const ValueKey('second'))));
      await tester.pump();

      // 新列表复用已注册的控制器，旧列表销毁后它仍要能刷新。
      final controller = created.single;
      expect(created, hasLength(1));
      expect(controller.isClosed, isFalse);
      expect(Get.find<MSXFavFutureController>(), same(controller));
      final state = tester.state<MSX_FavFutureListState>(
        find.byType(MSXFavFutureList),
      );
      expect(state.controller, same(controller));
      final loadsBeforeRefresh = repo.listLoads;
      state.controller.refreshData(forceRefresh: true);
      await tester.pump();
      expect(repo.listLoads, greaterThan(loadsBeforeRefresh));
      expect(controller.isClosed, isFalse);
      expect(Get.isRegistered<MSXFavFutureController>(), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(Get.isRegistered<MSXFavFutureController>(), isFalse);
      expect(controller.isClosed, isTrue);
    });
  });

  group('现货自选列表', () {
    testWidgets('挂载时注册注入的控制器，销毁后注销，再挂载是新实例', (tester) async {
      final created = <MSXFavSpotController>[];
      Widget list() {
        return MSXFavSpotList(
          index: 0,
          controllerBuilder: () {
            final controller = MSXFavSpotController(
              quotaRepository: _SpotRepo(),
              tickersRepository: _Tickers(),
            );
            created.add(controller);
            return controller;
          },
        );
      }

      await mount(tester, list());
      expect(created, hasLength(1));
      expect(Get.find<MSXFavSpotController>(), same(created.single));
      expect(find.byKey(MSXQuoteListPlaceholder.emptyKey), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(Get.isRegistered<MSXFavSpotController>(), isFalse);
      expect(created.single.isClosed, isTrue);

      await mount(tester, list());
      expect(created, hasLength(2));
      expect(Get.find<MSXFavSpotController>(), same(created.last));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('先创建新列表再销毁旧列表时，留下的列表仍可刷新', (tester) async {
      final created = <MSXFavSpotController>[];
      final repo = _SpotRepo();
      Widget list(Key key) {
        return KeyedSubtree(
          key: key,
          child: MSXFavSpotList(
            index: 0,
            controllerBuilder: () {
              final controller = MSXFavSpotController(
                quotaRepository: repo,
                tickersRepository: _Tickers(),
              );
              created.add(controller);
              return controller;
            },
          ),
        );
      }

      await mount(tester, list(const ValueKey('first')));
      await tester.pumpWidget(host(list(const ValueKey('second'))));
      await tester.pump();

      // 新列表复用已注册的控制器，旧列表销毁后它仍要能刷新。
      final controller = created.single;
      expect(created, hasLength(1));
      expect(controller.isClosed, isFalse);
      expect(Get.find<MSXFavSpotController>(), same(controller));
      final state = tester.state<MSX_FavSpotListState>(
        find.byType(MSXFavSpotList),
      );
      expect(state.controller, same(controller));
      final loadsBeforeRefresh = repo.listLoads;
      state.controller.refreshData(forceRefresh: true);
      await tester.pump();
      expect(repo.listLoads, greaterThan(loadsBeforeRefresh));
      expect(controller.isClosed, isFalse);
      expect(Get.isRegistered<MSXFavSpotController>(), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(Get.isRegistered<MSXFavSpotController>(), isFalse);
      expect(controller.isClosed, isTrue);
    });
  });
}
