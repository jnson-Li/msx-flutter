import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

class _Repository extends MSXRwaSpotQuotaRepository {
  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    return [MSXSpotQuotaListModel()..symbol = 'aapl_usdt'];
  }

  @override
  String? convertQuote(String quote, String amount) => null;
}

/// 避免时区控制器在测试里读取未初始化的 MMKV。
class _Zone extends MSXTimeZoneSettingController {
  @override
  Future<void> initTimezone() async {}
}

class _Stars extends MSXRwaSpotStarRepository {
  _Stars() : super(isLoggedIn: () => false);

  @override
  Future<List<String>> symbols() async => [];
}

MSXTickerModel _ticker(String close) => MSXTickerModel()
  ..symbol = 'aapl_usdt'
  ..close = close
  ..changeRate = '0.01';

void main() {
  const pageTag = 'rwa_spot_active_tab_test';
  late MSXRwaSpotQuotaPageController page;
  late MSXRwaSpotQuotaListController first;
  late MSXRwaSpotQuotaListController second;
  var firstRebuilds = 0;
  var secondRebuilds = 0;

  setUp(() async {
    Get.testMode = true;
    firstRebuilds = 0;
    secondRebuilds = 0;
    Get.put<MSXTimeZoneSettingController>(_Zone());
    page = Get.put(MSXRwaSpotQuotaPageController(), tag: pageTag);
    MSXRwaSpotQuotaListController build(int index) =>
        MSXRwaSpotQuotaListController(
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
        MSXRwaSpotQuotaListController.listUpdate, () => firstRebuilds++);
    second.addListenerId(
        MSXRwaSpotQuotaListController.listUpdate, () => secondRebuilds++);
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
    expect(secondRebuilds, 0);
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
}
