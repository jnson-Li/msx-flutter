import 'package:dartx/dartx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 合约最新上线过滤。目录和服务器时间都用假实现，不访问网络。

const int _serverTime = 1700000000000;
const int _day = 24 * 60 * 60 * 1000;

MSXFuturesQuotaListBean _row(String symbol, int? onboardDate) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    onboardDate: onboardDate,
    deliveryDate: 0,
    labels: const [],
  );
}

class _Repo extends MSXFuturesQuotaRepo {
  List<MSXFuturesQuotaListBean> rows = const [];
  bool failLoad = false;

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
    if (failLoad) {
      throw StateError('load');
    }
    return Pair(
      false,
      [
        for (final row in rows) _row(row.symbol ?? '', row.onboardDate),
      ],
    );
  }

  @override
  Future<List<MSXFuturesQuotaListBean>> obtainTabSymbolTickers({
    required List<MSXFuturesQuotaListBean> tabList,
    required String typeApi,
    required bool isOptional,
    bool refresh = false,
  }) async {
    return [
      for (final item in tabList)
        _row(item.symbol ?? '', item.onboardDate)..close = '9',
    ];
  }
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late MSXEventBus previousBus;
  late _Repo repo;
  late MSXFutureQuotaListController controller;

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

  Future<void> boot(Future<int?> Function() serverTime) async {
    controller = MSXFutureQuotaListController(
      tabBean: MSXQuotaItemModel(
        name: '最新',
        id: MSXQuotaItemIdEnum.newest.value,
      ),
      index: 0,
      quotaRepository: repo,
      newestServerTime: serverTime,
    );
    controller.onInit();
    await _flush();
  }

  List<String?> symbols() => controller.listData.map((e) => e.symbol).toList();

  test('30 天边界和当前时刻保留，更早或未来的上线时间剔除，空上线时间留在最后', () async {
    const boundary = _serverTime - 30 * _day;
    repo.rows = [
      _row('old', boundary - 1),
      _row('edge', boundary),
      _row('now', _serverTime),
      _row('future', _serverTime + 1),
      _row('unknown', null),
    ];

    await boot(() async => _serverTime);

    expect(symbols(), ['now', 'edge', 'unknown']);
    expect(controller.listData.every((item) => item.close == '9'), isTrue);
    expect(controller.upcomingListData, isEmpty);
    expect(controller.loadFailed, isFalse);
  });

  test('服务器时间返回空时按本机时间过滤', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    repo.rows = [
      _row('recent', now - _day),
      _row('old', now - 31 * _day),
      _row('future', now + _day),
    ];

    await boot(() async => null);

    expect(symbols(), ['recent']);
  });

  test('服务器时间获取失败且没有旧列表时进入失败态', () async {
    repo.rows = [_row('recent', _serverTime)];

    await boot(() async => throw StateError('time'));

    expect(controller.loadFailed, isTrue);
    expect(controller.listData, isEmpty);
    expect(controller.isLoading.value, isFalse);
  });
}
