import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

class _MemoryStore implements MSXRwaDirectoryStorage {
  final values = <String, String>{};

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) => values[key] = value;

  @override
  void remove(String key) => values.remove(key);
}

/// 避免时区控制器在测试里读取未初始化的 MMKV。
class _Zone extends MSXTimeZoneSettingController {
  @override
  Future<void> initTimezone() async {}
}

MSXSpotMarketConfig _market(String base) => MSXSpotMarketConfig(
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );

/// 其余四路立刻返回，目录走本地快照加可控的后台校验。
class _Source extends MSXRwaSpotHttpMarketSource {
  _Source(MSXSpotMarketConfigRepository directory)
      : super(configRepository: directory);

  @override
  Future<List<CexSpotPlate>> fetchPlates() async => [];

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async => [];

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async => [];

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async => {};
}

void main() {
  const pageTag = 'rwa_spot_directory_changed_test';

  setUp(() {
    Get.testMode = true;
    Get.put<MSXTimeZoneSettingController>(_Zone());
  });

  tearDown(Get.reset);

  test('后台校验发现目录变化后，页面控制器通知各板块列表重读', () async {
    final storage = _MemoryStore();
    final store = MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en');
    store.save(MSXSpotMarketConfigVersion(
      version: 'v1',
      symbols: [_market('aapl')],
    ));
    final check = Completer<MSXSpotMarketConfigVersion>();
    final directory = MSXSpotMarketConfigRepository.rwa(
      loader: (_) => check.future,
      store: store,
    );
    final repository = MSXRwaSpotQuotaRepository(source: _Source(directory));
    final page = Get.put(
      MSXRwaSpotQuotaPageController(repository: repository),
      tag: pageTag,
    );
    // 先让首屏用本地目录放出快照。
    await repository.load();
    final before = page.marketRevision.value;

    // 版本一致：不应触发重读。
    // 版本变化：触发一次重读。
    check.complete(MSXSpotMarketConfigVersion(
      version: 'v2',
      symbols: [_market('nvda')],
    ));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(page.marketRevision.value, before + 1);
  });

  test('控制器销毁后不再响应目录变化，避免泄漏监听', () async {
    final storage = _MemoryStore();
    final store = MSXRwaDirectoryStore(storage: storage, scope: () => 'h|en');
    store.save(MSXSpotMarketConfigVersion(
      version: 'v1',
      symbols: [_market('aapl')],
    ));
    final check = Completer<MSXSpotMarketConfigVersion>();
    final directory = MSXSpotMarketConfigRepository.rwa(
      loader: (_) => check.future,
      store: store,
    );
    final repository = MSXRwaSpotQuotaRepository(source: _Source(directory));
    final page = Get.put(
      MSXRwaSpotQuotaPageController(repository: repository),
      tag: pageTag,
    );
    await repository.load();
    final before = page.marketRevision.value;

    Get.delete<MSXRwaSpotQuotaPageController>(tag: pageTag);
    check.complete(MSXSpotMarketConfigVersion(
      version: 'v2',
      symbols: [_market('nvda')],
    ));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(page.marketRevision.value, before);
  });
}
