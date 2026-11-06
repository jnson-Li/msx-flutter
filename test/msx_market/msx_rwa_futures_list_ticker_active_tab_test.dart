import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_controller/msx_rwa_futures_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

class _Repository extends MSXRwaFuturesQuotaRepository {
  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    return [
      MSXFuturesQuotaListBean(
        symbol: 'aapl_usdt',
        deliveryDate: 0,
        labels: const [],
      ),
    ];
  }

  @override
  String? convertQuote(String quote, String amount) => null;
}

class _Stars extends MSXRwaFuturesStarRepository {
  _Stars() : super(isLoggedIn: () => false);

  @override
  Future<List<String>> symbols() async => [];
}

MSXTickerModel _ticker(String close) => MSXTickerModel()
  ..symbol = 'aapl_usdt'
  ..close = close
  ..changeRate = '0.01';

void main() {
  const pageTag = 'rwa_futures_active_tab_test';
  late MSXRwaFuturesQuotaPageController page;
  late MSXRwaFuturesQuotaListController first;
  late MSXRwaFuturesQuotaListController second;
  var firstRebuilds = 0;
  var secondRebuilds = 0;

  setUp(() async {
    Get.testMode = true;
    firstRebuilds = 0;
    secondRebuilds = 0;
    page = Get.put(MSXRwaFuturesQuotaPageController(), tag: pageTag);
    MSXRwaFuturesQuotaListController build(int index) =>
        MSXRwaFuturesQuotaListController(
          tabBean: MSXQuotaItemModel(name: 'tab$index', id: 'plate$index'),
          index: index,
          pageTag: pageTag,
          repository: _Repository(),
          starRepository: _Stars(),
        );
    first = Get.put(build(0), tag: 'first');
    second = Get.put(build(1), tag: 'second');
    // 等首次加载完成，再开始统计推送引起的重建次数。
    await Future<void>.delayed(const Duration(milliseconds: 20));
    first.addListenerId(
        MSXRwaFuturesQuotaListController.listUpdate, () => firstRebuilds++);
    second.addListenerId(
        MSXRwaFuturesQuotaListController.listUpdate, () => secondRebuilds++);
  });

  tearDown(() {
    Get.reset();
  });

  test('行情推送只更新并重建当前可见板块', () async {
    page.currentTabIndex.value = 0;
    page.tickers['aapl_usdt'] = _ticker('101');
    page.tickers.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(firstRebuilds, greaterThan(0));
    expect(first.listData.single.realClose, '101');
    expect(secondRebuilds, 0);
    expect(second.listData.single.realClose, isNull);
  });

  test('切到其他板块时补写最新价格并重建一次', () async {
    page.currentTabIndex.value = 0;
    page.tickers['aapl_usdt'] = _ticker('102');
    page.tickers.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(secondRebuilds, 0);

    page.currentTabIndex.value = 1;
    await Future<void>.delayed(Duration.zero);

    expect(secondRebuilds, 1);
    expect(second.listData.single.realClose, '102');
  });

  test('板块关闭后不再响应推送和切换', () async {
    Get.delete<MSXRwaFuturesQuotaListController>(tag: 'second', force: true);
    page.currentTabIndex.value = 1;
    page.tickers['aapl_usdt'] = _ticker('103');
    page.tickers.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(secondRebuilds, 0);
  });
}
