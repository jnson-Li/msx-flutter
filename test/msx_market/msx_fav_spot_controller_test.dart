import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_spot_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// 加密货币现货自选控制器。目录、行情和订阅都用假实现，不访问网络。

MSXSpotQuotaListModel _row(String symbol, {String close = '1'}) {
  return MSXSpotQuotaListModel(
    symbol: symbol,
    quoteCurrency: 'usdt',
    close: close,
    realClose: close,
    realCr: '0.1',
    vol: '3',
    isOptional: true,
  );
}

class _Repo extends MSXQuotaRepo {
  List<String> symbols = ['btc_usdt', 'eth_usdt'];
  bool? emptyFlag = false;
  bool failLoad = false;
  bool failUnit = false;

  /// 为 true 时，每次加载都要等测试放行，用来制造请求先后返回的顺序。
  bool gated = false;
  final List<Completer<void>> pending = [];
  String unit = 'USD';
  int loads = 0;
  bool tickerGated = false;
  final List<Completer<void>> tickerPending = [];
  String? requestedId;
  MSXBizType? requestedBiz;
  List<String>? added;
  List<String?>? replaced;
  MSXQuotaSortTypeEnum? sortedAs;
  int wsApplies = 0;

  @override
  Future<String> obtainConvertCoinUnit() async {
    if (failUnit) {
      throw StateError('unit');
    }
    return unit;
  }

  @override
  Future<Pair<bool?, List<MSXSpotQuotaListModel>>> obtainTabSymbolList({
    required MSXQuotaItemModel quotaBean,
    required MSXBizType bizType,
    required bool isPopup,
  }) async {
    loads++;
    requestedId = quotaBean.id;
    requestedBiz = bizType;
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
    return Pair(emptyFlag, [for (final symbol in snapshot) _row(symbol)]);
  }

  @override
  Future<List<MSXSpotQuotaListModel>> getTabSymbolTickers({
    required List<MSXSpotQuotaListModel> tabList,
    bool isToConverIn = true,
  }) async {
    final snapshot = List<MSXSpotQuotaListModel>.of(tabList);
    if (tickerGated) {
      final gate = Completer<void>();
      tickerPending.add(gate);
      await gate.future;
    }
    return [for (final item in snapshot) _row(item.symbol ?? '', close: '9')];
  }

  @override
  Future<List<MSXSpotQuotaListModel>> sortSpotQuotaList(
    List<MSXSpotQuotaListModel> originList,
    MSXQuotaSortTypeEnum type,
    bool isOptionalSort, {
    bool sortDefault = true,
  }) async {
    sortedAs = type;
    if (type == MSXQuotaSortTypeEnum.nameDown) {
      return originList.reversed.toList();
    }
    return originList;
  }

  @override
  Future<List<MSXSpotQuotaListModel>?> dealWsTickersDatas(
    List<MSXTickerModel> wsData,
    List<MSXSpotQuotaListModel> pageList,
  ) async {
    wsApplies++;
    return [
      for (final item in pageList)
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
  Future<bool> add2SpotOptional(List<String> list) async {
    added = List<String>.of(list);
    return true;
  }

  @override
  Future<bool> updateOptionalLists(
    List<MSXSpotSymbolStar?>? spotLastList,
    List<MSXSpotSymbolStar?>? futuresLastList,
    List<MSXSpotSymbolStar?>? onChainLastList,
  ) async {
    replaced = spotLastList?.map((item) => item?.symbol).toList();
    return true;
  }
}

class _Tickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  int starts = 0;
  int stops = 0;

  @override
  void startTickerFollow() {
    starts++;
  }

  @override
  void stopTickerFollow() {
    stops++;
  }
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late MSXEventBus previousBus;
  late _Repo repo;
  late _Tickers tickers;
  late MSXFavSpotController controller;

  setUp(() {
    Get.testMode = true;
    previousBus = eventBus;
    eventBus = MSXEventBus();
    repo = _Repo();
    tickers = _Tickers();
  });

  tearDown(() {
    if (!controller.isClosed) {
      controller.onClose();
    }
    eventBus = previousBus;
    Get.reset();
  });

  Future<void> boot() async {
    controller = MSXFavSpotController(
      quotaRepository: repo,
      tickersRepository: tickers,
    );
    controller.onInit();
    controller.refreshData();
    await _flush();
  }

  List<String?> symbols() => controller.listData.map((e) => e.symbol).toList();

  group('加载', () {
    test('有收藏时展示行情价，并请求现货自选', () async {
      await boot();

      expect(controller.isWaiting, isFalse);
      expect(controller.loadFailed, isFalse);
      expect(controller.isOptionalEmpty, isFalse);
      expect(repo.requestedId, MSXQuotaItemIdEnum.optional.value);
      expect(repo.requestedBiz, MSXBizType.spot);
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      expect(controller.listData.first.close, '9');
      expect(controller.convertCoinUnit, 'USD');
    });

    test('自选为空时记下推荐交易对', () async {
      repo.emptyFlag = true;
      await boot();

      expect(controller.isOptionalEmpty, isTrue);
      expect(controller.addToOptionalSymbolList, ['btc_usdt', 'eth_usdt']);
    });

    test('首次加载失败结束骨架并标记失败', () async {
      repo.failLoad = true;
      await boot();

      expect(controller.isWaiting, isFalse);
      expect(controller.loadFailed, isTrue);
      expect(controller.listData, isEmpty);
    });

    test('已有列表时再次加载失败保留旧数据', () async {
      await boot();
      repo.failLoad = true;
      controller.refreshData(forceRefresh: true);
      await _flush();

      expect(controller.loadFailed, isFalse);
      expect(symbols(), ['btc_usdt', 'eth_usdt']);
    });

    test('折合单位失败时保留上一次的单位', () async {
      await boot();
      repo.failUnit = true;
      eventBus.fire(MSXCurrencyEvent());
      await _flush();

      expect(controller.convertCoinUnit, 'USD');
    });
  });

  group('登录、收藏和底部 Tab', () {
    test('登录和退出都会重新拉列表', () async {
      await boot();

      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await _flush();
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await _flush();

      expect(repo.loads, 3);
    });

    test('只有现货自选收藏事件和行情编辑事件会刷新', () async {
      await boot();
      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      await _flush();
      expect(repo.loads, 1);

      eventBus.fire(MSXCollectEvent(page: 'spotList'));
      await _flush();
      eventBus.fire(MSXQuotaEvent());
      await _flush();
      expect(repo.loads, 3);
    });

    test('进入行情页刷新并订阅，离开行情页取消订阅', () async {
      await boot();
      eventBus.fire(MSXAppTabSelectEvent(type: 'market', index: 1));
      await _flush();
      expect(repo.loads, 2);
      expect(tickers.starts, 1);

      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await _flush();
      expect(tickers.stops, 1);
      expect(controller.isWsSubscribed, isFalse);
    });

    test('关闭时停止订阅，之后的登录事件不再刷新', () async {
      await boot();
      await controller.requestWsFollow(true);
      final loads = repo.loads;
      controller.onClose();
      await _flush();

      expect(tickers.starts, 1);
      expect(tickers.stops, 1);
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      eventBus.fire(MSXCollectEvent(page: 'spotList'));
      await _flush();
      expect(repo.loads, loads);
    });
  });

  group('并发刷新', () {
    // 手动创建控制器并让每次加载都挂起，由测试决定谁先返回。
    Future<void> startTwoRefreshes() async {
      controller = MSXFavSpotController(
        quotaRepository: repo,
        tickersRepository: tickers,
      );
      controller.onInit();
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
      expect(controller.isWaiting, isFalse);

      repo.pending[0].complete();
      await _flush();
      expect(symbols(), ['new_usdt']);
      expect(controller.loadFailed, isFalse);
    });

    test('旧请求先返回时不提前结束骨架，新请求返回后展示新列表', () async {
      await startTwoRefreshes();

      repo.pending[0].complete();
      await _flush();
      expect(controller.isWaiting, isTrue);
      expect(symbols(), isEmpty);

      repo.pending[1].complete();
      await _flush();
      expect(controller.isWaiting, isFalse);
      expect(symbols(), ['new_usdt']);
    });

    test('强制刷新换了同长度的交易对时，随后的普通刷新仍展示新交易对', () async {
      await boot();
      repo.gated = true;
      repo.symbols = ['sol_usdt', 'eth_usdt'];
      controller.refreshData(forceRefresh: true);
      await _flush();
      controller.refreshData();
      await _flush();
      expect(repo.pending, hasLength(2));

      repo.pending[1].complete();
      await _flush();
      expect(symbols(), ['sol_usdt', 'eth_usdt']);

      repo.pending[0].complete();
      await _flush();
      expect(symbols(), ['sol_usdt', 'eth_usdt']);
    });

    test('依次刷新时，每次返回都更新列表', () async {
      await boot();
      repo.symbols = ['sol_usdt'];

      controller.refreshData(forceRefresh: true);
      await _flush();

      expect(symbols(), ['sol_usdt']);
      expect(controller.loadFailed, isFalse);
    });

    test('旧请求停在行情时，新请求失败后仍保留上一份带行情的列表', () async {
      await boot();
      expect(controller.listData.first.close, '9');

      repo.tickerGated = true;
      repo.symbols = ['sol_usdt'];
      controller.refreshData(forceRefresh: true);
      await _flush();
      expect(repo.tickerPending, hasLength(1));
      expect(symbols(), ['btc_usdt', 'eth_usdt']);

      repo.failLoad = true;
      controller.refreshData(forceRefresh: true);
      await _flush();
      repo.tickerPending.single.complete();
      await _flush();

      expect(symbols(), ['btc_usdt', 'eth_usdt']);
      expect(controller.listData.first.close, '9');
      expect(controller.loadFailed, isFalse);
    });
  });

  group('排序、置顶、批量添加和行情', () {
    test('按名称倒序使用仓库返回的顺序', () async {
      await boot();
      controller.sortList(MSXQuotaSortTypeEnum.nameDown);
      await _flush();

      expect(repo.sortedAs, MSXQuotaSortTypeEnum.nameDown);
      expect(symbols(), ['eth_usdt', 'btc_usdt']);
    });

    test('置顶已有交易对会按新顺序提交，缺少的交易对不插入空位', () async {
      await boot();
      controller.singleTop(symbol: 'eth_usdt');
      await _flush();
      expect(repo.replaced, ['eth_usdt', 'btc_usdt']);

      controller.singleTop(symbol: 'missing_usdt');
      await _flush();
      expect(repo.replaced, ['btc_usdt', 'eth_usdt']);
    });

    test('拖拽重排按新下标提交', () async {
      await boot();
      controller.reOrder(oldIndex: 0, newIndex: 2);
      await _flush();

      expect(repo.replaced, ['eth_usdt', 'btc_usdt']);
    });

    test('推荐名单会批量加入自选', () async {
      repo.emptyFlag = true;
      await boot();
      controller.mutiAddFavorite();
      await _flush();

      expect(repo.added, ['btc_usdt', 'eth_usdt']);
      expect(repo.loads, greaterThan(1));
    });

    test('现货推送写入最新价，合约回调和空列表忽略', () async {
      await boot();
      controller.didReceiveTickersData([_tick('btc_usdt', '11')]);
      await _flush();
      expect(controller.listData.first.close, '11');

      controller.didReceiveFuturesTickersData(
        [_tick('btc_usdt', '12')],
        MSXKlineMarketType.uType,
      );
      await _flush();
      expect(controller.listData.first.close, '11');
      expect(repo.wsApplies, 1);

      repo.failLoad = true;
      controller.listData = [];
      controller.didReceiveTickersData([_tick('btc_usdt', '13')]);
      await _flush();
      expect(repo.wsApplies, 1);
    });

    test('连续切换订阅时只保留最后一次', () async {
      await boot();
      final pending = controller.requestWsFollow(true);
      controller.requestWsFollow(false);
      await controller.requestWsFollow(true);
      await pending;

      expect(tickers.starts, 1);
      expect(tickers.stops, 0);
      expect(controller.isWsSubscribed, isTrue);
    });
  });
}

MSXTickerModel _tick(String symbol, String close) {
  return MSXTickerModel(
      symbol: symbol, close: close, changeRate: '0.2', volume: '8');
}
