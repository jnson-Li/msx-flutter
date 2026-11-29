import 'dart:convert';
import 'dart:io' show gzip;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_favorites_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_quota/msx_api/msx_quota_api.dart';

// 行情和收藏继续按 assetType 区分品种；现货交易对配置共用全部品种。
// 今开接口会读取时区，测试里用不访问 MMKV 的控制器代替。
class _FakeTimeZoneController extends MSXTimeZoneSettingController {
  @override
  Future<void> initTimezone() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<RequestOptions> requests;

  setUp(() {
    Get.put<MSXTimeZoneSettingController>(_FakeTimeZoneController());
    addTearDown(Get.reset);
    requests = [];
    final dio = MSXRequest().dioForTesting;
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        // POST 类接口按布尔结果解析，GET 类接口返回空列表。
        data: options.responseType == ResponseType.bytes
            // gzip 请求按字节读取响应，这里返回压缩后的空币种列表。
            ? gzip.encode(utf8.encode(jsonEncode({
                'code': 0,
                'data': {'version': 'v', 'currencies': <dynamic>[]},
              })))
            : {
                'code': 0,
                'data': options.method == 'POST' ? true : <dynamic>[]
              },
      ));
    });
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
  });

  test('常量保持各自现有类型：现货整数、合约字符串', () {
    expect(msxCryptoSpotAssetType, 0);
    expect(msxRwaSpotAssetType, 1);
    expect(msxCryptoFuturesAssetType, '0');
    expect(msxRwaFuturesAssetType, '1');
  });

  test('按合约市场标识映射 assetType，币本位和模拟盘不带参数', () {
    expect(msxFuturesAssetTypeForMarketKey('future-u'), '0');
    expect(msxFuturesAssetTypeForMarketKey('rwa-futures'), '1');
    expect(msxFuturesAssetTypeForMarketKey('future-c'), isNull);
    expect(msxFuturesAssetTypeForMarketKey('fapp-mock/future-u'), isNull);
  });

  test('现货 24h 行情：币币默认 0，RWA 显式 1', () async {
    final repo = MSXSpotRepository();
    await repo.ticker24h();
    await repo.ticker24h(assetType: msxRwaSpotAssetType);
    expect(requests[0].queryParameters['assetType'], 0);
    expect(requests[1].queryParameters['assetType'], 1);
  });

  test('现货收藏列表：币币默认 0，RWA 显式 1', () async {
    final repo = MSXSpotRepository();
    await repo.getSymbolStar();
    await repo.getSymbolStar(assetType: msxRwaSpotAssetType);
    expect(requests[0].uri.path, endsWith('/symbol-star/list'));
    expect(requests[0].queryParameters['assetType'], 0);
    expect(requests[1].queryParameters['assetType'], 1);
  });

  test('今开：现货、合约都按币币/币合约默认补 0，RWA 保持原值', () async {
    await MSXQuotaApi.getSpotOpenPrice();
    await MSXQuotaApi.getSpotOpenPrice(assetType: msxRwaSpotAssetType);
    await MSXQuotaApi.getFutureOpenPrice();
    await MSXQuotaApi.getFutureOpenPrice(assetType: msxRwaFuturesAssetType);
    expect(requests[0].queryParameters['assetType'], 0);
    expect(requests[1].queryParameters['assetType'], 1);
    expect(requests[2].queryParameters['assetType'], '0');
    expect(requests[3].queryParameters['assetType'], '1');
  });

  test('合约收藏列表：币合约 0、RWA 1，币本位不带参数', () async {
    final repo = MSXFuturesQuotaRepo();
    await repo.getFuturesOptionalListService(typeApi: 'future-u');
    await repo.getFuturesOptionalListService(typeApi: 'rwa-futures');
    await repo.getFuturesOptionalListService(typeApi: 'future-c');
    expect(requests[0].queryParameters['assetType'], '0');
    expect(requests[1].queryParameters['assetType'], '1');
    expect(requests[1].uri.path, contains('/future-u/'));
    expect(requests[2].queryParameters, isNot(contains('assetType')));
  });

  test('现货板块、整表收藏编辑：币币默认 0，RWA 显式 1', () async {
    final spot = MSXSpotRepository();
    await spot.plate();
    await spot.plate(assetType: msxRwaSpotAssetType);
    await spot.editSymbolStar(symbols: 'btc_usdt');
    await spot.editSymbolStar(symbols: 'aapl_usdt', assetType: 1);
    await MSXQuotaRepo().obtainPlateList();
    await MSXQuotaRepo().obtainPlateListV2();
    await MSXQuotaRepo().obtainPlateListV2(assetType: msxRwaSpotAssetType);
    expect(requests[0].queryParameters['assetType'], 0);
    expect(requests[1].queryParameters['assetType'], 1);
    expect((requests[2].data as Map)['assetType'], 0);
    expect((requests[3].data as Map)['assetType'], 1);
    expect(requests[4].queryParameters['assetType'], 0);
    expect(requests[5].queryParameters['assetType'], 0);
    expect(requests[6].queryParameters['assetType'], 1);
  });

  test('现货交易对配置不传 assetType，币种配置保留分类与版本参数', () {
    expect(MSXHomeRepository.symbolQuery(version: 'v1'),
        {'symbol': null, 'symbols': null, 'version': 'v1'});
    expect(MSXHomeRepository.currenciesQuery(version: 'v1'),
        {'version': 'v1', 'assetType': 0});
    // RWA 币种首次请求不带 version，避免和币币版本号混用。
    expect(MSXHomeRepository.currenciesQuery(assetType: 1), {'assetType': 1});
  });

  test('交易对配置与 RWA K 线详情请求不带 assetType，保留原筛选参数', () async {
    await MSXHomeRepository().symbol(version: 'v1', symbols: ['btc_usdt']);
    await MSXSpotRepository().rwaSpotSymbol(symbol: 'aapl_usdt');
    expect(requests.map((r) => r.uri.path), [
      '/ex/spot/market/public/symbol',
      '/ex/spot/market/public/symbol',
    ]);
    for (final request in requests) {
      expect(request.queryParameters, isNot(contains('assetType')));
    }
    expect(requests[0].queryParameters['version'], 'v1');
    expect(requests[0].queryParameters['symbols'], ['btc_usdt']);
    expect(requests[1].queryParameters['symbol'], 'aapl_usdt');
  });

  test('币合约交易对配置：U 本位 0，币本位不带', () async {
    final home = MSXHomeRepository();
    await home.futuresSymbol(isUFutures: true);
    await home.futuresSymbol(isUFutures: false);
    expect(requests[0].queryParameters['assetType'], '0');
    expect(requests[1].queryParameters, isNot(contains('assetType')));
  });

  test('合约板块列表：币合约 0、RWA 1，币本位不带', () async {
    final repo = MSXFuturesQuotaRepo();
    await repo.obtainPlateList(typeApi: 'future-u');
    await repo.obtainPlateListV2(typeApi: 'future-u');
    await repo.obtainPlateListV2(typeApi: 'rwa-futures');
    await repo.obtainPlateListV2(typeApi: 'future-c');
    expect(requests[0].queryParameters['assetType'], '0');
    expect(requests[1].queryParameters['assetType'], '0');
    expect(requests[2].queryParameters['assetType'], '1');
    expect(requests[3].queryParameters, isNot(contains('assetType')));
  });

  test('合约收藏 update/add/cancel：币合约 0、RWA 1，币本位不带', () async {
    await MSXFuturesQuotaRepo().updateFuturesOptionalListService(
        typeApi: 'future-u', symbols: ['btc_usdt']);
    await MSXFuturesQuotaRepo().updateFuturesOptionalListService(
        typeApi: 'rwa-futures', symbols: ['aapl_usdt']);
    await MSXFuturesQuotaRepo().updateFuturesOptionalListService(
        typeApi: 'future-c', symbols: ['btc_usd']);
    expect((requests[0].data as Map)['assetType'], '0');
    expect((requests[1].data as Map)['assetType'], '1');
    expect(requests[2].data as Map, isNot(contains('assetType')));
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.rwaFutures,
      MSXKlineMarketType.cType,
    ]) {
      final before = requests.length;
      await MSXFuturesFavoritesRepository.debugMutateRemote(market, 'x', true);
      await MSXFuturesFavoritesRepository.debugMutateRemote(market, 'x', false);
      final expected = {
        MSXKlineMarketType.uType: '0',
        MSXKlineMarketType.rwaFutures: '1',
      }[market];
      for (final r in requests.skip(before)) {
        final data = r.data as Map;
        expect(data['symbol'], 'x');
        expect(data['assetType'], expected);
      }
    }
  });

  test('K 线页合约收藏列表、add、cancel：币合约 0、RWA 1，币本位不带', () async {
    final expected = {
      MSXKlineMarketType.uType: '0',
      MSXKlineMarketType.rwaFutures: '1',
    };
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.rwaFutures,
      MSXKlineMarketType.cType,
    ]) {
      final before = requests.length;
      final repo = MSXFuturesRepository(type: market);
      await repo.collectionList();
      await repo.collectionAdd(symbol: 'x');
      await repo.collectionCancel(symbol: 'x');
      final sent = requests.skip(before).toList();
      expect(sent, hasLength(3));
      expect(sent[0].queryParameters['assetType'], expected[market]);
      for (final r in sent.skip(1)) {
        expect((r.data as Map)['symbol'], 'x');
        expect((r.data as Map)['assetType'], expected[market]);
      }
    }
  });

  test('RWA 现货、RWA 合约币种请求带 includeHidden=true 且保留各自 assetType', () async {
    await msxRwaSpotCurrenciesFetch('v1');
    await msxRwaFuturesCurrenciesFetch('v2');
    expect(requests[0].uri.path, endsWith('/balance/public/currencies'));
    expect(requests[0].queryParameters['assetType'], 1);
    expect(requests[0].queryParameters['includeHidden'], true);
    expect(requests[0].queryParameters['version'], 'v1');
    expect(requests[1].queryParameters['assetType'], 3);
    expect(requests[1].queryParameters['includeHidden'], true);
    expect(requests[1].queryParameters['version'], 'v2');
  });
}
