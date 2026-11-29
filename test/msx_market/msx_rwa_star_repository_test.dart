import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';

/// RWA 现货、合约收藏仓库：未登录只写本地，登录只打接口；
/// 交易对先归一再提交。HTTP 客户端单独校验 assetType 是否带到正确接口。

class _Memory implements MSXRwaOptionalStorage {
  final data = <MSXRwaOptionalMarket, List<String>>{};

  @override
  List<String> read(MSXRwaOptionalMarket market) =>
      List<String>.of(data[market] ?? const []);

  @override
  void write(MSXRwaOptionalMarket market, List<String> symbols) {
    data[market] = List<String>.of(symbols);
  }
}

class _SpotClient implements MSXRwaSpotStarClient {
  List<String> remote = [];
  final adds = <String>[];
  final removes = <String>[];
  List<String>? replaced;

  @override
  Future<List<String>> list() async => List<String>.of(remote);

  @override
  Future<void> add(String symbol) async => adds.add(symbol);

  @override
  Future<void> remove(String symbol) async => removes.add(symbol);

  @override
  Future<void> replace(List<String> symbols) async =>
      replaced = List<String>.of(symbols);
}

class _FuturesClient implements MSXRwaFuturesStarClient {
  List<String> remote = [];
  final adds = <String>[];
  final removes = <String>[];
  List<String>? replaced;

  @override
  Future<List<String>> list() async => List<String>.of(remote);

  @override
  Future<void> add(String symbol) async => adds.add(symbol);

  @override
  Future<void> remove(String symbol) async => removes.add(symbol);

  @override
  Future<void> replace(List<String> symbols) async =>
      replaced = List<String>.of(symbols);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RWA 现货收藏仓库', () {
    late _Memory memory;
    late _SpotClient client;
    late bool loggedIn;
    late MSXRwaSpotStarRepository repo;

    setUp(() {
      memory = _Memory();
      client = _SpotClient();
      loggedIn = false;
      repo = MSXRwaSpotStarRepository(
        client: client,
        local: MSXRwaOptionalRepository(
          market: MSXRwaOptionalMarket.spot,
          storage: memory,
        ),
        isLoggedIn: () => loggedIn,
      );
    });

    test('未登录只读写本地，接口一次都不调用', () async {
      memory.write(MSXRwaOptionalMarket.spot, [' AAPL-USDT ', '']);
      // 读取时归一并丢掉空项，但不改写已经落盘的原始值。
      expect(await repo.symbols(), ['aapl_usdt']);

      await repo.add(' MSFT_USDT ');
      await repo.remove('aapl_usdt');
      // 新写入的是归一后的键；原先带空白的旧值对不上，仍留在本地。
      expect(memory.read(MSXRwaOptionalMarket.spot),
          ['msft_usdt', ' AAPL-USDT ', '']);
      expect(client.adds, isEmpty);
      expect(client.removes, isEmpty);
      expect(client.replaced, isNull);
    });

    test('登录后只读写接口，本地收藏不被改写', () async {
      loggedIn = true;
      memory.write(MSXRwaOptionalMarket.spot, ['local_usdt']);
      client.remote = [' TSLA-USDT ', '1023-001_USDT'];

      expect(await repo.symbols(), ['tsla_usdt', '1023-001_usdt']);

      await repo.add(' nvda_usdt ');
      await repo.remove('tsla_usdt');
      await repo.replace([' googl_usdt ', '', 'amzn_usdt']);

      expect(client.adds, ['nvda_usdt']);
      expect(client.removes, ['tsla_usdt']);
      expect(client.replaced, ['googl_usdt', 'amzn_usdt']);
      expect(memory.read(MSXRwaOptionalMarket.spot), ['local_usdt']);
    });

    test('空交易对直接忽略', () async {
      await repo.add('   ');
      await repo.remove('');
      await repo.top(' ');
      expect(memory.read(MSXRwaOptionalMarket.spot), isEmpty);
      expect(client.replaced, isNull);
    });

    test('置顶把目标移到最前并整表保存', () async {
      memory.write(
        MSXRwaOptionalMarket.spot,
        ['aapl_usdt', 'tsla_usdt', 'msft_usdt'],
      );

      await repo.top(' MSFT-USDT ');

      expect(
        memory.read(MSXRwaOptionalMarket.spot),
        ['msft_usdt', 'aapl_usdt', 'tsla_usdt'],
      );

      loggedIn = true;
      client.remote = ['aapl_usdt', 'tsla_usdt'];
      await repo.top('tsla_usdt');
      expect(client.replaced, ['tsla_usdt', 'aapl_usdt']);
    });

    test('标的内部短横线保留，不收成另一个交易对', () async {
      await repo.add('1023-001-usdt');
      expect(memory.read(MSXRwaOptionalMarket.spot), ['1023-001_usdt']);
    });
  });

  group('RWA 合约收藏仓库', () {
    late _Memory memory;
    late _FuturesClient client;
    late bool loggedIn;
    late MSXRwaFuturesStarRepository repo;

    setUp(() {
      memory = _Memory();
      client = _FuturesClient();
      loggedIn = false;
      repo = MSXRwaFuturesStarRepository(
        client: client,
        local: MSXRwaOptionalRepository(
          market: MSXRwaOptionalMarket.futures,
          storage: memory,
        ),
        isLoggedIn: () => loggedIn,
      );
    });

    test('未登录只读写本地', () async {
      await repo.add(' AAPL-USDT ');
      await repo.add('tsla_usdt');
      // 新收藏插到最前面。
      expect(await repo.symbols(), ['tsla_usdt', 'aapl_usdt']);
      expect(client.adds, isEmpty);
    });

    test('登录后只读写接口，本地不被改写', () async {
      loggedIn = true;
      memory.write(MSXRwaOptionalMarket.futures, ['local_usdt']);
      client.remote = [' gld_usdt '];

      expect(await repo.symbols(), ['gld_usdt']);
      await repo.replace(['', ' nvda_usdt ']);
      expect(client.replaced, ['nvda_usdt']);
      expect(memory.read(MSXRwaOptionalMarket.futures), ['local_usdt']);
    });

    test('置顶在登录态按新顺序整表提交', () async {
      loggedIn = true;
      client.remote = ['aapl_usdt', 'tsla_usdt', 'msft_usdt'];

      await repo.top('msft_usdt');

      expect(client.replaced, ['msft_usdt', 'aapl_usdt', 'tsla_usdt']);
    });
  });

  test('现货和合约本地收藏互不覆盖', () async {
    final memory = _Memory();
    final spot = MSXRwaSpotStarRepository(
      client: _SpotClient(),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.spot,
        storage: memory,
      ),
      isLoggedIn: () => false,
    );
    final futures = MSXRwaFuturesStarRepository(
      client: _FuturesClient(),
      local: MSXRwaOptionalRepository(
        market: MSXRwaOptionalMarket.futures,
        storage: memory,
      ),
      isLoggedIn: () => false,
    );

    await spot.replace(['aapl_usdt']);
    await futures.replace(['tsla_usdt']);

    expect(await spot.symbols(), ['aapl_usdt']);
    expect(await futures.symbols(), ['tsla_usdt']);
  });

  group('收藏接口的 assetType', () {
    late List<RequestOptions> requests;

    setUp(() {
      requests = [];
      final dio = MSXRequest().dioForTesting;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'code': 0,
            'data': ['aapl_usdt'],
          },
        ));
      });
      dio.interceptors.insert(0, interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));
    });

    RequestOptions take(String path) {
      return requests.singleWhere((item) => item.uri.path.endsWith(path));
    }

    test('合约列表、整表保存、单条添加取消都带 assetType=1', () async {
      final client = MSXRwaFuturesStarHttpClient();

      expect(await client.list(), ['aapl_usdt']);
      await client.add('tsla_usdt');
      await client.remove('tsla_usdt');
      await client.replace(['aapl_usdt', 'msft_usdt']);

      expect(take('/collection/list').queryParameters['assetType'],
          msxRwaFuturesAssetType);
      expect(take('/collection/add').data,
          {'symbol': 'tsla_usdt', 'assetType': msxRwaFuturesAssetType});
      expect(take('/collection/add').queryParameters, isEmpty);
      expect(take('/collection/cancel').data,
          {'symbol': 'tsla_usdt', 'assetType': msxRwaFuturesAssetType});
      expect(take('/collection/update').data, {
        'symbols': ['aapl_usdt', 'msft_usdt'],
        'assetType': msxRwaFuturesAssetType,
      });
    });

    test('现货列表和整表保存带 assetType=1，单条添加取消不带', () async {
      final client = MSXRwaSpotStarHttpClient();

      expect(await client.list(), ['aapl_usdt']);
      await client.add('tsla_usdt');
      await client.remove('tsla_usdt');
      await client.replace(['aapl_usdt', 'msft_usdt']);

      final list = take('/symbol-star/list');
      expect(list.queryParameters['assetType'], msxRwaSpotAssetType);
      expect(take('/symbol-star/add').queryParameters['symbol'], 'tsla_usdt');
      expect(take('/symbol-star/add').data, isNull);
      expect(take('/symbol-star/cancel/tsla_usdt').method, 'DELETE');
      expect(take('/symbol-star/edit').data, {
        'symbols': 'aapl_usdt,msft_usdt',
        'assetType': msxRwaSpotAssetType,
      });
    });
  });
}
