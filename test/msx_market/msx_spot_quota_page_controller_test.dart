import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_shared_spot_tickers_map.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_repository/msx_spot_plate_repository.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// 加密货币现货行情页控制器。基础 Tab、板块和订阅都用假实现，不访问网络。

class _Quota extends MSXQuotaRepo {
  String unit = 'USD';
  bool failUnit = false;
  bool? sawPopup;

  @override
  Future<String> obtainConvertCoinUnit() async {
    if (failUnit) {
      throw StateError('unit');
    }
    return unit;
  }

  @override
  List<MSXQuotaItemModel> obtainQuotaTabList(
    BuildContext context, {
    required MSXBizType bizType,
    bool isPopup = false,
  }) {
    sawPopup = isPopup;
    return [
      MSXQuotaItemModel(name: '全部', id: MSXQuotaItemIdEnum.all.value),
    ];
  }
}

class _Plates extends MSXSpotPlateRepository {
  List<CexSpotPlate> plates = const [];
  bool fail = false;

  @override
  Future<List<CexSpotPlate>> getSpotPlateList(
      {bool forceRefresh = false}) async {
    if (fail) {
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

CexSpotPlate _plate({
  required int id,
  required String plate,
  required String plateCode,
  List<CexSpotPlate>? subPlates,
}) {
  return CexSpotPlate(
    id: id,
    parentId: 0,
    level: subPlates == null ? 2 : 1,
    plate: plate,
    plateCode: plateCode,
    subPlates: subPlates,
  );
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late MSXEventBus previousBus;
  late _Quota quota;
  late _Plates plates;
  late _Tickers tickers;
  late MSXSpotQuotaPageController controller;

  setUp(() {
    Get.testMode = true;
    previousBus = eventBus;
    eventBus = MSXEventBus();
    quota = _Quota();
    plates = _Plates();
    tickers = _Tickers();
    controller = MSXSpotQuotaPageController(
      quotaRepository: quota,
      plateRepository: plates,
      tickersRepository: tickers,
    );
    controller.onInit();
    controller.onReady();
  });

  tearDown(() {
    if (!controller.isClosed) {
      controller.onClose();
    }
    eventBus = previousBus;
    Get.reset();
  });

  Map<String, MSXTickerModel> cache() {
    return Get.find<MSXSharedSpotTickersMap>().tickersDataMapShared;
  }

  Future<BuildContext> contextOf(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SizedBox(key: Key('spot-quota-context'))),
    );
    return tester.element(find.byKey(const Key('spot-quota-context')));
  }

  group('交易对归一化', () {
    test('横线和大小写收成同一 key，空推送和合约推送不入库', () {
      controller.didReceiveTickersData(const []);
      controller.didReceiveFuturesTickersData(
        [MSXTickerModel(symbol: 'btc-usdt', close: '1')],
        MSXKlineMarketType.uType,
      );
      expect(cache(), isEmpty);

      controller.didReceiveTickersData([
        MSXTickerModel(symbol: null, close: '9'),
        MSXTickerModel(symbol: 'BTC-USDT', close: '10'),
        MSXTickerModel(symbol: 'ETH-USDT', close: '20'),
      ]);
      controller.didReceiveTickersData([
        MSXTickerModel(symbol: 'btc_usdt', close: '11'),
      ]);

      expect(cache().keys, ['btc_usdt', 'eth_usdt']);
      expect(cache()['btc_usdt']?.close, '11');
      expect(cache()['eth_usdt']?.close, '20');
    });
  });

  group('板块加载', () {
    testWidgets('基础 Tab 后面接板块，最新上线使用固定 id，并保留子板块', (tester) async {
      plates.plates = [
        _plate(id: 8, plate: '最新', plateCode: 'new_list'),
        _plate(
          id: 3,
          plate: '热门',
          plateCode: 'hot',
          subPlates: [_plate(id: 31, plate: '主流', plateCode: 'main')],
        ),
      ];

      await controller.loadInitialData(await contextOf(tester));

      expect(controller.isInitialDataLoaded.value, isTrue);
      expect(quota.sawPopup, isFalse);
      expect(controller.convertCoinUnit.value, 'USD');
      expect(controller.tabs.map((tab) => tab.name), ['全部', '最新', '热门']);
      expect(controller.tabs[1].id, MSXQuotaItemIdEnum.newest.value);
      expect(controller.tabs[2].subplates?.map((tab) => tab.name), ['主流']);
      await tester.pump(const Duration(milliseconds: 350));
    });

    testWidgets('弹层会把 isPopup 传给基础 Tab，板块失败仍保留基础 Tab', (tester) async {
      final popup = MSXSpotQuotaPageController(
        isPopup: true,
        quotaRepository: quota,
        plateRepository: plates,
        tickersRepository: _Tickers(),
      );
      popup.onInit();
      popup.onReady();
      plates.fail = true;
      quota.failUnit = true;

      await popup.loadInitialData(await contextOf(tester));

      expect(quota.sawPopup, isTrue);
      expect(popup.tabs.map((tab) => tab.name), ['全部']);
      expect(popup.convertCoinUnit.value, isEmpty);
      popup.onClose();
      await tester.pump(const Duration(milliseconds: 350));
    });

    testWidgets('加载完成 300 毫秒后才订阅，页面删除后不再订阅', (tester) async {
      final context = await contextOf(tester);
      await tester.runAsync(() async {
        await controller.loadInitialData(context);
        expect(tickers.starts, 0);
        await Future<void>.delayed(const Duration(milliseconds: 350));
        expect(tickers.starts, 1);
        expect(controller.isWsSubscribed.value, isTrue);

        final closedTickers = _Tickers();
        final closed = Get.put(
          MSXSpotQuotaPageController(
            quotaRepository: quota,
            plateRepository: plates,
            tickersRepository: closedTickers,
          ),
          tag: 'closed-spot-quota',
        );
        closed.onReady();
        await closed.loadInitialData(context);
        Get.delete<MSXSpotQuotaPageController>(tag: 'closed-spot-quota');
        await Future<void>.delayed(const Duration(milliseconds: 350));
        expect(closed.isClosed, isTrue);
        expect(closedTickers.starts, 0);
      });
    });
  });

  group('法币和订阅', () {
    test('法币事件更新单位，失败或关闭后保持原值', () async {
      quota.unit = 'CNY';
      eventBus.fire(MSXCurrencyEvent());
      await _flush();
      expect(controller.convertCoinUnit.value, 'CNY');

      quota.failUnit = true;
      eventBus.fire(MSXCurrencyEvent());
      await _flush();
      expect(controller.convertCoinUnit.value, 'CNY');

      controller.onClose();
      quota.failUnit = false;
      quota.unit = 'EUR';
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
