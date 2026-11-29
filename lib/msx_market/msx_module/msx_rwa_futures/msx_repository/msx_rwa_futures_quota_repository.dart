import 'package:msx/msx_common/msx_read_only_sort.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// RWA 合约行情数据源。接口与 U 本位合约相同，调用方负责带上 `assetType=rwa`。
abstract class MSXRwaFuturesMarketSource {
  Future<List<MSXFuturesSymbolModel>> fetchSymbols();

  Future<List<CexFuturesPlate>> fetchPlates();

  Future<List<MSXRwaFuturesTicker>> fetchTickers();

  /// 合约币种详情。用 spotCoin 对应现货币种，标的名不在现货 RWA 币种里时仍能取图标。
  Future<List<MSXRwaFuturesCoin>> fetchCoins();

  /// 全部现货币种的 logo。assetType=all，同时包含币币和 RWA。
  Future<Map<String, String>> fetchLogos();
}

/// 合约行情 HTTP。交易对、板块和 24 小时行情都追加 `assetType=rwa`，不写入普通合约缓存。
class MSXRwaFuturesHttpMarketSource implements MSXRwaFuturesMarketSource {
  MSXRwaFuturesHttpMarketSource({
    MSXFuturesMarketDataRepository? configRepository,
    MSXFuturesTickerStore? tickerStore,
    MSXRwaCurrencyCache? currencyCache,
  })  : _configRepository =
            configRepository ?? MSXFuturesMarketDataRepository.instance,
        _tickerStore = tickerStore ?? MSXFuturesTickerStore.instance,
        _currencyCache = currencyCache ??
            MSXRwaCurrencyCache(
              assetType: msxSpotCurrencyAllAssetType,
              fetch: msxRwaFuturesCurrenciesFetch,
            );

  final MSXFuturesMarketDataRepository _configRepository;
  static const _platePath = '/ex/future-u/market/public/plate/v2/list';
  final MSXFuturesTickerStore _tickerStore;
  static const _coinPath = '/ex/future-u/market/public/symbol/coin/detail';

  /// 全部币种（assetType=3）用于合约标的取 logo，带本地快照和版本校验。
  /// 不传 assetType 只有币币，传 1 只有 RWA 现货；合约标的两边都可能有，所以取全部。
  final MSXRwaCurrencyCache _currencyCache;
  @override
  Future<List<MSXFuturesSymbolModel>> fetchSymbols({bool refresh = false}) {
    // 列表和交易入口复用目录有效期；用户刷新时才显式失效。
    return _configRepository.load(MSXKlineMarketType.rwaFutures, refresh: refresh);
  }

  @override
  Future<List<CexFuturesPlate>> fetchPlates() async {
    final result = await MSXRequest().get(
      path: _platePath,
      queryParameters: const {'assetType': msxRwaFuturesAssetType},
    );
    return msxRwaFuturesPlatesFromResponse(result);
  }

  @override
  Future<List<MSXRwaFuturesTicker>> fetchTickers({bool refresh = false}) async {
    await _tickerStore.load(MSXKlineMarketType.rwaFutures, refresh: refresh);
    return latestTickers;
  }

  List<MSXFuturesSymbolModel> get cachedSymbols =>
      _configRepository.peek(MSXKlineMarketType.rwaFutures);

  /// 重进列表时读取已合并 WS 的行情，避免把旧 HTTP 快照重新显示给用户。
  List<MSXRwaFuturesTicker> get latestTickers => _tickerStore
      .peek(MSXKlineMarketType.rwaFutures)
      .map((row) => MSXRwaFuturesTicker(
            symbol: MSXFuturesTickerStore.key(row.symbol),
            close: row.close,
            changeRate: row.changeRate,
            volume: row.volume,
          ))
      .toList();

  @override
  Future<List<MSXRwaFuturesCoin>> fetchCoins() async {
    final result = await MSXRequest().get(
      path: _coinPath,
      queryParameters: const {'assetType': msxRwaFuturesAssetType},
    );
    return msxRwaFuturesCoinsFromResponse(result);
  }

  @override
  Future<Map<String, String>> fetchLogos() async {
    try {
      final currencies = await _currencyCache.load();
      return msxRwaFuturesLogosFromCurrencyMap(currencies);
    } catch (error, stack) {
      // 版本校验失败时，本地（内存或落盘）已有可用币种就继续用它的图标：
      // 冷启动时上层没有进程内的上一份快照可兜底，不用本地数据图标就会整体丢失。
      // 没有可用币种时继续抛出，由上层沿用原有回退。
      final local = _currencyCache.peek();
      if (local.isEmpty) rethrow;
      logger.e('RWA 合约币种图标校验失败，改用本地币种', error: error, stackTrace: stack);
      return msxRwaFuturesLogosFromCurrencyMap(local);
    }
  }
}

class MSXRwaFuturesMarketSnapshot {
  const MSXRwaFuturesMarketSnapshot({
    required this.symbols,
    required this.plates,
    required this.tickers,
    required this.coinSpots,
    required this.logos,
    required this.platesFailed,
    this.platesError,
  });

  final List<MSXFuturesSymbolModel> symbols;
  final List<CexFuturesPlate> plates;
  final List<MSXRwaFuturesTicker> tickers;

  /// 小写合约币种到现货币种。来自币种详情的 spotCoin。
  final Map<String, String> coinSpots;

  /// 小写现货币种到 logo。来自 assetType=all 的币种配置。
  final Map<String, String> logos;
  final bool platesFailed;
  final Object? platesError;
}

class _Piece<T> {
  const _Piece({this.value, this.error, this.stack});

  final T? value;
  final Object? error;
  final StackTrace? stack;
}

class _RwaFuturesMarketCache {
  MSXRwaFuturesMarketSnapshot? snapshot;
  Future<MSXRwaFuturesMarketSnapshot>? inflight;
  int generation = 0;
  DateTime? updated;
}

/// RWA 合约行情仓库。板块和列表共用一次加载，避免每个 Tab 重复打同一批接口。
class MSXRwaFuturesQuotaRepository {
  MSXRwaFuturesQuotaRepository({
    MSXRwaFuturesMarketSource? source,
    DateTime Function()? clock,
    String? Function(String quote, String amount)? convertQuote,
    String? Function(String currency)? logoOf,
  })  : _source = source ?? _sharedSource,
        _cache = source == null ? _sharedCache : _RwaFuturesMarketCache(),
        _clock = clock ?? DateTime.now,
        _convertQuote = convertQuote,
        _logoOf = logoOf;

  static final MSXRwaFuturesMarketSource _sharedSource =
      MSXRwaFuturesHttpMarketSource();
  static final _RwaFuturesMarketCache _sharedCache = _RwaFuturesMarketCache();

  final DateTime Function() _clock;
  final MSXRwaFuturesMarketSource _source;
  final _RwaFuturesMarketCache _cache;
  final String? Function(String quote, String amount)? _convertQuote;
  final String? Function(String currency)? _logoOf;

  Future<List<MSXQuotaItemModel>> getPlates({
    required String allTabName,
    bool force = false,
  }) async {
    final snapshot = await load(force: force);
    if (snapshot.platesFailed && snapshot.plates.isEmpty) {
      throw snapshot.platesError ?? StateError('RWA合约板块为空');
    }
    final tabs = msxRwaFuturesPlateTabs(plates: snapshot.plates);
    // 板块接口成功但没有板块时，仍给一个全部 Tab，列表按全部交易对展示。
    if (tabs.isEmpty) {
      return [
        MSXQuotaItemModel(name: allTabName, id: msxRwaFuturesAllPlateId),
      ];
    }
    return tabs;
  }

  /// 弹层首屏只读交易页已就绪的公共目录，不等待板块/币种/图标接口。
  /// 尚无目录时返回 null，调用方继续使用完整加载及原有失败重试状态。
  List<MSXFuturesQuotaListBean>? peekSymbols({required String plateId}) {
    final source = _source;
    final snapshot = _cache.snapshot;
    final symbols = source is MSXRwaFuturesHttpMarketSource
        ? source.cachedSymbols : snapshot?.symbols;
    if (symbols == null || symbols.isEmpty) return null;
    return _rows(symbols: symbols, plateId: plateId, snapshot: snapshot);
  }

  /// 选择币对只需缓存中的市场配置，不等待板块、图标及其他辅助接口。
  MSXFuturesSymbolModel? cachedSymbol(String symbol) {
    final source = _source;
    final symbols = source is MSXRwaFuturesHttpMarketSource
        ? source.cachedSymbols : _cache.snapshot?.symbols ?? const [];
    final key = msxRwaFuturesSymbolKey(symbol);
    for (final item in symbols) {
      if (msxRwaFuturesSymbolKey(item.symbol) == key) return item;
    }
    return null;
  }

  /// 按板块取出交易对。全部返回当前资产类型下的可见交易对，其余按 plates 过滤。
  Future<List<MSXFuturesQuotaListBean>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    final snapshot = await load(force: force);
    return _rows(symbols: snapshot.symbols, plateId: plateId, snapshot: snapshot);
  }

  List<MSXFuturesQuotaListBean> _rows({
    required List<MSXFuturesSymbolModel> symbols,
    required String plateId,
    MSXRwaFuturesMarketSnapshot? snapshot,
  }) {
    final rows = msxRwaFuturesQuotaRows(
      symbols: symbols,
      plates: snapshot?.plates ?? const [],
      plateId: plateId,
      tickers: _source is MSXRwaFuturesHttpMarketSource
          ? (_source as MSXRwaFuturesHttpMarketSource).latestTickers
          : snapshot?.tickers ?? const [],
      coinSpots: snapshot?.coinSpots ?? const {},
      logoOf: _logo,
      convertOf: convertQuote,
    );
    return sortRwaFuturesQuotaList(rows, MSXQuotaSortTypeEnum.none);
  }

  String? convertQuote(String quote, String amount) {
    final custom = _convertQuote;
    if (custom != null) {
      return custom(quote, amount);
    }
    return MSXAssistPriceRepository().calculateConvertPriceSting(
      coin: quote,
      amount: amount,
      fiat: MSXConvertRepository().currency,
    );
  }

  Future<MSXRwaFuturesMarketSnapshot> load({bool force = false}) {
    // 同市场所有页面（包括同时下拉刷新）加入同一个在途请求。
    // 快照只在有效期内复用，后台停留后重进会补 HTTP，不长期依赖旧目录。
    final inflight = _cache.inflight;
    if (inflight != null) return inflight;
    final cached = _cache.snapshot;
    if (!force && cached != null && _cache.updated != null &&
        _clock().difference(_cache.updated!) < const Duration(seconds: 30)) {
      return Future.value(cached);
    }
    final loading = _fetch(force: force);
    _cache.inflight = loading;
    return loading.whenComplete(() {
      if (identical(_cache.inflight, loading)) {
        _cache.inflight = null;
      }
    });
  }

  /// 交易对、板块、24 小时行情、币种详情和全部现货币种并行。交易对失败时保留上一份缓存并抛出。
  Future<MSXRwaFuturesMarketSnapshot> _fetch({required bool force}) async {
    final generation = ++_cache.generation;
    final previous = _cache.snapshot;
    final results = await Future.wait([
      _capture(() => _source is MSXRwaFuturesHttpMarketSource
          ? (_source as MSXRwaFuturesHttpMarketSource).fetchSymbols(refresh: force)
          : _source.fetchSymbols()),
      _capture(_source.fetchPlates),
      _capture(() => _source is MSXRwaFuturesHttpMarketSource
          ? (_source as MSXRwaFuturesHttpMarketSource).fetchTickers(refresh: force)
          : _source.fetchTickers()),
      _capture(_source.fetchCoins),
      _capture(_source.fetchLogos),
    ]);
    final symbolsResult = results[0] as _Piece<List<MSXFuturesSymbolModel>>;
    final platesResult = results[1] as _Piece<List<CexFuturesPlate>>;
    final tickersResult = results[2] as _Piece<List<MSXRwaFuturesTicker>>;
    final coinResult = results[3] as _Piece<List<MSXRwaFuturesCoin>>;
    final logoResult = results[4] as _Piece<Map<String, String>>;
    _logPiece('RWA合约交易对配置失败', symbolsResult);
    _logPiece('RWA合约板块失败', platesResult);
    _logPiece('RWA合约24h行情失败', tickersResult);
    _logPiece('RWA合约币种详情失败', coinResult);
    _logPiece('现货币种图标失败', logoResult);

    if (symbolsResult.error != null || symbolsResult.value == null) {
      throw symbolsResult.error ?? StateError('RWA合约交易对配置为空');
    }
    final snapshot = MSXRwaFuturesMarketSnapshot(
      symbols: symbolsResult.value!,
      plates: platesResult.value ?? previous?.plates ?? const [],
      tickers: tickersResult.value ?? previous?.tickers ?? const [],
      coinSpots: coinResult.value == null
          ? previous?.coinSpots ?? const {}
          : msxRwaFuturesCoinSpotMap(coinResult.value!),
      logos: logoResult.value ?? previous?.logos ?? const {},
      platesFailed: platesResult.error != null || platesResult.value == null,
      platesError: platesResult.error,
    );
    // 后发起的刷新先完成时，丢弃先发起的结果，避免旧行情盖住新行情。
    if (generation != _cache.generation) {
      return _cache.snapshot ?? snapshot;
    }
    _cache.snapshot = snapshot;
    _cache.updated = _clock();
    logger.i(
      'RWA合约行情加载完成 symbols=${snapshot.symbols.length} plates=${snapshot.plates.length} tickers=${snapshot.tickers.length} coins=${snapshot.coinSpots.length} logos=${snapshot.logos.length}',
    );
    return snapshot;
  }

  /// 先用本次拉到的全部现货币种 logo，没有再回退应用里已有的币种缓存。
  String? _logo(String currency) {
    final custom = _logoOf;
    if (custom != null) {
      return custom(currency);
    }
    final key = currency.trim().toLowerCase();
    if (key.isEmpty) {
      return null;
    }
    final own = _cache.snapshot?.logos[key]?.trim() ?? '';
    if (own.isNotEmpty) {
      return own;
    }
    return MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currency)
        ?.logo;
  }
}

Future<_Piece<T>> _capture<T>(Future<T> Function() run) async {
  try {
    return _Piece(value: await run());
  } catch (e, s) {
    return _Piece(error: e, stack: s);
  }
}

void _logPiece<T>(String message, _Piece<T> piece) {
  if (piece.error == null) {
    return;
  }
  logger.e(message, error: piece.error, stackTrace: piece.stack);
}

/// 本地排序。取消排序时按配置顺序从小到大，和合约默认顺序一致。
List<MSXFuturesQuotaListBean> sortRwaFuturesQuotaList(
  List<MSXFuturesQuotaListBean> origin,
  MSXQuotaSortTypeEnum type,
) {
  final list = List<MSXFuturesQuotaListBean>.from(origin);
  switch (type) {
    case MSXQuotaSortTypeEnum.none:
      list.sort((a, b) => (a.index ?? 0).compareTo(b.index ?? 0));
      break;
    case MSXQuotaSortTypeEnum.nameUp:
      list.sort((a, b) => (a.symbol ?? '').compareTo(b.symbol ?? ''));
      break;
    case MSXQuotaSortTypeEnum.nameDown:
      list.sort((a, b) => (b.symbol ?? '').compareTo(a.symbol ?? ''));
      break;
    case MSXQuotaSortTypeEnum.volUp:
      list.sort((a, b) => _number(a.vol).compareTo(_number(b.vol)));
      break;
    case MSXQuotaSortTypeEnum.volDown:
      list.sort((a, b) => _number(b.vol).compareTo(_number(a.vol)));
      break;
    case MSXQuotaSortTypeEnum.lastUp:
      list.sort((a, b) => _number(a.realClose).compareTo(_number(b.realClose)));
      break;
    case MSXQuotaSortTypeEnum.lastDown:
      list.sort((a, b) => _number(b.realClose).compareTo(_number(a.realClose)));
      break;
    case MSXQuotaSortTypeEnum.crUp:
      list.sort((a, b) => _number(a.realCr).compareTo(_number(b.realCr)));
      break;
    case MSXQuotaSortTypeEnum.crDown:
      list.sort((a, b) => _number(b.realCr).compareTo(_number(a.realCr)));
      break;
  }
  return list;
}

// RWA 币对展示排序同样允许近似比较，不把排序键写回行情数据。
double _number(String? value) => msxReadOnlySortValue(value);

/// RWA 合约取 logo 的币种请求：全部资产类型，并带 includeHidden=true，
/// 避免隐藏币种缺失导致合约标的没有图标。
Future<dynamic> msxRwaFuturesCurrenciesFetch(String? version) =>
    MSXHomeRepository().currencies(
      version: version,
      assetType: msxSpotCurrencyAllAssetType,
      includeHidden: true,
      gzip: true,
    );
