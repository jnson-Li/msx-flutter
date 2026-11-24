import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';

/// 美股自选里的 RWA 现货控制器：行情合并、排序、收藏操作、事件刷新和 WS 订阅开关。
/// 目录、收藏和行情订阅都用假实现，不访问网络和 WebSocket。

/// 目录：立即返回一份新的交易对列表（控制器会改写行情行，不能复用同一批对象）。
class _Catalog extends MSXRwaSpotQuotaRepository {
  int calls = 0;
  Map<String, String> opens = {};

  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    calls++;
    return [
      for (final symbol in const [
        'aapl_usdt',
        'tsla_usdt',
        'msft_usdt',
        'zzz_usdt',
      ])
        MSXSpotQuotaListModel()
          ..symbol = symbol
          ..quoteCurrency = 'usdt'
          ..pricePrecision = 2,
    ];
  }

  @override
  Map<String, String> get openPrices => opens;

  @override
  String? convertQuote(String quote, String amount) => null;
}

/// 收藏：记录每次写操作，便于断言提交的内容。
class _Stars extends MSXRwaSpotStarRepository {
  _Stars() : super(isLoggedIn: () => false);

  List<String> favorites = [];
  List<String>? replacedWith;
  final List<String> removed = [];
  final List<String> topped = [];
  bool failRemove = false;

  @override
  Future<List<String>> symbols() async => List<String>.of(favorites);

  @override
  Future<void> replace(List<String> symbols) async {
    replacedWith = List<String>.of(symbols);
    favorites = List<String>.of(symbols);
  }

  @override
  Future<void> remove(String symbol) async {
    if (failRemove) {
      throw StateError('remove failed');
    }
    removed.add(symbol);
    favorites.remove(symbol);
  }

  @override
  Future<void> top(String symbol) async {
    topped.add(symbol);
  }
}

/// 行情订阅：只记录开关次数；failStart 为 true 时模拟订阅失败。
class _Tickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  int starts = 0;
  int stops = 0;
  bool failStart = false;

  @override
  void startTickerFollow() {
    if (failStart) {
      throw StateError('subscribe failed');
    }
    starts++;
  }

  @override
  void stopTickerFollow() {
    stops++;
  }
}

MSXTickerModel _tick(String symbol, String close, String change, String vol) {
  return MSXTickerModel(
    symbol: symbol,
    close: close,
    changeRate: change,
    volume: vol,
  );
}

/// 让已完成的 Future 和 WS 串行链都跑完。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late _Catalog catalog;
  late _Stars stars;
  late _Tickers tickers;
  late MSXFavRwaSpotController controller;
  var updates = 0;

  /// 创建并初始化控制器，等首次刷新完成。
  Future<void> boot({List<String> favorites = const []}) async {
    stars.favorites = List<String>.of(favorites);
    controller = MSXFavRwaSpotController(
      quotaRepository: catalog,
      starRepository: stars,
      tickersRepository: tickers,
    );
    controller.onInit();
    await _flush();
    updates = 0;
    controller.addListenerId(
      MSXFavRwaSpotController.listUpdate,
      () => updates++,
    );
  }

  setUp(() {
    Get.testMode = true;
    catalog = _Catalog();
    stars = _Stars();
    tickers = _Tickers();
    updates = 0;
  });

  tearDown(() => controller.onClose());

  List<String?> symbols() => controller.listData.map((e) => e.symbol).toList();

  group('首次加载与推荐空态', () {
    test('没有收藏：只推荐默认名单里目录存在的交易对，并预选全部', () async {
      await boot();

      expect(controller.isWaiting, isFalse);
      expect(controller.isOptionalEmpty, isTrue);
      // 默认名单含 aapl、tsla，目录里没有的跳过；msft、zzz 不在默认名单里。
      expect(symbols(), ['aapl_usdt', 'tsla_usdt']);
      expect(controller.addToOptionalSymbolList, ['aapl_usdt', 'tsla_usdt']);
      expect(controller.listData.every((e) => e.isOptional == false), isTrue);
    });

    test('有收藏：按收藏顺序展示并标记为已收藏', () async {
      await boot(favorites: ['tsla_usdt', 'aapl_usdt']);

      expect(controller.isOptionalEmpty, isFalse);
      expect(symbols(), ['tsla_usdt', 'aapl_usdt']);
      expect(controller.listData.every((e) => e.isOptional == true), isTrue);
    });

    test('收藏里有目录不存在的交易对时，直接忽略', () async {
      await boot(favorites: ['aapl_usdt', 'gone_usdt']);

      expect(symbols(), ['aapl_usdt']);
    });
  });

  group('行情推送合并', () {
    test('按归一后的交易对匹配，写入最新价、涨跌幅和成交额', () async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt']);

      // 推送里的交易对写法不同（大写、短横线），仍要匹配到 aapl_usdt。
      controller.didReceiveTickersData(
          [_tick('AAPL-USDT', '101.5', '0.0123', '999')]);

      final aapl =
          controller.listData.firstWhere((e) => e.symbol == 'aapl_usdt');
      final tsla =
          controller.listData.firstWhere((e) => e.symbol == 'tsla_usdt');
      expect(aapl.realClose, '101.5');
      expect(aapl.realCr, '0.0123');
      expect(aapl.vol, '999');
      // 没有推送的交易对保持不变。
      expect(tsla.realClose, isNull);
      expect(updates, 1);
    });

    test('有开盘价时，涨跌幅用开盘价重算而不是 24h 涨跌幅', () async {
      catalog.opens = {'aapl_usdt': '100'};
      await boot(favorites: ['aapl_usdt']);

      controller.didReceiveTickersData([_tick('aapl_usdt', '110', '0.5', '1')]);

      // (110 - 100) / 100 = 0.1，而不是推送里的 24h 涨跌幅 0.5。
      expect(controller.listData.single.realCr, '0.1');
    });

    test('推送里没有自选里的交易对：不刷新界面', () async {
      await boot(favorites: ['aapl_usdt']);

      controller.didReceiveTickersData([_tick('nvda_usdt', '1', '0.1', '1')]);

      expect(updates, 0);
      expect(controller.listData.single.realClose, isNull);
    });

    test('空推送：不刷新界面', () async {
      await boot(favorites: ['aapl_usdt']);

      controller.didReceiveTickersData(const []);

      expect(updates, 0);
    });

    test('推荐空态下的推送被忽略：推荐卡片不随行情刷新', () async {
      await boot();
      expect(controller.isOptionalEmpty, isTrue);

      controller
          .didReceiveTickersData([_tick('aapl_usdt', '101', '0.01', '1')]);

      expect(updates, 0);
      expect(controller.listData.first.realClose, isNull);
    });

    test('已选排序时，推送后按新行情重新排序', () async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt']);
      controller.sortList(MSXQuotaSortTypeEnum.crDown);
      updates = 0;

      controller.didReceiveTickersData([
        _tick('aapl_usdt', '10', '0.01', '1'),
        _tick('tsla_usdt', '10', '0.05', '1'),
      ]);

      // 涨幅高的 tsla 排到最前。
      expect(symbols(), ['tsla_usdt', 'aapl_usdt']);
      expect(updates, 1);
    });

    test('没有选排序时，推送不改变收藏顺序', () async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt']);

      controller.didReceiveTickersData([
        _tick('aapl_usdt', '10', '0.01', '1'),
        _tick('tsla_usdt', '10', '0.05', '1'),
      ]);

      expect(symbols(), ['aapl_usdt', 'tsla_usdt']);
    });
  });

  group('排序', () {
    Future<void> bootWithQuotes() async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt', 'msft_usdt']);
      controller.didReceiveTickersData([
        _tick('aapl_usdt', '30', '0.02', '500'),
        _tick('tsla_usdt', '10', '0.09', '900'),
        _tick('msft_usdt', '20', '-0.03', '100'),
      ]);
      updates = 0;
    }

    test('按最新价、涨跌幅、成交额、名称各自升降序', () async {
      await bootWithQuotes();

      controller.sortList(MSXQuotaSortTypeEnum.lastUp);
      expect(symbols(), ['tsla_usdt', 'msft_usdt', 'aapl_usdt']);
      controller.sortList(MSXQuotaSortTypeEnum.lastDown);
      expect(symbols(), ['aapl_usdt', 'msft_usdt', 'tsla_usdt']);

      controller.sortList(MSXQuotaSortTypeEnum.crDown);
      expect(symbols(), ['tsla_usdt', 'aapl_usdt', 'msft_usdt']);
      controller.sortList(MSXQuotaSortTypeEnum.crUp);
      expect(symbols(), ['msft_usdt', 'aapl_usdt', 'tsla_usdt']);

      controller.sortList(MSXQuotaSortTypeEnum.volDown);
      expect(symbols(), ['tsla_usdt', 'aapl_usdt', 'msft_usdt']);
      controller.sortList(MSXQuotaSortTypeEnum.volUp);
      expect(symbols(), ['msft_usdt', 'aapl_usdt', 'tsla_usdt']);

      controller.sortList(MSXQuotaSortTypeEnum.nameUp);
      expect(symbols(), ['aapl_usdt', 'msft_usdt', 'tsla_usdt']);
      controller.sortList(MSXQuotaSortTypeEnum.nameDown);
      expect(symbols(), ['tsla_usdt', 'msft_usdt', 'aapl_usdt']);
      expect(updates, 8);
    });

    test('排序类型会记住，下次刷新沿用同一排序', () async {
      await bootWithQuotes();
      controller.sortList(MSXQuotaSortTypeEnum.nameDown);

      // 收藏顺序变化后重新拉取，列表仍按名称倒序，而不是回到收藏顺序。
      stars.favorites = ['msft_usdt', 'aapl_usdt', 'tsla_usdt'];
      await controller.refreshData();

      expect(controller.sortType, MSXQuotaSortTypeEnum.nameDown);
      expect(symbols(), ['tsla_usdt', 'msft_usdt', 'aapl_usdt']);
    });

    test('推荐空态下排序只记录类型，不改列表也不刷新界面', () async {
      await boot();
      final before = symbols();

      controller.sortList(MSXQuotaSortTypeEnum.nameDown);

      expect(controller.sortType, MSXQuotaSortTypeEnum.nameDown);
      expect(symbols(), before);
      expect(updates, 0);
    });
  });

  group('收藏操作', () {
    test('推荐空态一键添加：提交预选的全部交易对，并发出收藏事件', () async {
      await boot();
      final events = <MSXCollectEvent>[];
      final sub = eventBus.on<MSXCollectEvent>().listen(events.add);
      addTearDown(sub.cancel);

      await controller.addSelected();
      await _flush();

      expect(stars.replacedWith, ['aapl_usdt', 'tsla_usdt']);
      expect(
        events.map((e) => e.page),
        contains(MSXRwaSpotStarRepository.eventPage),
      );
      // 收藏事件触发刷新后，列表变成已收藏状态。
      expect(controller.isOptionalEmpty, isFalse);
    });

    test('推荐空态取消勾选后只提交剩下的', () async {
      await boot();
      controller.addToOptionalSymbolList.remove('tsla_usdt');

      await controller.addSelected();

      expect(stars.replacedWith, ['aapl_usdt']);
    });

    test('一个都没选时不提交，也不发事件', () async {
      await boot();
      controller.addToOptionalSymbolList.clear();
      final events = <MSXCollectEvent>[];
      final sub = eventBus.on<MSXCollectEvent>().listen(events.add);
      addTearDown(sub.cancel);

      await controller.addSelected();
      await _flush();

      expect(stars.replacedWith, isNull);
      expect(events, isEmpty);
    });

    test('取消收藏：提交后发事件，列表里该项消失', () async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt']);

      await controller.remove('aapl_usdt');
      await _flush();

      expect(stars.removed, ['aapl_usdt']);
      expect(symbols(), ['tsla_usdt']);
    });

    test('取消收藏失败：异常继续抛出，列表保持不变', () async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt']);
      stars.failRemove = true;

      await expectLater(controller.remove('aapl_usdt'), throwsStateError);

      expect(symbols(), ['aapl_usdt', 'tsla_usdt']);
    });

    test('置顶：提交后复位排序为默认，避免置顶被排序抵消', () async {
      await boot(favorites: ['aapl_usdt', 'tsla_usdt']);
      controller.sortList(MSXQuotaSortTypeEnum.nameDown);

      await controller.top('tsla_usdt');

      expect(stars.topped, ['tsla_usdt']);
      expect(controller.sortType, MSXQuotaSortTypeEnum.none);
    });
  });

  group('事件触发刷新', () {
    test('收藏事件只响应本市场：其它页面的收藏事件不触发刷新', () async {
      await boot(favorites: ['aapl_usdt']);
      final before = catalog.calls;

      eventBus.fire(MSXCollectEvent(page: 'someOtherPage'));
      await _flush();

      expect(catalog.calls, before);
    });

    test('本市场的收藏事件触发刷新', () async {
      await boot(favorites: ['aapl_usdt']);
      final before = catalog.calls;
      stars.favorites = ['tsla_usdt'];

      eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
      await _flush();

      expect(catalog.calls, before + 1);
      expect(symbols(), ['tsla_usdt']);
    });

    test('登录状态变化触发刷新：登录和退出登录都会重新读取收藏', () async {
      await boot(favorites: ['aapl_usdt']);
      final before = catalog.calls;

      // 登录后收藏换成账号下的数据。
      stars.favorites = ['tsla_usdt'];
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await _flush();
      expect(catalog.calls, before + 1);
      expect(symbols(), ['tsla_usdt']);

      // 退出登录后回到本地收藏（这里模拟为空，应回到推荐空态）。
      stars.favorites = [];
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await _flush();
      expect(catalog.calls, before + 2);
      expect(controller.isOptionalEmpty, isTrue);
    });

    test('控制器销毁后不再响应收藏和登录事件', () async {
      await boot(favorites: ['aapl_usdt']);
      controller.onClose();
      final before = catalog.calls;

      eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await _flush();

      expect(catalog.calls, before);
    });
  });

  group('行情订阅开关', () {
    test('开始订阅只订一次，重复调用不会重复订阅', () async {
      await boot(favorites: ['aapl_usdt']);

      // 同一帧连调：靠请求序号只执行最后一次。
      controller.startWsFollow();
      controller.startWsFollow();
      await _flush();
      expect(tickers.starts, 1);

      // 已订阅后分开再调：靠「已订阅」标记去重，不能再订一次。
      controller.startWsFollow();
      await _flush();
      controller.startWsFollow();
      await _flush();
      expect(tickers.starts, 1);
    });

    test('停止订阅：已订阅才会取消，没订阅时不取消', () async {
      await boot(favorites: ['aapl_usdt']);

      controller.stopWsFollow();
      await _flush();
      expect(tickers.stops, 0);

      controller.startWsFollow();
      await _flush();
      controller.stopWsFollow();
      await _flush();
      expect(tickers.starts, 1);
      expect(tickers.stops, 1);
    });

    test('快速开关：以最后一次为准，中间状态被丢弃', () async {
      await boot(favorites: ['aapl_usdt']);

      // 同一帧内连续开、关、开：只有最后一次生效，最终处于订阅状态。
      controller.startWsFollow();
      controller.stopWsFollow();
      controller.startWsFollow();
      await _flush();

      expect(tickers.starts, 1);
      expect(tickers.stops, 0);
    });

    test('订阅失败不抛出，也不会误记为已订阅', () async {
      await boot(favorites: ['aapl_usdt']);
      tickers.failStart = true;

      controller.startWsFollow();
      await _flush();
      expect(tickers.starts, 0);

      // 恢复后可以重新订阅成功。
      tickers.failStart = false;
      controller.startWsFollow();
      await _flush();
      expect(tickers.starts, 1);
    });

    test('销毁时取消已有订阅', () async {
      await boot(favorites: ['aapl_usdt']);
      controller.startWsFollow();
      await _flush();

      controller.onClose();
      await _flush();

      expect(tickers.stops, 1);
    });
  });
}
