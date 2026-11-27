import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// 加密货币现货行情列表控制器。目录和服务器时间都用假实现，不访问网络。

const int _serverTime = 1700000000000;
const int _day = 24 * 60 * 60 * 1000;

MSXSpotQuotaListModel _row(
  String symbol, {
  String? state,
  int? stateTime,
  String? nextState,
  int? nextStateTime,
  bool? isListing,
  int? listingEndTime,
}) {
  return MSXSpotQuotaListModel(
    symbol: symbol,
    quoteCurrency: 'usdt',
    state: state,
    stateTime: stateTime,
    nextState: nextState,
    nextStateTime: nextStateTime,
    isListing: isListing,
    listingEndTime: listingEndTime,
  );
}

class _Repo extends MSXQuotaRepo {
  List<MSXSpotQuotaListModel> rows = [
    _row('btc_usdt'),
    _row('eth_usdt'),
  ];
  bool? emptyFlag = false;
  bool failLoad = false;

  /// 为 true 时，每次加载都要等测试放行，用来制造请求先后返回的顺序。
  bool gated = false;
  final List<Completer<void>> pending = [];

  /// 为 true 时，补行情价要等测试放行。用来让刷新停在写列表之前。
  bool tickerGated = false;
  final List<Completer<void>> tickerPending = [];
  int loads = 0;
  int favoriteCalls = 0;
  String? requestedId;
  bool? requestedPopup;

  @override
  Future<Pair<bool?, List<MSXSpotQuotaListModel>>> obtainTabSymbolList({
    required MSXQuotaItemModel quotaBean,
    required MSXBizType bizType,
    required bool isPopup,
  }) async {
    loads++;
    requestedId = quotaBean.id;
    requestedPopup = isPopup;
    // 请求发出时就取走当时的目录，放行前改 rows 不影响这次返回。
    final snapshot = rows.map(_copy).toList();
    if (gated) {
      final gate = Completer<void>();
      pending.add(gate);
      await gate.future;
    }
    if (failLoad) {
      throw StateError('load');
    }
    return Pair(emptyFlag, snapshot);
  }

  @override
  Future<List<MSXSpotQuotaListModel>> getTabSymbolTickers({
    required List<MSXSpotQuotaListModel> tabList,
    bool isToConverIn = true,
  }) async {
    final snapshot = tabList.map(_copy).toList();
    if (tickerGated) {
      final gate = Completer<void>();
      tickerPending.add(gate);
      await gate.future;
    }
    return [
      for (final item in snapshot) item..close = '9',
    ];
  }

  @override
  Future<List<MSXSpotQuotaListModel>> refreshFavoriteLists(
    List<MSXSpotQuotaListModel> list,
    MSXQuotaItemModel tabBean,
  ) async {
    favoriteCalls++;
    return list;
  }

  MSXSpotQuotaListModel _copy(MSXSpotQuotaListModel source) {
    return _row(
      source.symbol ?? '',
      state: source.state,
      stateTime: source.stateTime,
      nextState: source.nextState,
      nextStateTime: source.nextStateTime,
      isListing: source.isListing,
      listingEndTime: source.listingEndTime,
    );
  }
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late MSXEventBus previousBus;
  late _Repo repo;
  late MSXSpotQuotaListController controller;

  setUp(() {
    WidgetsFlutterBinding.ensureInitialized();
    Get.testMode = true;
    previousBus = eventBus;
    eventBus = MSXEventBus();
    repo = _Repo();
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
    bool isPopup = false,
    Future<int?> Function()? serverTime,
  }) async {
    controller = MSXSpotQuotaListController(
      tabBean: tab ??
          MSXQuotaItemModel(name: '全部', id: MSXQuotaItemIdEnum.all.value),
      index: 0,
      isPopup: isPopup,
      quotaRepository: repo,
      newestServerTime: serverTime,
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

    test('切换子板块后按选中项重新请求，重复选择不再请求', () async {
      final hot = MSXQuotaItemModel(name: '热门', id: 'hot');
      final fresh = MSXQuotaItemModel(name: '新币', id: 'fresh');
      await boot(
        tab: MSXQuotaItemModel(
          name: '板块',
          id: 'plate',
          subplates: [hot, fresh],
        ),
      );
      expect(repo.requestedId, 'hot');

      await controller.selectSubplate(fresh);
      expect(controller.currentSubplate?.value.id, 'fresh');
      expect(repo.requestedId, 'fresh');

      final loads = repo.loads;
      await controller.selectSubplate(fresh);
      expect(repo.loads, loads);
    });
  });

  group('并发刷新', () {
    // 首次加载完成后，让后续每次刷新都挂起，由测试决定谁先返回。
    Future<void> startTwoRefreshes() async {
      await boot();
      repo.gated = true;
      repo.rows = [_row('old_usdt')];
      controller.refreshData(forceRefresh: true);
      await _flush();
      repo.rows = [_row('new_usdt')];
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

    test('刷新停在行情时，失败的新请求不改变取消排序用的原始顺序', () async {
      await boot();
      repo.tickerGated = true;
      repo.rows = [_row('sol_usdt')];
      controller.refreshData(forceRefresh: true);
      await _flush();
      expect(repo.tickerPending, hasLength(1));

      repo.failLoad = true;
      await controller.refreshData(forceRefresh: true);
      await _flush();
      repo.tickerPending.single.complete();
      await _flush();

      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      controller.sortData(MSXQuotaSortTypeEnum.nameUp);
      controller.sortData(MSXQuotaSortTypeEnum.none);
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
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
      controller = MSXSpotQuotaListController(
        tabBean: MSXQuotaItemModel(
          name: '全部',
          id: MSXQuotaItemIdEnum.all.value,
        ),
        index: 0,
        quotaRepository: repo,
      );
      Get.put(controller);
      await _flush();
      expect(symbols(), ['btc_usdt', 'eth_usdt']);

      repo.gated = true;
      repo.rows = [_row('late_usdt')];
      controller.refreshData(forceRefresh: true);
      await _flush();
      Get.delete<MSXSpotQuotaListController>();
      expect(controller.isClosed, isTrue);

      repo.pending.single.complete();
      await _flush();

      expect(symbols(), isNot(contains('late_usdt')));
    });

    test('依次刷新时，每次返回都更新列表', () async {
      await boot();
      repo.rows = [_row('sol_usdt')];

      await controller.refreshData(forceRefresh: true);
      await _flush();

      expect(symbols(), ['sol_usdt']);
      expect(controller.isRefreshing.value, isFalse);
    });
  });

  group('排序、登录和收藏', () {
    test('名称倒序后取消排序恢复原始顺序，并保留已更新的价格', () async {
      await boot();
      controller.sortData(MSXQuotaSortTypeEnum.nameDown);
      expect(symbols(), ['eth_usdt', 'btc_usdt']);

      controller.listData.first.close = '11';
      controller.sortData(MSXQuotaSortTypeEnum.none);

      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      expect(
        controller.listData
            .firstWhere((item) => item.symbol == 'eth_usdt')
            .close,
        '11',
      );
    });

    test('登录和行情编辑会刷新，现货收藏事件会核对收藏状态', () async {
      await boot();
      final loads = repo.loads;

      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await _flush();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await _flush();
      eventBus.fire(MSXQuotaEvent());
      await _flush();
      expect(repo.loads, loads + 3);

      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      await _flush();
      expect(repo.favoriteCalls, 0);

      eventBus.fire(MSXCollectEvent(page: 'spotList'));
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
      expect(repo.requestedPopup, isTrue);

      eventBus.fire(MSXCollectEvent(page: 'drawer'));
      await _flush();

      expect(repo.loads, greaterThan(loads));
    });
  });

  group('最新上线', () {
    test('30 天内的在线交易对进主列表，即将上线和集合竞价分开', () async {
      repo.rows = [
        _row(
          'recent_usdt',
          state: MSXSpotMarketState.online.value,
          stateTime: _serverTime - _day,
        ),
        _row(
          'old_usdt',
          state: MSXSpotMarketState.online.value,
          stateTime: _serverTime - 31 * _day,
        ),
        _row(
          'soon_usdt',
          state: 'OFFLINE',
          nextState: MSXSpotMarketState.online.value,
          nextStateTime: _serverTime + _day,
        ),
        _row(
          'listing_usdt',
          state: 'OFFLINE',
          isListing: true,
          listingEndTime: _serverTime + 2 * _day,
        ),
      ];

      await boot(
        tab: MSXQuotaItemModel(
          name: '最新',
          id: MSXQuotaItemIdEnum.newest.value,
        ),
        serverTime: () async => _serverTime,
      );

      expect(symbols(), ['recent_usdt']);
      expect(controller.listData.single.close, '9');
      expect(
        controller.upcomingListData.map((item) => item.symbol),
        ['soon_usdt'],
      );
      expect(
        controller.listingListData.map((item) => item.symbol),
        ['listing_usdt'],
      );
    });
  });
}
