import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_favorites_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 麦点文章关联标的自选的单一仓库适配层。
///
/// 四种 coinType 各自对应底层不同的自选体系（RWA 现货、RWA 合约、币币现货、加密货币合约），
/// 但统一对外暴露相同的 symbols/add/remove 接口，并声明自己的 eventPage，
/// 让 Controller 可以把多个 store 当同构集合来管理。
abstract class MSXNewsPointWatchStore {
  MSXNewsPointCoinType get coinType;
  String get eventPage;

  Future<List<String>> symbols();
  Future<void> add(String symbol);
  Future<void> remove(String symbol);

  void notifyChanged();
}

// ---------------------------------------------------------------------------
// 四种默认 Store 实现，symbol 统一为 `klineSymbol()` 格式（`xxx_usdt`），
// 与 K 线页调用各仓库时传入的格式完全一致，保证收藏状态在文章、K 线、
// 自选列表之间互通。
// ---------------------------------------------------------------------------

/// 美股现货自选：复用 RWA 现货自选仓库。
class MSXNewsPointRwaSpotWatchStore implements MSXNewsPointWatchStore {
  final MSXRwaSpotStarRepository _repository;

  MSXNewsPointRwaSpotWatchStore({MSXRwaSpotStarRepository? repository})
      : _repository = repository ?? MSXRwaSpotStarRepository();

  @override
  MSXNewsPointCoinType get coinType => MSXNewsPointCoinType.usStockSpot;

  @override
  String get eventPage => MSXRwaSpotStarRepository.eventPage;

  @override
  Future<List<String>> symbols() => _repository.symbols();

  @override
  Future<void> add(String symbol) => _repository.add(symbol);

  @override
  Future<void> remove(String symbol) => _repository.remove(symbol);

  @override
  void notifyChanged() =>
      eventBus.fire(MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage));
}

/// 美股合约（RWA Futures）自选：复用 RWA 合约自选仓库。
class MSXNewsPointRwaFuturesWatchStore implements MSXNewsPointWatchStore {
  final MSXRwaFuturesStarRepository _repository;

  MSXNewsPointRwaFuturesWatchStore({MSXRwaFuturesStarRepository? repository})
      : _repository = repository ?? MSXRwaFuturesStarRepository();

  @override
  MSXNewsPointCoinType get coinType => MSXNewsPointCoinType.usStockFutures;

  @override
  String get eventPage => MSXRwaFuturesStarRepository.eventPage;

  @override
  Future<List<String>> symbols() => _repository.symbols();

  @override
  Future<void> add(String symbol) => _repository.add(symbol);

  @override
  Future<void> remove(String symbol) => _repository.remove(symbol);

  @override
  void notifyChanged() => eventBus
      .fire(MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage));
}

/// 币币现货自选：走 MSXQuotaRepo.changeOptional / obtainOptionalList。
class MSXNewsPointSpotWatchStore implements MSXNewsPointWatchStore {
  MSXNewsPointSpotWatchStore({MSXQuotaRepo? repo})
      : _repo = repo ?? MSXQuotaRepo();

  final MSXQuotaRepo _repo;
  static const _eventPage = 'spotList';

  @override
  MSXNewsPointCoinType get coinType => MSXNewsPointCoinType.cryptoSpot;

  @override
  String get eventPage => _eventPage;

  @override
  Future<List<String>> symbols() async {
    final list = await _repo.obtainOptionalList();
    return [
      for (final item in list ?? const [])
        if ((item.symbol ?? '').isNotEmpty) item.symbol!,
    ];
  }

  @override
  Future<void> add(String symbol) => _repo.changeOptional(symbol, type: 0);

  @override
  Future<void> remove(String symbol) => _repo.changeOptional(symbol, type: 1);

  @override
  void notifyChanged() => eventBus.fire(MSXCollectEvent(page: _eventPage));
}

/// 加密货币合约自选：走 MSXFuturesFavoritesRepository。
class MSXNewsPointFuturesWatchStore implements MSXNewsPointWatchStore {
  MSXNewsPointFuturesWatchStore({MSXFuturesFavoritesRepository? repo})
      : _repo = repo ?? MSXFuturesFavoritesRepository();

  final MSXFuturesFavoritesRepository _repo;
  static const _eventPage = 'futureList';
  static const _market = MSXKlineMarketType.uType;

  @override
  MSXNewsPointCoinType get coinType => MSXNewsPointCoinType.cryptoFutures;

  @override
  String get eventPage => _eventPage;

  @override
  Future<List<String>> symbols() async {
    final list = await _repo.load(_market);
    return [
      for (final item in list)
        if ((item.symbol ?? '').isNotEmpty) item.symbol!,
    ];
  }

  @override
  Future<void> add(String symbol) => _repo.set(_market, symbol, add: true);

  @override
  Future<void> remove(String symbol) => _repo.set(_market, symbol, add: false);

  @override
  void notifyChanged() => eventBus.fire(MSXCollectEvent(page: _eventPage));
}

// ---------------------------------------------------------------------------
// Controller：管理四种类型的自选状态
// ---------------------------------------------------------------------------

/// 文章关联标的的自选状态
///
/// - 每种 coinType 分发到独立的 [MSXNewsPointWatchStore]，
///   对应项目内各市场已有自选体系；
/// - 每种类型的 watchedKeys 独立维护，避免同名不同类型 symbol 互相污染
///   （例如 BTC 现货 vs BTC 合约都可能存 `btc_usdt`）；
/// - 点击星标先乐观更新界面再提交，失败时回滚；同一标的提交中再次点击被忽略；
/// - 登录/退出登录或其他页面（行情列表、K 线页、自选页）修改任一市场自选后
///   重新读取对应 store；
/// - 自选 symbol 与 K 线页、行情列表一致统一为 `klineSymbol()` 产出的
///   `xxx_usdt` 格式。
class MSXNewsPointWatchController extends GetxController {
  final Map<MSXNewsPointCoinType, MSXNewsPointWatchStore> _stores;

  /// 每种类型的自选 keys 独立维护，key 格式为 `xxx_usdt`。
  final Map<MSXNewsPointCoinType, RxSet<String>> watchedKeys = {
    for (final t in MSXNewsPointCoinType.values) t: <String>{}.obs,
  };

  final Set<String> _pending = {};
  int _ticket = 0;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;
  StreamSubscription<MSXCollectEvent>? _collectSubscription;

  /// 构造函数允许单测注入自定义 store；缺省时四种类型都用默认实现。
  ///
  /// - 传 [stores] 时完全使用传入的 Map（可只包含部分类型）；
  /// - 仅传 [store] 时只处理该 store 对应的 coinType（其余类型 isWatched/toggle 返回 false/null）；
  /// - 都不传时四种类型全部使用默认实现。
  MSXNewsPointWatchController({
    Map<MSXNewsPointCoinType, MSXNewsPointWatchStore>? stores,
    MSXNewsPointWatchStore? store,
  }) : _stores = stores ??
            (store != null
                ? {store.coinType: store}
                : {
                    MSXNewsPointCoinType.usStockSpot:
                        MSXNewsPointRwaSpotWatchStore(),
                    MSXNewsPointCoinType.usStockFutures:
                        MSXNewsPointRwaFuturesWatchStore(),
                    MSXNewsPointCoinType.cryptoSpot:
                        MSXNewsPointSpotWatchStore(),
                    MSXNewsPointCoinType.cryptoFutures:
                        MSXNewsPointFuturesWatchStore(),
                  });

  /// 自选使用的 symbol：复用 K 线页的 `klineSymbol` 规则，
  /// 保证文章详情、K 线页与自选列表之间收藏状态互通。
  static String keyOf(String symbol) => MSXNewsPointHelper.klineSymbol(symbol);

  /// 判断某个标的（原始 symbol + coinType）是否已自选。
  bool isWatched(String symbol, MSXNewsPointCoinType coinType) {
    final key = keyOf(symbol);
    if (key.isEmpty) return false;
    return watchedKeys[coinType]?.contains(key) ?? false;
  }

  /// 读取各类型 store 的自选列表，更新对应的 watchedKeys。
  /// 任一 store 异常时保留该类型已有自选缓存，避免临时网络波动导致星标清空。
  Future<void> load() async {
    final currentTicket = ++_ticket;

    // 每次 load 遍历全部已注册的 store 刷新自选，任一 store 异常保留该类型已有数据
    final Map<MSXNewsPointCoinType, Set<String>> next = {};
    for (final entry in _stores.entries) {
      final type = entry.key;
      final store = entry.value;
      try {
        final symbols = await store.symbols();
        if (currentTicket != _ticket) return;
        next[type] = {
          for (final s in symbols)
            if (keyOf(s).isNotEmpty) keyOf(s),
        };
      } catch (error) {
        // 读取失败时保留已有状态，不更新该类型
        debugPrint(
            'MSXNewsPointWatchController load ${type.name} failed: ${error.runtimeType}');
      }
    }
    if (currentTicket != _ticket) return;
    for (final type in MSXNewsPointCoinType.values) {
      if (next.containsKey(type)) {
        watchedKeys[type]!
          ..clear()
          ..addAll(next[type]!);
      }
    }
  }

  /// 切换自选，返回提交后的自选状态；提交失败返回 null 并回滚界面。
  /// 防重锁结合 coinType 隔离，避免同名不同类型标的（如 BTC 现货与合约）互相阻塞。
  Future<bool?> toggle(String symbol, MSXNewsPointCoinType coinType) async {
    final key = keyOf(symbol);
    final store = _stores[coinType];
    final pendingKey = '${coinType.name}_$key';
    if (key.isEmpty || store == null || _pending.contains(pendingKey)) {
      return null;
    }

    final typeKeys = watchedKeys[coinType]!;
    final willWatch = !typeKeys.contains(key);
    _pending.add(pendingKey);
    // 作废进行中的读取，避免旧列表覆盖本次乐观更新
    _ticket++;
    willWatch ? typeKeys.add(key) : typeKeys.remove(key);

    try {
      if (willWatch) {
        await store.add(key);
      } else {
        await store.remove(key);
      }
      store.notifyChanged();
      return willWatch;
    } catch (error) {
      // 乐观更新失败，回滚
      willWatch ? typeKeys.remove(key) : typeKeys.add(key);
      debugPrint(
          'MSXNewsPointWatchController toggle failed: add=$willWatch, coinType=${coinType.name}, ${error.runtimeType}');
      return null;
    } finally {
      _pending.remove(pendingKey);
    }
  }

  @override
  void onInit() {
    super.onInit();
    _loginSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((_) => load());
    // 任一 market 的自选变化都触发全量 reload，
    // 保证文章详情能正确反映其他市场（现货、合约、RWA）的最新自选状态
    final watchedPages = _stores.values.map((s) => s.eventPage).toSet();
    _collectSubscription = eventBus.on<MSXCollectEvent>().listen((event) {
      if (watchedPages.contains(event.page)) load();
    });
    load();
  }

  @override
  void onClose() {
    _loginSubscription?.cancel();
    _collectSubscription?.cancel();
    super.onClose();
  }
}
