import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_store.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mini_kline.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_symbol_selection.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// RWA 现货行情数据源。交易对配置获取完整目录，其余行情接口按品种查询。
abstract class MSXRwaSpotMarketSource {
  Future<List<MSXSpotMarketConfig>> fetchSymbols();

  Future<List<CexSpotPlate>> fetchPlates();

  Future<List<MSXRwaSpotTicker>> fetchTickers();

  Future<List<MSXOpenPriceBean>> fetchOpenPrices();

  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies();

  Future<Map<String, List<double>>> fetchMiniKlines(List<String> symbols);
}

/// 现货行情 HTTP。交易对不传 assetType；板块、24h、开盘价和币种仍传 1。
class MSXRwaSpotHttpMarketSource implements MSXRwaSpotMarketSource {
  MSXRwaSpotHttpMarketSource({
    MSXSpotMarketConfigRepository? configRepository,
    MSXRwaCurrencyCache? currencyCache,
  })  : _configRepository = configRepository ??
            MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct.rwa),
        _currencyCache = currencyCache ??
            MSXRwaCurrencyCache(
              assetType: msxRwaSpotAssetType,
              fetch: msxRwaSpotCurrenciesFetch,
            );

  final MSXSpotMarketConfigRepository _configRepository;

  /// RWA 现货币种（assetType=1），带本地快照和版本校验：二次冷启动只回约 150 字节。
  final MSXRwaCurrencyCache _currencyCache;
  @override
  Future<List<MSXSpotMarketConfig>> fetchSymbols({bool refresh = false}) =>
      _configRepository.loadRwaDirectory(refresh: refresh);

  /// 当前范围（线路 host + 语言）。行情快照据此判断自己是否仍属于当前范围。
  String get currentScope => _configRepository.currentScope;

  /// 本地（内存或落盘快照）是否已有可用目录。有则首屏可以先用它，不必等版本校验。
  bool get hasUsableDirectory =>
      _configRepository.peekAllMarketConfig().any(isUsableSpotSymbol);

  /// 目录在后台被更新（版本变化）时回调；版本一致不会回调。
  void addDirectoryListener(VoidCallback listener) =>
      _configRepository.addListener(listener);

  void removeDirectoryListener(VoidCallback listener) =>
      _configRepository.removeListener(listener);

  List<MSXSpotMarketConfig> peekSymbols() =>
      _configRepository.peekAllMarketConfig();

  @override
  Future<List<CexSpotPlate>> fetchPlates() async {
    final plates = await MSXQuotaRepo().obtainPlateListV2(
      assetType: msxRwaSpotAssetType,
    );
    return plates ?? [];
  }

  @override
  Future<List<MSXRwaSpotTicker>> fetchTickers() async {
    final rows = await MSXSpotRepository().ticker24hMaps(
      assetType: msxRwaSpotAssetType,
      gzip: true,
    );
    final tickers = <MSXRwaSpotTicker>[];
    for (final row in rows) {
      final ticker = MSXRwaSpotTicker.fromJson(row);
      if (ticker != null) {
        tickers.add(ticker);
      }
    }
    return tickers;
  }

  @override
  Future<List<MSXOpenPriceBean>> fetchOpenPrices() async {
    final result = await MSXRequest().get(
      path: '/ex/spot/market/public/kline/open-price',
      queryParameters: {
        'timezone': timeZoneSettingController.timezone,
        'assetType': msxRwaSpotAssetType,
      },
    );
    if (result is! List) {
      return [];
    }
    return [
      for (final item in result)
        if (item is Map)
          MSXOpenPriceBean.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  @override
  Future<Map<String, MSXCurrencyConfig>> fetchCurrencies() async {
    try {
      return await _currencyCache.load();
    } catch (error, stack) {
      // 版本校验失败时，本地（内存或落盘）已有可用币种就继续用它：图标和名称
      // 不会因为一次校验失败而整体丢失。没有可用币种时继续抛出，由上层沿用原有回退。
      final local = _currencyCache.peek();
      if (local.isEmpty) rethrow;
      logger.e('RWA 现货币种校验失败，改用本地币种', error: error, stackTrace: stack);
      return local;
    }
  }

  @override
  Future<Map<String, List<double>>> fetchMiniKlines(
      List<String> symbols) async {
    if (symbols.isEmpty) {
      return {};
    }
    // 固定 1 小时、最多 24 个点，服务端忽略 interval 和 limit。
    final result = await MSXRequest().post(
      path: '/ex/spot/market/public/klines',
      data: {'symbols': symbols.join(',')},
    );
    return msxRwaSpotMiniCloses(result);
  }
}

/// 把币种配置收成小写币种到配置的表，供列表图标和名称使用。
Map<String, MSXCurrencyConfig> msxRwaCurrencyMap(dynamic result) {
  if (result is! Map) {
    return {};
  }
  final version = MSXCurrencyConfigVersion.fromJson(
    Map<String, dynamic>.from(result),
  );
  final map = <String, MSXCurrencyConfig>{};
  for (final item in version.currencies ?? const <MSXCurrencyConfig>[]) {
    final key = item.currency?.trim().toLowerCase() ?? '';
    if (key.isEmpty) {
      continue;
    }
    map[key] = item;
  }
  return map;
}

class MSXRwaSpotMarketSnapshot {
  const MSXRwaSpotMarketSnapshot({
    required this.symbols,
    required this.plates,
    required this.tickers,
    required this.openPrices,
    required this.currencies,
    required this.platesFailed,
    this.platesError,
  });

  final List<MSXSpotMarketConfig> symbols;
  final List<CexSpotPlate> plates;
  final List<MSXRwaSpotTicker> tickers;
  final List<MSXOpenPriceBean> openPrices;
  final Map<String, MSXCurrencyConfig> currencies;
  final bool platesFailed;
  final Object? platesError;
}

class _Piece<T> {
  const _Piece({this.value, this.error, this.stack});

  final T? value;
  final Object? error;
  final StackTrace? stack;
}

class _RwaSpotMarketCache {
  MSXRwaSpotMarketSnapshot? snapshot;
  Future<MSXRwaSpotMarketSnapshot>? inflight;
  int generation = 0;

  /// [snapshot] 装配时所属的范围（线路 host + 语言）。读取时范围已变，
  /// 整个快照（币种名称、报价、板块、开盘价）都属于旧范围，一起作废。
  /// 数据源没有范围概念时为 null，不做失效判断。
  String? snapshotScope;

  /// 在途请求发起时的范围。范围变化后旧请求的结果不能被新范围复用。
  String? inflightScope;

  /// 后台目录版本校验是否还没成功。校验失败后置位，之后的非强制加载会重试，
  /// 直到某次校验成功才清除；已安装的快照行为不变。
  bool directoryValidationPending = false;
}

/// RWA 现货行情仓库。板块和列表共用一次加载，避免每个 Tab 重复打四套接口。
class MSXRwaSpotQuotaRepository {
  MSXRwaSpotQuotaRepository({
    MSXRwaSpotMarketSource? source,
    String? Function(String quote, String amount)? convertQuote,
    String? Function(String currency)? logoOf,
    String? Function(String currency)? currencyNameOf,
  })  : _source = source ?? _sharedSource,
        _cache = source == null ? _sharedCache : _RwaSpotMarketCache(),
        _convertQuote = convertQuote,
        _logoOf = logoOf,
        _currencyNameOf = currencyNameOf;

  static final MSXRwaSpotMarketSource _sharedSource =
      MSXRwaSpotHttpMarketSource();
  static final _RwaSpotMarketCache _sharedCache = _RwaSpotMarketCache();

  /// 行情页已加载的 RWA 币种内存表。未加载时为 null，供财报、派息日历复用。
  static Map<String, MSXCurrencyConfig>? get sharedCurrencies =>
      _sharedCache.snapshot?.currencies;

  final MSXRwaSpotMarketSource _source;
  final _RwaSpotMarketCache _cache;
  final String? Function(String quote, String amount)? _convertQuote;
  final String? Function(String currency)? _logoOf;
  final String? Function(String currency)? _currencyNameOf;

  Map<String, String> get openPrices =>
      msxRwaSpotOpenPriceMap(_currentSnapshot()?.openPrices ?? const []);

  /// 当前数据源所属的范围（线路 host + 语言）。数据源没有范围概念时为 null。
  String? _scopeNow() {
    final source = _source;
    return source is MSXRwaSpotHttpMarketSource ? source.currentScope : null;
  }

  /// 仍属于当前范围的行情快照；范围已变则整个快照作废并返回 null。
  /// 币种名称、报价、板块和开盘价都随语言或线路变化，只替换目录不够，
  /// 否则切换语言后会继续显示旧语言的名称和旧范围的行情。
  MSXRwaSpotMarketSnapshot? _currentSnapshot() {
    final snapshot = _cache.snapshot;
    if (snapshot == null) return null;
    final scope = _scopeNow();
    if (scope == null || _cache.snapshotScope == scope) return snapshot;
    _cache.snapshot = null;
    _cache.snapshotScope = null;
    _cache.directoryValidationPending = false;
    return null;
  }

  /// 目录在后台校验后发生变化时回调。页面据此重读列表；版本一致不会回调。
  /// 只有 HTTP 数据源有目录仓库，其他数据源（测试桩）忽略。
  void addDirectoryChangedListener(VoidCallback listener) {
    final source = _source;
    if (source is MSXRwaSpotHttpMarketSource) {
      source.addDirectoryListener(listener);
    }
  }

  void removeDirectoryChangedListener(VoidCallback listener) {
    final source = _source;
    if (source is MSXRwaSpotHttpMarketSource) {
      source.removeDirectoryListener(listener);
    }
  }

  Future<List<MSXQuotaItemModel>> getPlates({
    required String allTabName,
    bool force = false,
  }) async {
    final snapshot = await load(force: force);
    if (snapshot.platesFailed && snapshot.plates.isEmpty) {
      throw snapshot.platesError ?? StateError('RWA现货板块为空');
    }
    return msxRwaSpotPlateTabs(allTabName: allTabName, plates: snapshot.plates);
  }

  /// 按板块取出交易对。全部返回当前资产类型下的可见交易对，其余按 plates 过滤。
  Future<List<MSXSpotQuotaListModel>> getSymbols({
    required String plateId,
    bool force = false,
  }) async {
    final snapshot = await load(force: force);
    final rows = msxRwaSpotQuotaRows(
      configs: snapshot.symbols,
      plateId: plateId,
      tickers: snapshot.tickers,
      openPrices: snapshot.openPrices,
      now: DateTime.now().millisecondsSinceEpoch,
      logoOf: _logo,
      currencyNameOf: _currencyName,
      convertOf: convertQuote,
    );
    return sortRwaSpotQuotaList(rows, MSXQuotaSortTypeEnum.none);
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

  Future<MSXRwaSpotMarketSnapshot> load({bool force = false}) {
    // 范围变了整个快照作废；旧范围的在途请求也不能复用，否则新范围会拿到旧结果。
    final cached = _currentSnapshot();
    final scopeNow = _scopeNow();
    if (_cache.inflightScope != null && _cache.inflightScope != scopeNow) {
      _cache.inflight = null;
      _cache.inflightScope = null;
    }
    if (!force && cached != null) {
      // 快照已装好，但上次后台校验失败：先放出快照，同时在后台重试校验。
      if (_cache.directoryValidationPending) {
        _revalidateDirectory();
      }
      return Future.value(_withLatestDirectory(cached));
    }
    final inflight = _cache.inflight;
    if (!force && inflight != null) {
      return inflight;
    }
    final loading = _fetch(force: force);
    _cache.inflight = loading;
    _cache.inflightScope = scopeNow;
    return loading.whenComplete(() {
      if (identical(_cache.inflight, loading)) {
        _cache.inflight = null;
        _cache.inflightScope = null;
      }
    });
  }

  /// 后台目录版本校验：成功清除待校验状态，失败保持待校验并只记录日志。
  /// 同一时刻只保留一个在途校验，避免连续加载时重复请求。
  Future<void>? _validating;

  Future<void> _validateDirectoryInBackground(
    MSXRwaSpotHttpMarketSource source,
  ) {
    final running = _validating;
    if (running != null) return running;
    final validation = () async {
      final piece = await _capture(() => source.fetchSymbols());
      if (piece.error == null) {
        _cache.directoryValidationPending = false;
      } else {
        _logPiece('RWA现货目录后台校验失败', piece);
      }
    }();
    _validating = validation;
    return validation.whenComplete(() {
      if (identical(_validating, validation)) _validating = null;
    });
  }

  void _revalidateDirectory() {
    final source = _source;
    if (source is! MSXRwaSpotHttpMarketSource) return;
    unawaited(_validateDirectoryInBackground(source));
  }

  MSXRwaSpotMarketSnapshot _withLatestDirectory(
    MSXRwaSpotMarketSnapshot snapshot,
  ) {
    final source = _source;
    if (source is! MSXRwaSpotHttpMarketSource) return snapshot;
    // 交易页可能已更新目录；行情快照保留报价和板块，每次读取时替换币对列表。
    return MSXRwaSpotMarketSnapshot(
      symbols: source.peekSymbols(),
      plates: snapshot.plates,
      tickers: snapshot.tickers,
      openPrices: snapshot.openPrices,
      currencies: snapshot.currencies,
      platesFailed: snapshot.platesFailed,
      platesError: snapshot.platesError,
    );
  }

  /// 交易对、板块、24h、开盘价和币种并行。交易对失败时保留上一份缓存并抛出。
  ///
  /// 本地已有可用目录（内存或落盘快照）且不是强制刷新时，目录版本校验放到后台：
  /// 其余四路到齐就放出快照，页面不必等约 1.5 到 3 秒的版本校验。校验发现版本变化时，
  /// 目录仓库会通知监听者，页面据此重读。没有本地目录或强制刷新仍等完整目录。
  Future<MSXRwaSpotMarketSnapshot> _fetch({required bool force}) async {
    final source = _source;
    final generation = ++_cache.generation;
    // 请求发起时的范围：只用同范围的旧快照做失败兜底，装配完成时范围若已变则不入缓存。
    final requestScope = _scopeNow();
    final previous = _currentSnapshot();
    final progressive = !force &&
        source is MSXRwaSpotHttpMarketSource &&
        source.hasUsableDirectory;
    final Future<_Piece<List<MSXSpotMarketConfig>>> symbolsFuture;
    if (progressive) {
      // 先取本地目录，同时在后台发起版本校验；校验失败只记录，不影响已放出的快照。
      symbolsFuture = Future.value(_Piece(value: source.peekSymbols()));
      _cache.directoryValidationPending = true;
      unawaited(_validateDirectoryInBackground(source));
    } else {
      symbolsFuture = _capture(() => source is MSXRwaSpotHttpMarketSource
          ? source.fetchSymbols(refresh: force)
          : source.fetchSymbols());
    }
    final results = await Future.wait([
      symbolsFuture,
      _capture(_source.fetchPlates),
      _capture(_source.fetchTickers),
      _capture(_source.fetchOpenPrices),
      _capture(_source.fetchCurrencies),
    ]);
    final symbolsResult = results[0] as _Piece<List<MSXSpotMarketConfig>>;
    final platesResult = results[1] as _Piece<List<CexSpotPlate>>;
    final tickersResult = results[2] as _Piece<List<MSXRwaSpotTicker>>;
    final openResult = results[3] as _Piece<List<MSXOpenPriceBean>>;
    final currencyResult = results[4] as _Piece<Map<String, MSXCurrencyConfig>>;
    _logPiece('RWA现货交易对配置失败', symbolsResult);
    _logPiece('RWA现货板块失败', platesResult);
    _logPiece('RWA现货24h行情失败', tickersResult);
    _logPiece('RWA现货开盘价失败', openResult);
    _logPiece('RWA现货币种失败', currencyResult);

    if (symbolsResult.error != null || symbolsResult.value == null) {
      throw symbolsResult.error ?? StateError('RWA现货交易对配置为空');
    }
    final snapshot = MSXRwaSpotMarketSnapshot(
      symbols: symbolsResult.value!,
      plates: platesResult.value ?? previous?.plates ?? const [],
      tickers: tickersResult.value ?? previous?.tickers ?? const [],
      openPrices: openResult.value ?? previous?.openPrices ?? const [],
      currencies: currencyResult.value ?? previous?.currencies ?? const {},
      platesFailed: platesResult.error != null || platesResult.value == null,
      platesError: platesResult.error,
    );
    // 先判断范围，再看是否被后发起的请求取代：范围已变说明这份快照属于旧范围，
    // 即使后发起的请求还没完成，也不能把它当作兜底返回。顺序反过来的话，
    // "范围 A 先完成、范围 B 仍在途中"时 [_currentSnapshot] 可能仍是旧范围数据。
    // 不写入缓存；[load] 会加入范围匹配的在途请求，没有则为当前范围重新发起，
    // 且会先清掉范围不符的旧登记，所以不会等待自己。
    if (requestScope != _scopeNow()) {
      return load();
    }
    // 同范围内后发起的刷新先完成时，丢弃先发起的结果，避免旧行情盖住新行情。
    if (generation != _cache.generation) {
      return _withLatestDirectory(_currentSnapshot() ?? snapshot);
    }
    _cache.snapshot = snapshot;
    _cache.snapshotScope = requestScope;
    logger.i(
      'RWA现货行情加载完成 symbols=${snapshot.symbols.length} plates=${snapshot.plates.length} tickers=${snapshot.tickers.length} openPrices=${snapshot.openPrices.length} currencies=${snapshot.currencies.length}',
    );
    return _withLatestDirectory(snapshot);
  }

  String? _logo(String currency) {
    final custom = _logoOf;
    if (custom != null) {
      return custom(currency);
    }
    return _currencyOf(currency)?.logo;
  }

  String? _currencyName(String currency) {
    final custom = _currencyNameOf;
    if (custom != null) {
      return custom(currency);
    }
    final config = _currencyOf(currency);
    final displayName = config?.displayName;
    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }
    final fullName = config?.fullName;
    if (fullName != null && fullName.isNotEmpty) {
      return fullName;
    }
    return null;
  }

  /// 仅查 RWA 快照；缺失时由列表回退到交易对名称，避免触发普通现货缓存请求。
  MSXCurrencyConfig? _currencyOf(String currency) {
    if (currency.isEmpty) {
      return null;
    }
    return _currentSnapshot()?.currencies[currency.trim().toLowerCase()];
  }
}

/// RWA 现货币种请求：带 includeHidden=true，隐藏币种也要返回，
/// 否则已展示的交易对会因找不到币种配置而缺少 logo 和名称。
Future<dynamic> msxRwaSpotCurrenciesFetch(String? version) =>
    MSXHomeRepository().currencies(
      version: version,
      assetType: msxRwaSpotAssetType,
      includeHidden: true,
      gzip: true,
    );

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

/// 本地排序。取消排序时按权重从高到低，和现货默认顺序一致。
List<MSXSpotQuotaListModel> sortRwaSpotQuotaList(
  List<MSXSpotQuotaListModel> origin,
  MSXQuotaSortTypeEnum type,
) {
  final list = List<MSXSpotQuotaListModel>.from(origin);
  switch (type) {
    case MSXQuotaSortTypeEnum.none:
      list.sort((a, b) => (b.weight ?? 0).compareTo(a.weight ?? 0));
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

double _number(String? value) => double.tryParse(value ?? '') ?? 0;
