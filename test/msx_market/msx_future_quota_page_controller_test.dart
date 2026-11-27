import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_shared_future_tickers_map.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';

/// 加密货币合约行情页控制器。板块、折合单位和订阅都用假实现，不访问网络。

class _Repo extends MSXFuturesQuotaRepo {
  String unit = 'USD';
  bool failUnit = false;
  bool failPlates = false;
  List<CexFuturesPlate> plates = const [];
  String? requestedType;
  int unitCalls = 0;

  @override
  Future<String> obtainConvertCoinUnit() async {
    unitCalls++;
    if (failUnit) {
      throw StateError('unit');
    }
    return unit;
  }

  @override
  Future<List<CexFuturesPlate>?> obtainPlateListV2({
    required String typeApi,
  }) async {
    requestedType = typeApi;
    if (failPlates) {
      throw StateError('plates');
    }
    return plates;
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

CexFuturesPlate _plate({
  required int id,
  required String plate,
  required String plateCode,
  List<CexFuturesPlate>? subPlates,
}) {
  return CexFuturesPlate(
    id: id,
    parentId: 0,
    level: subPlates == null ? 2 : 1,
    plate: plate,
    plateCode: plateCode,
    subPlates: subPlates,
  );
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 10));

/// 全量测试时 isolate 繁忙，300 毫秒的 `Future.delayed` 可能晚于固定 350 毫秒才触发。
/// 轮询到条件成立或超时，避免把调度抖动当成没有订阅。
Future<void> _waitUntil(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  late MSXEventBus previousBus;
  late _Repo repo;
  late _Tickers tickers;
  late MSXFutureQuotaPageController controller;

  setUp(() {
    Get.testMode = true;
    previousBus = eventBus;
    eventBus = MSXEventBus();
    repo = _Repo();
    tickers = _Tickers();
    controller = MSXFutureQuotaPageController(
      apiRepo: repo,
      tickersRepository: tickers,
    );
    controller.onInit();
  });

  tearDown(() {
    if (!controller.isClosed) {
      controller.onClose();
    }
    eventBus = previousBus;
    Get.reset();
  });

  Future<BuildContext> contextOf(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SizedBox(key: Key('future-quota-context'))),
    );
    return tester.element(find.byKey(const Key('future-quota-context')));
  }

  group('板块加载', () {
    testWidgets('全部放在接口板块前面，并保留子板块', (tester) async {
      repo.plates = [
        _plate(
          id: 1,
          plate: 'U本位',
          plateCode: 'U_BASED',
          subPlates: [
            _plate(id: 11, plate: '热门', plateCode: 'HOT'),
          ],
        ),
      ];

      await controller.loadInitialData(await contextOf(tester));

      expect(controller.isInitialDataLoaded, isTrue);
      expect(repo.requestedType, controller.apiType);
      expect(controller.convertCoinUnit.value, 'USD');
      expect(
        controller.tabs.map((tab) => tab.name ?? tab.id),
        [MSXQuotaItemIdEnum.all.value, 'U本位'],
      );
      expect(controller.tabs[1].subplates?.map((tab) => tab.name), ['热门']);
      await tester.pump(const Duration(milliseconds: 350));
    });

    testWidgets('板块失败仍保留全部，折合单位失败不影响板块', (tester) async {
      repo.failPlates = true;
      repo.failUnit = true;
      final context = await contextOf(tester);

      await controller.loadInitialData(context);

      expect(controller.isInitialDataLoaded, isTrue);
      expect(controller.tabs, hasLength(1));
      expect(controller.tabs.single.id, MSXQuotaItemIdEnum.all.value);
      expect(controller.convertCoinUnit.value, isEmpty);
      await tester.pump(const Duration(milliseconds: 350));
    });

    testWidgets('加载完成 300 毫秒后才订阅，关闭后不再订阅', (tester) async {
      final context = await contextOf(tester);
      // 延时订阅走真实时钟。测试绑定的假时钟推不完这条 Future.delayed。
      await tester.runAsync(() async {
        await controller.loadInitialData(context);
        expect(tickers.starts, 0);
        await _waitUntil(() => tickers.starts == 1);
        expect(tickers.starts, 1);
        expect(controller.isWsSubscribed.value, isTrue);

        final closedTickers = _Tickers();
        // 页面销毁走 Get.delete，才会把 isClosed 置上，延时订阅才会停掉。
        final closed = Get.put(
          MSXFutureQuotaPageController(
            apiRepo: repo,
            tickersRepository: closedTickers,
          ),
          tag: 'closed-future-quota',
        );
        await closed.loadInitialData(context);
        Get.delete<MSXFutureQuotaPageController>(tag: 'closed-future-quota');
        // 盖过延时窗口后再确认：关闭后的定时器即使晚触发，也不能开始订阅。
        await Future<void>.delayed(const Duration(seconds: 2));
        expect(closed.isClosed, isTrue);
        expect(closedTickers.starts, 0);
      });
    });
  });

  group('行情合并和订阅', () {
    Map<String, MSXTickerModel> cache() {
      return Get.find<MSXSharedFutureTickersMap>().tickersDataMapShared;
    }

    test('空推送、非 U 本位和空 symbol 不入库，后续推送按 symbol 合并', () {
      controller
          .didReceiveFuturesTickersData(const [], MSXKlineMarketType.uType);
      controller.didReceiveFuturesTickersData(
        [MSXTickerModel(symbol: 'btc_usdt', close: '1')],
        MSXKlineMarketType.cType,
      );
      controller.didReceiveFuturesTickersData(
        [
          MSXTickerModel(symbol: null, close: '9'),
          MSXTickerModel(symbol: 'btc_usdt', close: '10'),
        ],
        MSXKlineMarketType.uType,
      );
      controller.didReceiveFuturesTickersData(
        [MSXTickerModel(symbol: 'eth_usdt', close: '20')],
        MSXKlineMarketType.uType,
      );
      controller.didReceiveFuturesTickersData(
        [MSXTickerModel(symbol: 'btc_usdt', close: '11')],
        MSXKlineMarketType.uType,
      );

      expect(cache().keys, containsAll(['btc_usdt', 'eth_usdt']));
      expect(cache()['btc_usdt']?.close, '11');
      expect(cache()['eth_usdt']?.close, '20');
    });

    test('法币事件更新折合单位，失败或关闭后保持原值', () async {
      repo.unit = 'CNY';
      eventBus.fire(MSXCurrencyEvent());
      await _flush();
      expect(controller.convertCoinUnit.value, 'CNY');

      repo.failUnit = true;
      eventBus.fire(MSXCurrencyEvent());
      await _flush();
      expect(controller.convertCoinUnit.value, 'CNY');

      controller.onClose();
      repo.failUnit = false;
      repo.unit = 'EUR';
      eventBus.fire(MSXCurrencyEvent());
      await _flush();
      expect(controller.convertCoinUnit.value, 'CNY');
    });

    test('连续切换订阅时只保留最后一次，关闭时取消已有订阅', () async {
      final pending = controller.requestWsFollow(true);
      controller.requestWsFollow(false);
      await controller.requestWsFollow(true);
      await pending;
      expect(tickers.starts, 1);
      expect(tickers.stops, 0);
      expect(controller.isWsSubscribed.value, isTrue);

      controller.onClose();
      await _flush();
      expect(tickers.stops, 1);
      expect(controller.isWsSubscribed.value, isFalse);
    });
  });
}
