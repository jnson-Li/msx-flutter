import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';

void main() {
  const rwa = MSXKlineMarketType.rwaFutures;
  const ordinary = MSXKlineMarketType.uType;

  test('RWA inserts its segment after each business and shares the U gateway',
      () {
    expect(rwa.futuresTypeApi(), 'future-u');
    for (final business in ['user', 'trade', 'market', 'ct']) {
      expect(rwa.futuresApiPath(business), '/ex/future-u/$business/rwa');
      expect(msxFuturesApiPathForMarketKey(rwa.futuresMarketKey(), business),
          rwa.futuresApiPath(business));
    }
    expect('${rwa.futuresApiPath('user')}/account/info',
        '/ex/future-u/user/rwa/account/info');
    expect('${rwa.futuresApiPath('market')}/public/symbol/list',
        '/ex/future-u/market/rwa/public/symbol/list');
  });

  test('RWA leverage bracket requests retain the asset discriminator', () {
    expect(futuresLeverageBracketParams(rwa), {'assetType': 'rwa'});
    expect(futuresLeverageBracketParams(rwa, symbol: 'spcxusdt'), {
      'symbol': 'spcxusdt',
      'assetType': 'rwa',
    });
    expect(futuresLeverageBracketParams(ordinary, symbol: 'btcusdt'), {
      'symbol': 'btcusdt',
    });
  });

  test('ordinary, coin and demo paths retain their existing routes', () {
    const gateways = {
      ordinary: 'future-u',
      MSXKlineMarketType.cType: 'future-c',
      MSXKlineMarketType.simUType: 'fapp-mock/future-u',
      MSXKlineMarketType.simCType: 'fapp-mock/future-c',
    };
    for (final entry in gateways.entries) {
      for (final business in ['user', 'trade', 'market']) {
        expect(
            entry.key.futuresApiPath(business), '/ex/${entry.value}/$business');
      }
    }
  });

  test('shared gateway does not merge configuration or navigation identity',
      () {
    expect(rwa.futuresMarketKey(), isNot(ordinary.futuresMarketKey()));
    expect(MSXFuturesMarketDataRepository.marketForApi(rwa.futuresMarketKey()),
        rwa);
    expect(
        MSXFuturesMarketDataRepository.marketForApi(
            ordinary.futuresMarketKey()),
        ordinary);
    expect(msxFuturesTabEventMatches(rwa, rwa.futuresMarketKey()), isTrue);
    expect(
        msxFuturesTabEventMatches(ordinary, rwa.futuresMarketKey()), isFalse);
    expect(
        MSXKlineMarketType.isUFuturesApiType(rwa.futuresMarketKey()), isTrue);
  });

  test('RWA and ordinary ticker caches stay separate after gateway migration',
      () {
    // 缓存模型会读取时区并订阅网络状态；使用内存时区和空事件通道隔离原生插件。
    TestWidgetsFlutterBinding.ensureInitialized();
    const connectivity =
        MethodChannel('dev.fluttercommunity.plus/connectivity_status');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivity, (_) async => null);
    Get.put<MSXTimeZoneSettingController>(_MemoryTimeZone());
    addTearDown(() async {
      await Get.delete<MSXTimeZoneSettingController>(force: true);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(connectivity, null);
    });
    // 行情写入同步生效，随后立即读取，验证普通合约与 RWA 的同名币对仍相互隔离。
    const symbol = 'migration_test_usdt';
    MSXFuturesTickersCacheManager.tickersUpdate(type: ordinary, data: [
      MSXFuturesTicker.fromJson({'s': symbol, 'c': '10'}, applyOpenPrice: false)
    ]);
    MSXFuturesTickersCacheManager.tickersUpdate(type: rwa, data: [
      MSXFuturesTicker.fromJson({'s': symbol, 'c': '20'}, applyOpenPrice: false)
    ]);
    final cache = MSXFuturesTickersCacheManager();
    expect(
        cache
            .getTickerFromCache(symbol: symbol, typeApi: rwa.futuresMarketKey())
            ?.close,
        '20');
    expect(
        cache
            .getTickerFromCache(
                symbol: symbol, typeApi: ordinary.futuresMarketKey())
            ?.close,
        '10');
  });
}

class _MemoryTimeZone extends MSXTimeZoneSettingController {
  @override
  Future<void> initTimezone() async {
    timezoneRx.value = 24 * 3600;
  }
}
