import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_favorites_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

const _ordinary = MSXKlineMarketType.uType;
const _rwa = MSXKlineMarketType.rwaFutures;

MSXFuturesSymbolModel _symbol(String name) => MSXFuturesSymbolModel.fromMap({
      'symbol': name,
      'isDisplay': true,
      'pricePrecision': 2,
      'contractType': 'PERPETUAL',
    });

// 模拟后端按 assetType 区分收藏：币合约/币币只看到 Crypto，RWA 只看到 RWA。
// 用拦截器返回数据，验证实际请求参数决定了页面拿到哪一类自选，且不会串数据。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<RequestOptions> requests;
  String? account;
  late Map<MSXKlineMarketType, List<MSXOptionalFuturesSymbol>> local;
  late MSXFuturesFavoritesRepository repository;

  setUp(() {
    requests = [];
    account = null;
    local = {};
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final assetType = '${options.queryParameters['assetType']}';
      final isRwa = assetType == '1';
      final isSpot = options.uri.path.contains('/spot/');
      final rows = isSpot
          ? (isRwa ? ['aapl_usdt'] : ['btc_usdt'])
          : (isRwa ? ['nvda_usdt'] : ['eth_usdt']);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 0, 'data': rows},
      ));
    });
    final dio = MSXRequest().dioForTesting;
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
    repository = MSXFuturesFavoritesRepository(
      config: MSXFuturesMarketDataRepository(
        loader: (market) async => [
          _symbol(market == _rwa ? 'nvda_usdt' : 'eth_usdt'),
          _symbol('btc_usdt'),
        ],
      ),
      account: () => account,
      localRead: (market) => local[market] ?? [],
      localWrite: (market, list) => local[market] = list,
    );
  });

  test('已登录：币合约与 RWA 合约自选各自按 assetType 取数，互不串数据', () async {
    account = 'session-a';
    final ordinary = await repository.load(_ordinary);
    final rwa = await repository.load(_rwa);

    expect(ordinary.map((e) => e.symbol), ['eth_usdt']);
    expect(rwa.map((e) => e.symbol), ['nvda_usdt']);
    expect(requests.map((e) => e.queryParameters['assetType']), ['0', '1']);
  });

  test('已登录：现货币币与 RWA 现货自选各自按 assetType 取数', () async {
    account = 'session-a';
    final spot = MSXSpotRepository();
    final crypto = await spot.getSymbolStar();
    final rwa = await spot.getSymbolStar(assetType: msxRwaSpotAssetType);

    expect(crypto!.map((e) => e.symbol), ['btc_usdt']);
    expect(rwa!.map((e) => e.symbol), ['aapl_usdt']);
  });

  test('未登录：合约自选只读本地，各市场隔离，不发任何收藏请求', () async {
    local[_ordinary] = [MSXOptionalFuturesSymbol(symbol: 'btc_usdt')];
    local[_rwa] = [];

    expect(
        (await repository.load(_ordinary)).map((e) => e.symbol), ['btc_usdt']);
    expect(await repository.load(_rwa), isEmpty);
    expect(requests, isEmpty);
  });

  test('登录后退出登录：重新读取不再使用服务端数据，改读本地并不再请求', () async {
    account = 'session-a';
    expect(
        (await repository.load(_ordinary)).map((e) => e.symbol), ['eth_usdt']);
    expect(requests, hasLength(1));

    account = null;
    local[_ordinary] = [MSXOptionalFuturesSymbol(symbol: 'btc_usdt')];
    expect(
        (await repository.load(_ordinary)).map((e) => e.symbol), ['btc_usdt']);
    expect(requests, hasLength(1));
  });

  test('已登录刷新：重复加载每次都带同一 assetType', () async {
    account = 'session-a';
    await repository.load(_rwa);
    await repository.load(_rwa);

    expect(requests, hasLength(2));
    expect(
        requests.every((e) => e.queryParameters['assetType'] == '1'), isTrue);
  });

  test('已登录：币合约收藏和取消请求体带币合约 assetType，RWA 不受影响', () async {
    account = 'session-a';
    await repository.set(_ordinary, 'eth_usdt', add: true);
    await repository.set(_rwa, 'nvda_usdt', add: false);

    expect((requests[0].data as Map)['assetType'], '0');
    expect((requests[1].data as Map)['assetType'], '1');
    expect(requests[0].uri.path, endsWith('/collection/add'));
    expect(requests[1].uri.path, endsWith('/collection/cancel'));
  });
}
