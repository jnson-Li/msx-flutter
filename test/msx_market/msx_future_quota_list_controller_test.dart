import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 加密货币合约行情列表控制器。目录、行情和页面订阅都用假实现，不访问网络。

MSXFuturesQuotaListBean _row(String symbol, {String close = '1'}) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    quoteCurrency: 'usdt',
    close: close,
    realClose: close,
    realCr: '0.1',
    vol: '3',
    isOptional: false,
    deliveryDate: 0,
    labels: const [],
  );
}

class _Repo extends MSXFuturesQuotaRepo {
  List<String> symbols = ['btc_usdt', 'eth_usdt'];
  bool failLoad = false;

  /// 为 true 时，每次加载都要等测试放行，用来制造请求先后返回的顺序。
  bool gated = false;
  final List<Completer<void>> pending = [];
  int loads = 0;
  int favoriteCalls = 0;
  String? requestedId;
  bool? requestedOptional;
  MSXQuotaSortTypeEnum? sortedAs;
  int wsApplies = 0;

  /// 为 true 时，每批行情合并都要等测试放行，用来制造批次重叠。
  bool wsGated = false;
  final List<Completer<void>> wsPending = [];

  /// 为 true 时，行情合并抛出异常。
  bool failWs = false;

  /// 为 true 时，补行情价要等测试放行。用来让刷新停在写列表之前。
  bool tickerGated = false;
  final List<Completer<void>> tickerPending = [];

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
    loads++;
    requestedId = quotaBean.id;
    requestedOptional = isOptional;
    // 请求发出时就取走当时的目录，放行前改 symbols 不影响这次返回。
    final snapshot = List<String>.of(symbols);
    if (gated) {
      final gate = Completer<void>();
      pending.add(gate);
      await gate.future;
    }
    if (failLoad) {
      throw StateError('load');
    }
    return Pair(false, [for (final symbol in snapshot) _row(symbol)]);
  }

  @override
  Future<List<MSXFuturesQuotaListBean>> obtainTabSymbolTickers({
    required List<MSXFuturesQuotaListBean> tabList,
    required String typeApi,
    required bool isOptional,
    bool refresh = false,
  }) async {
    final snapshot = List<MSXFuturesQuotaListBean>.of(tabList);
    if (tickerGated) {
      final gate = Completer<void>();
      tickerPending.add(gate);
      await gate.future;
    }
    return [for (final item in snapshot) _row(item.symbol ?? '', close: '9')];
  }

  @override
  Future<List<MSXFuturesQuotaListBean>> sortFuturesQuotaList(
    List<MSXFuturesQuotaListBean> originList,
    MSXQuotaSortTypeEnum type,
    bool isOptionalSort, {
    bool sortDefault = true,
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) async {
    sortedAs = type;
    if (type == MSXQuotaSortTypeEnum.nameDown) {
      return originList.reversed.toList();
    }
    return originList;
  }

  @override
  Future<List<MSXFuturesQuotaListBean>?> dealWsTickersDatas(
    List<MSXTickerModel> wsData,
    List<MSXFuturesQuotaListBean> pageList,
  ) async {
    wsApplies++;
    // 合并时就取走当时的列表快照，放行前列表再变也不影响这一批的结果。
    final snapshot = List<MSXFuturesQuotaListBean>.of(pageList);
    if (wsGated) {
      final gate = Completer<void>();
      wsPending.add(gate);
      await gate.future;
    }
    if (failWs) {
      throw StateError('ws');
    }
    return [
      for (final item in snapshot)
        _row(
          item.symbol ?? '',
          close: wsData
                  .firstOrNullWhere((tick) => tick.symbol == item.symbol)
                  ?.close ??
              item.close ??
              '',
        ),
    ];
  }

  @override
  Future<List<MSXFuturesQuotaListBean>> refreshFavoriteLists(
    List<MSXFuturesQuotaListBean> list,
    MSXQuotaItemModel tabBean, {
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) async {
    favoriteCalls++;
    return list;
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

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  const pageTag = 'future-list-test';
  late MSXEventBus previousBus;
  late _Repo repo;
  late MSXFutureQuotaListController controller;

  setUp(() {
    WidgetsFlutterBinding.ensureInitialized();
    Get.testMode = true;
    previousBus = eventBus;
    eventBus = MSXEventBus();
    repo = _Repo();
    Get.put(
      MSXFutureQuotaPageController(
          apiRepo: _Repo(), tickersRepository: _Tickers()),
      tag: pageTag,
    );
  });

  tearDown(() {
    if (!controller.isClosed) {
      controller.onClose();
    }
    eventBus = previousBus;
    Get.reset();
  });

  Future<void> boot({
    MSXQuotaItemModel? tab,
    int index = 0,
    bool isPopup = false,
  }) async {
    controller = MSXFutureQuotaListController(
      tabBean: tab ??
          MSXQuotaItemModel(
            name: '全部',
            id: MSXQuotaItemIdEnum.all.value,
          ),
      index: index,
      isPopup: isPopup,
      pageControllerTag: pageTag,
      quotaRepository: repo,
    );
    controller.onInit();
    await _flush();
  }

  List<String?> symbols() => controller.listData.map((e) => e.symbol).toList();

  group('加载和子板块', () {
    test('首次加载写入行情价，并按当前板块请求', () async {
      await boot();

      expect(controller.isLoading.value, isFalse);
      expect(controller.loadFailed, isFalse);
      expect(repo.requestedId, MSXQuotaItemIdEnum.all.value);
      expect(repo.requestedOptional, isFalse);
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      expect(controller.listData.first.close, '9');
    });

    test('首次失败进入失败态，已有列表再失败保留旧数据', () async {
      repo.failLoad = true;
      await boot();
      expect(controller.loadFailed, isTrue);
      expect(controller.listData, isEmpty);

      repo.failLoad = false;
      await controller.refreshData(forceRefresh: true);
      await _flush();
      repo.failLoad = true;
      await controller.refreshData(forceRefresh: true);
      await _flush();

      expect(controller.loadFailed, isFalse);
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
    });

    test('切换子板块后按选中的子板块重新请求', () async {
      final hot = MSXQuotaItemModel(name: '热门', id: 'hot');
      final newest = MSXQuotaItemModel(name: '新币', id: 'fresh');
      await boot(
        tab: MSXQuotaItemModel(
          name: '板块',
          id: 'plate',
          subplates: [hot, newest],
        ),
      );
      expect(repo.requestedId, 'hot');

      await controller.selectSubplate(newest);
      expect(controller.currentSubplate?.value.id, 'fresh');
      expect(repo.requestedId, 'fresh');

      final loads = repo.loads;
      await controller.selectSubplate(newest);
      expect(repo.loads, loads);
    });
  });

  group('并发刷新', () {
    // 首次加载完成后，让后续每次刷新都挂起，由测试决定谁先返回。
    Future<void> startTwoRefreshes() async {
      await boot();
      repo.gated = true;
      repo.symbols = ['old_usdt'];
      controller.refreshData(forceRefresh: true);
      await _flush();
      repo.symbols = ['new_usdt'];
      controller.refreshData(forceRefresh: true);
      await _flush();
      expect(repo.pending, hasLength(2));
    }

    test('旧请求晚于新请求返回时，不覆盖新请求的列表', () async {
      await startTwoRefreshes();

      repo.pending[1].complete();
      await _flush();
      expect(symbols(), ['new_usdt']);
      expect(controller.isRefreshing.value, isFalse);

      repo.pending[0].complete();
      await _flush();
      expect(symbols(), ['new_usdt']);
      expect(controller.isRefreshing.value, isFalse);
      expect(controller.loadFailed, isFalse);
    });

    test('旧请求先返回时不改列表，也不提前清掉刷新中标记', () async {
      await startTwoRefreshes();

      repo.pending[0].complete();
      await _flush();
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      expect(controller.isRefreshing.value, isTrue);

      repo.pending[1].complete();
      await _flush();
      expect(symbols(), ['new_usdt']);
      expect(controller.isRefreshing.value, isFalse);
      expect(controller.isLoading.value, isFalse);
    });

    test('旧请求失败不影响新请求已展示的列表', () async {
      await startTwoRefreshes();

      repo.pending[1].complete();
      await _flush();
      repo.failLoad = true;
      repo.pending[0].complete();
      await _flush();

      expect(symbols(), ['new_usdt']);
      expect(controller.loadFailed, isFalse);
    });

    test('控制器关闭后才返回的请求，不再写入列表', () async {
      controller = MSXFutureQuotaListController(
        tabBean: MSXQuotaItemModel(
          name: '全部',
          id: MSXQuotaItemIdEnum.all.value,
        ),
        index: 0,
        pageControllerTag: pageTag,
        quotaRepository: repo,
      );
      Get.put(controller);
      await _flush();
      expect(symbols(), ['btc_usdt', 'eth_usdt']);

      repo.gated = true;
      repo.symbols = ['late_usdt'];
      controller.refreshData(forceRefresh: true);
      await _flush();
      Get.delete<MSXFutureQuotaListController>();
      expect(controller.isClosed, isTrue);

      repo.pending.single.complete();
      await _flush();

      expect(symbols(), isNot(contains('late_usdt')));
    });

    test('依次刷新时，每次返回都更新列表', () async {
      await boot();
      repo.symbols = ['sol_usdt'];

      await controller.refreshData(forceRefresh: true);
      await _flush();

      expect(symbols(), ['sol_usdt']);
      expect(controller.isRefreshing.value, isFalse);
    });
  });

  group('排序、收藏和登录', () {
    test('倒序后取消排序恢复原始顺序，并保留已更新的价格', () async {
      await boot();
      controller.sortData(MSXQuotaSortTypeEnum.nameDown);
      await _flush();
      expect(repo.sortedAs, MSXQuotaSortTypeEnum.nameDown);
      expect(symbols(), ['eth_usdt', 'btc_usdt']);

      controller.listData.first.close = '11';
      controller.sortData(MSXQuotaSortTypeEnum.none);
      await _flush();

      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      expect(
        controller.listData
            .firstWhere((item) => item.symbol == 'eth_usdt')
            .close,
        '11',
      );
    });

    test('登录和行情编辑会刷新，合约收藏事件会核对收藏状态', () async {
      await boot();
      final loads = repo.loads;

      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await _flush();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await _flush();
      eventBus.fire(MSXQuotaEvent());
      await _flush();
      expect(repo.loads, loads + 3);

      eventBus.fire(MSXCollectEvent(page: 'spotList'));
      await _flush();
      expect(repo.favoriteCalls, 0);

      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      await _flush();
      expect(repo.favoriteCalls, 1);
    });

    test('弹层自选收到其他页收藏事件也会刷新列表', () async {
      await boot(
        tab: MSXQuotaItemModel(
          name: '自选',
          id: MSXQuotaItemIdEnum.optional.value,
        ),
        isPopup: true,
      );
      final loads = repo.loads;
      expect(repo.requestedOptional, isTrue);

      eventBus.fire(MSXCollectEvent(page: 'drawer'));
      await _flush();

      expect(repo.loads, greaterThan(loads));
    });
  });

  group('行情推送', () {
    test('共享行情按 symbol 写入当前列表', () async {
      await boot();
      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();

      expect(repo.wsApplies, 1);
      expect(controller.listData.first.close, '11');
    });

    test('上一批还在合并时，新行情先缓冲，等上一批写完再处理，最终是最新价', () async {
      await boot();
      repo.wsGated = true;

      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();
      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '12',
      );
      await _flush();

      // 第一批未完成，第二批不能并发开始。
      expect(repo.wsApplies, 1);
      expect(controller.isConsumingWsBuffer, isTrue);

      repo.wsPending[0].complete();
      await _flush();
      expect(repo.wsApplies, 2);
      expect(controller.listData.first.close, '11');

      repo.wsPending[1].complete();
      await _flush();
      expect(controller.listData.first.close, '12');
      expect(controller.isConsumingWsBuffer, isFalse);
    });

    test('行情合并抛出异常时被捕获，列表保持不变，之后仍可继续处理', () async {
      await boot();
      repo.failWs = true;

      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();

      expect(controller.listData.first.close, '9');
      expect(controller.isConsumingWsBuffer, isFalse);

      repo.failWs = false;
      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '12',
      );
      await _flush();
      expect(controller.listData.first.close, '12');
    });

    test('行情合并期间列表已刷新时，丢弃这批过期行情，不盖掉刷新结果', () async {
      await boot();
      repo.wsGated = true;

      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();
      expect(repo.wsPending, hasLength(1));

      // 行情合并还在进行时，列表被刷新成新的目录。
      repo.symbols = ['new_usdt'];
      await controller.refreshData(forceRefresh: true);
      await _flush();
      expect(symbols(), ['new_usdt']);

      repo.wsPending[0].complete();
      await _flush();

      expect(symbols(), ['new_usdt']);
      expect(controller.listData.first.close, '9');
    });

    test('补种拿到旧价格时，后完成也不能盖掉已经写入的新价格', () async {
      await boot();
      repo.wsGated = true;

      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();
      expect(repo.wsPending, hasLength(1));

      controller.reseedFromCurrentTickers();
      await _flush();
      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '12',
      );
      await _flush();

      // 先放行更新的行情。若补种仍拿着旧快照并行处理，它最后写回会把价格盖回 11。
      while (repo.wsPending.any((gate) => !gate.isCompleted)) {
        final List<Completer<void>> open = repo.wsPending
            .where((gate) => !gate.isCompleted)
            .toList();
        open.last.complete();
        await _flush();
      }

      expect(controller.listData.first.close, '12');
    });

    test('刷新先开始、行情后合并时，刷新完成后的旧行情不盖掉新列表', () async {
      await boot();
      repo.gated = true;
      repo.symbols = ['new_usdt'];
      final refreshing = controller.refreshData(forceRefresh: true);
      await _flush();
      expect(repo.pending, hasLength(1));

      repo.wsGated = true;
      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();
      expect(repo.wsPending, hasLength(1));

      repo.pending.single.complete();
      await refreshing;
      await _flush();
      expect(symbols(), ['new_usdt']);

      repo.wsPending.single.complete();
      await _flush();
      expect(symbols(), ['new_usdt']);
      expect(controller.listData.single.close, '9');
    });

    test('刷新停在行情时，失败的新请求不改变取消排序用的原始顺序', () async {
      await boot();
      repo.tickerGated = true;
      repo.symbols = ['sol_usdt'];
      controller.refreshData(forceRefresh: true);
      await _flush();
      expect(repo.tickerPending, hasLength(1));

      repo.failLoad = true;
      await controller.refreshData(forceRefresh: true);
      await _flush();
      repo.tickerPending.single.complete();
      await _flush();

      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      controller.sortData(MSXQuotaSortTypeEnum.nameDown);
      await _flush();
      controller.sortData(MSXQuotaSortTypeEnum.none);
      await _flush();
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
    });

    test('行情合并期间控制器关闭时，不再写入列表', () async {
      controller = MSXFutureQuotaListController(
        tabBean: MSXQuotaItemModel(
          name: '全部',
          id: MSXQuotaItemIdEnum.all.value,
        ),
        index: 0,
        pageControllerTag: pageTag,
        quotaRepository: repo,
      );
      Get.put(controller);
      await _flush();
      expect(controller.listData.first.close, '9');
      repo.wsGated = true;

      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();
      expect(repo.wsPending, hasLength(1));

      // 页面销毁后，合并才返回。
      Get.delete<MSXFutureQuotaListController>();
      expect(controller.isClosed, isTrue);

      repo.wsPending[0].complete();
      await _flush();

      expect(controller.listData.first.close, '9');
    });

    test('列表为空时不消费行情推送', () async {
      repo.failLoad = true;
      await boot();
      controller.shared.tickersDataMapShared['btc_usdt'] = MSXTickerModel(
        symbol: 'btc_usdt',
        close: '11',
      );
      await _flush();

      expect(repo.wsApplies, 0);
      expect(controller.listData, isEmpty);
    });
  });
}
