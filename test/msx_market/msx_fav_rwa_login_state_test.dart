import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_futures_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 登录态切换时，自选控制器要重新读取收藏：
/// 未登录用本地，登录后用接口，退出后再回到本地。目录和行情订阅不访问网络。

class _Memory implements MSXRwaOptionalStorage {
  final data = <MSXRwaOptionalMarket, List<String>>{};

  @override
  List<String> read(MSXRwaOptionalMarket market) =>
      List<String>.of(data[market] ?? const []);

  @override
  void write(MSXRwaOptionalMarket market, List<String> symbols) =>
      data[market] = List<String>.of(symbols);
}

class _SpotClient implements MSXRwaSpotStarClient {
  List<String> remote = [];

  @override
  Future<List<String>> list() async => List<String>.of(remote);

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async => remote = symbols;
}

class _FuturesClient implements MSXRwaFuturesStarClient {
  List<String> remote = [];

  @override
  Future<List<String>> list() async => List<String>.of(remote);

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  Future<void> replace(List<String> symbols) async => remote = symbols;
}

class _SpotCatalog extends MSXRwaSpotQuotaRepository {
  @override
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) async =>
      [
        for (final symbol in ['aapl_usdt', 'tsla_usdt', 'msft_usdt'])
          MSXSpotQuotaListModel()..symbol = symbol,
      ];

  @override
  String? convertQuote(String quote, String amount) => null;
}

class _FuturesCatalog extends MSXRwaFuturesQuotaRepository {
  @override
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) async =>
      [
        for (final symbol in ['aapl_usdt', 'tsla_usdt', 'msft_usdt'])
          MSXFuturesQuotaListBean(
            symbol: symbol,
            deliveryDate: 0,
            labels: const [],
          ),
      ];

  @override
  String? convertQuote(String quote, String amount) => null;
}

class _Tickers implements MSXTickersRepo {
  @override
  MSXTickersListener? delegate;

  @override
  void startTickerFollow() {}

  @override
  void stopTickerFollow() {}
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('现货自选：未登录、登录、登录后刷新、退出登录分别用对应名单', () async {
    final memory = _Memory()..write(MSXRwaOptionalMarket.spot, ['aapl_usdt']);
    final client = _SpotClient()..remote = ['tsla_usdt'];
    var loggedIn = false;
    final controller = MSXFavRwaSpotController(
      quotaRepository: _SpotCatalog(),
      starRepository: MSXRwaSpotStarRepository(
        client: client,
        local: MSXRwaOptionalRepository(
          market: MSXRwaOptionalMarket.spot,
          storage: memory,
        ),
        isLoggedIn: () => loggedIn,
      ),
      tickersRepository: _Tickers(),
    );
    addTearDown(controller.onClose);
    controller.onInit();
    await _flush();

    // 未登录：只看本地，不把接口里的 tsla 展示出来。
    expect(controller.listData.map((e) => e.symbol), ['aapl_usdt']);
    expect(controller.isOptionalEmpty, isFalse);

    // 登录：切到接口名单。
    loggedIn = true;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await _flush();
    expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);

    // 登录后收藏变化，再次刷新用新的接口结果，不回到本地。
    client.remote = ['msft_usdt', 'tsla_usdt'];
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await _flush();
    expect(
        controller.listData.map((e) => e.symbol), ['msft_usdt', 'tsla_usdt']);

    // 退出登录：回到本地，接口里新增的项不再展示。
    loggedIn = false;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await _flush();
    expect(controller.listData.map((e) => e.symbol), ['aapl_usdt']);
    expect(memory.read(MSXRwaOptionalMarket.spot), ['aapl_usdt']);
  });

  test('现货自选：未登录且本地为空时展示推荐，登录后有收藏则退出推荐态', () async {
    final client = _SpotClient()..remote = ['tsla_usdt'];
    var loggedIn = false;
    final controller = MSXFavRwaSpotController(
      quotaRepository: _SpotCatalog(),
      starRepository: MSXRwaSpotStarRepository(
        client: client,
        local: MSXRwaOptionalRepository(
          market: MSXRwaOptionalMarket.spot,
          storage: _Memory(),
        ),
        isLoggedIn: () => loggedIn,
      ),
      tickersRepository: _Tickers(),
    );
    addTearDown(controller.onClose);
    controller.onInit();
    await _flush();

    expect(controller.isOptionalEmpty, isTrue);
    expect(controller.listData.map((e) => e.symbol),
        containsAll(['aapl_usdt', 'tsla_usdt']));

    loggedIn = true;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await _flush();
    expect(controller.isOptionalEmpty, isFalse);
    expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);
  });

  test('合约自选：未登录、登录、退出登录分别用本地和接口名单', () async {
    final memory = _Memory()
      ..write(MSXRwaOptionalMarket.futures, ['aapl_usdt']);
    final client = _FuturesClient()..remote = ['tsla_usdt'];
    var loggedIn = false;
    final controller = MSXFavRwaFuturesController(
      quotaRepository: _FuturesCatalog(),
      starRepository: MSXRwaFuturesStarRepository(
        client: client,
        local: MSXRwaOptionalRepository(
          market: MSXRwaOptionalMarket.futures,
          storage: memory,
        ),
        isLoggedIn: () => loggedIn,
      ),
      tickersRepository: _Tickers(),
    );
    addTearDown(controller.onClose);
    controller.onInit();
    await _flush();

    expect(controller.listData.map((e) => e.symbol), ['aapl_usdt']);

    loggedIn = true;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await _flush();
    expect(controller.listData.map((e) => e.symbol), ['tsla_usdt']);

    client.remote = ['msft_usdt'];
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await _flush();
    expect(controller.listData.map((e) => e.symbol), ['msft_usdt']);

    loggedIn = false;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await _flush();
    expect(controller.listData.map((e) => e.symbol), ['aapl_usdt']);
    expect(memory.read(MSXRwaOptionalMarket.futures), ['aapl_usdt']);
  });

  test('合约自选：退出登录后接口名单不会残留在本地', () async {
    final memory = _Memory();
    final client = _FuturesClient()..remote = ['tsla_usdt', 'msft_usdt'];
    var loggedIn = true;
    final controller = MSXFavRwaFuturesController(
      quotaRepository: _FuturesCatalog(),
      starRepository: MSXRwaFuturesStarRepository(
        client: client,
        local: MSXRwaOptionalRepository(
          market: MSXRwaOptionalMarket.futures,
          storage: memory,
        ),
        isLoggedIn: () => loggedIn,
      ),
      tickersRepository: _Tickers(),
    );
    addTearDown(controller.onClose);
    controller.onInit();
    await _flush();
    expect(
        controller.listData.map((e) => e.symbol), ['tsla_usdt', 'msft_usdt']);

    loggedIn = false;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await _flush();

    expect(controller.isOptionalEmpty, isTrue);
    expect(memory.read(MSXRwaOptionalMarket.futures), isEmpty);
  });
}
