import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'msx_rwa_search_items.dart';
import 'msx_search_item_widget.dart';
import 'msx_unified_search_item.dart';

typedef MSXSearchTickerRepoFactory = MSXTickersRepo Function({
  required MSXTickersListener delegate,
  required MSXKlineMarketType type,
  String? scope,
});

/// 搜索页合约行情：共用合约公共连接，普通与 RWA 推送按市场分别缓存。
class MSXSearchFuturesTickers implements MSXTickersListener {
  MSXSearchFuturesTickers({
    required this.onChanged,
    MSXSearchTickerRepoFactory? createRepository,
  }) {
    final create = createRepository ??
        ({required delegate, required type, scope}) =>
            MSXFuturesTickersRepo(delegate: delegate, type: type, scope: scope);
    _repositories = [
      create(delegate: this, type: MSXKlineMarketType.uType),
      // rwaFutures 仍走同一个合约公共 WS；回调类型区分 RWA 和普通合约。
      create(
        delegate: this,
        type: MSXKlineMarketType.rwaFutures,
        scope: msxRwaFuturesTickersScope,
      ),
    ];
  }

  final void Function() onChanged;
  late final List<MSXTickersRepo> _repositories;
  final _prices = <MSXKlineMarketType, Map<String, String>>{};
  final _changes = <MSXKlineMarketType, Map<String, double>>{};
  bool _following = false;
  bool _disposed = false;

  void start() {
    if (_disposed || _following) return;
    _following = true;
    for (final repository in _repositories) {
      repository.startTickerFollow();
    }
  }

  void stop() {
    if (!_following) return;
    _following = false;
    for (final repository in _repositories) {
      repository.stopTickerFollow();
    }
  }

  void dispose() {
    stop();
    _disposed = true;
    _prices.clear();
    _changes.clear();
  }

  /// 搜索响应、切换分类及收藏刷新都叠加最新推送；保留接口的顺序和展示字段。
  List<MSXSearchItemUiData> apply(List<MSXSearchItemUiData> items) => [
        for (final item in items)
          msxApplySearchTickerPrices(
            [item],
            _prices[item.marketType] ?? const {},
            _changes[item.marketType] ?? const {},
          ).single,
      ];

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    if (_disposed ||
        !_following ||
        (type != MSXKlineMarketType.uType &&
            type != MSXKlineMarketType.rwaFutures)) {
      return;
    }
    final prices = _prices.putIfAbsent(type, () => {});
    final changes = _changes.putIfAbsent(type, () => {});
    var changed = false;
    // 增量推送只覆盖有效字段；缺少价格或涨跌幅时保留上次值，不影响其他市场。
    for (final ticker in data) {
      final key =
          (ticker.symbol ?? '').trim().replaceAll('-', '_').toLowerCase();
      if (key.isEmpty) continue;
      final close = ticker.close;
      final price = double.tryParse(close ?? '');
      if (price != null && price.isFinite) {
        final display = msxSearchDisplayPrice(close, type: type);
        if (prices[key] != display) {
          prices[key] = display;
          changed = true;
        }
      }
      final change = double.tryParse(ticker.changeRate ?? '');
      if (change != null && change.isFinite && changes[key] != change) {
        changes[key] = change;
        changed = true;
      }
    }
    if (changed) onChanged();
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    // 此处只处理合约公共行情，现货由搜索页原有订阅独立处理。
  }
}
