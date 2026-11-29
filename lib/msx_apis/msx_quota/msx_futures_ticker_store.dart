import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

typedef MSXFuturesTickerLoader = Future<List<MSXFuturesTicker>> Function(
    MSXKlineMarketType market);

/// 合约列表共享行情。目录由 MarketDataRepository 管理；这里仅维护公共行情，
/// 按市场隔离 HTTP 快照、WS 增量和订阅通知，不依赖页面或登录状态。
class MSXFuturesTickerStore {
  MSXFuturesTickerStore({
    MSXFuturesTickerLoader? loader,
    MSXRequest? request,
    DateTime Function()? clock,
    this.maxAge = const Duration(seconds: 30),
  })  : _loader = loader ?? ((market) => _fetch(market, request: request)),
        _clock = clock ?? DateTime.now;

  static final instance = MSXFuturesTickerStore();
  final MSXFuturesTickerLoader _loader;
  final DateTime Function() _clock;
  final Duration maxAge;
  final _markets = <MSXKlineMarketType, _MarketTickers>{};

  _MarketTickers _state(MSXKlineMarketType market) =>
      _markets.putIfAbsent(market, _MarketTickers.new);

  static String key(String? symbol) =>
      (symbol ?? '').trim().replaceAll('-', '_').toLowerCase();

  static bool matchesSymbol(String? left, String? right) {
    final normalized = key(left);
    return normalized.isNotEmpty && normalized == key(right);
  }

  static Future<List<MSXFuturesTicker>> _fetch(MSXKlineMarketType market,
      {MSXRequest? request}) async {
    final rwa = market == MSXKlineMarketType.rwaFutures;
    final api = rwa ? 'future-u' : market.futuresMarketKey();
    final path = '/ex/$api/market/public/q/tickers';
    // 不传 assetType 会返回全部品种；U 本位币合约传 0，其他市场保持原请求。
    final assetType = msxFuturesAssetTypeForMarketKey(market.futuresMarketKey());
    final query = {
      'isDelivery': true,
      'isPredict': false,
      if (assetType != null) 'assetType': assetType,
    };
    // RWA 行情快照约 32KB，gzip 后约 7KB；普通合约保持原请求。
    final http = request ?? MSXRequest();
    final result = rwa
        ? await http.getGzipJson(
            path: path,
            queryParameters: query,
            apiErrorHandler: (error) => !kDebugMode,
          )
        : await http.get(
            path: path,
            queryParameters: query,
            apiErrorHandler: (error) => !kDebugMode,
          );
    if (result is! List) throw StateError('Invalid futures ticker snapshot');
    return result
        .map((json) => MSXFuturesTicker.fromJson({
              ...Map<String, dynamic>.from(json as Map),
              if (rwa) 'rp': 'rwa',
            }))
        .toList();
  }

  List<MSXFuturesTicker> peek(MSXKlineMarketType market) =>
      List.unmodifiable(_state(market).values.values);

  Stream<List<MSXFuturesTicker>> changes(MSXKlineMarketType market) =>
      _state(market).changes.stream;

  /// 先给新订阅者回放当前市场快照，再转发该市场的实时变化。
  Stream<List<MSXFuturesTicker>> watch(MSXKlineMarketType market) =>
      Stream.multi((controller) {
        final snapshot = peek(market);
        if (snapshot.isNotEmpty) controller.add(snapshot);
        final subscription = changes(market).listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

  /// 旧 Repository/缓存入口保留失败降级契约；新页面仍通过 load 感知失败并重试。
  /// 失败时不改时间戳或发布空快照，已有行情可继续显示，无缓存时返回 null。
  Future<List<MSXFuturesTickerModel>?> loadLegacy(MSXKlineMarketType market,
      {bool refresh = false}) async {
    List<MSXFuturesTicker> rows;
    try {
      rows = await load(market, refresh: refresh);
    } catch (error) {
      logger.e('合约行情加载失败，沿用缓存 market=${market.name} type=${error.runtimeType}');
      rows = peek(market);
      if (rows.isEmpty) return null;
    }
    return rows.map(legacy).toList();
  }

  /// 有效快照直接复用；所有入口（包括强制刷新）合并同市场在途请求。
  /// HTTP 发出后发生 WS 更新的 symbol 保留实时值，其余按完整快照替换，
  /// 避免旧响应覆盖最新价，同时移除快照中已不存在的交易对。
  Future<List<MSXFuturesTicker>> load(MSXKlineMarketType market,
      {bool refresh = false}) {
    final state = _state(market);
    if (state.pending != null) return state.pending!;
    if (!refresh &&
        state.updated != null &&
        _clock().difference(state.updated!) < maxAge) {
      return Future.value(peek(market));
    }
    final revisions = Map<String, int>.from(state.liveRevisions);
    final request =
        Future<List<MSXFuturesTicker>>.sync(() => _loader(market)).then((rows) {
      final next = <String, MSXFuturesTicker>{};
      for (final row in rows) {
        final symbol = key(row.symbol);
        if (symbol.isNotEmpty) next[symbol] = row;
      }
      for (final entry in state.values.entries) {
        final incoming = next[entry.key];
        final old = entry.value;
        final older = incoming?.timestamp != null &&
            old.timestamp != null &&
            _millis(incoming!.timestamp!) < _millis(old.timestamp!);
        if (older || state.liveRevisions[entry.key] != revisions[entry.key]) {
          next[entry.key] = old;
        }
      }
      state.values = next;
      state.updated = _clock();
      final snapshot = peek(market);
      state.changes.add(snapshot);
      return snapshot;
    }).whenComplete(() => state.pending = null);
    state.pending = request;
    return request;
  }

  /// WS 只合并推送中的交易对，不把局部增量当成完整 HTTP 快照或延长其有效期。
  void update(MSXKlineMarketType market, List<MSXFuturesTicker> rows) {
    final state = _state(market);
    final accepted = <MSXFuturesTicker>[];
    for (final row in rows) {
      final symbol = key(row.symbol);
      if (symbol.isEmpty) continue;
      final previous = state.values[symbol];
      if (previous?.timestamp != null &&
          row.timestamp != null &&
          _millis(row.timestamp!) < _millis(previous!.timestamp!)) {
        continue;
      }
      if (identical(previous, row)) continue;
      state.values[symbol] = row;
      state.liveRevisions[symbol] = (state.liveRevisions[symbol] ?? 0) + 1;
      accepted.add(row);
    }
    if (accepted.isNotEmpty) state.changes.add(List.unmodifiable(accepted));
  }

  static int _millis(int time) => time < 100000000000 ? time * 1000 : time;

  /// 兼容旧列表模型，直接复制十进制字符串，避免重复执行时区涨跌幅换算。
  static MSXFuturesTickerModel legacy(MSXFuturesTicker row) =>
      MSXFuturesTickerModel()
        ..symbol = row.symbol
        ..close = row.close
        ..o = row.open
        ..high = row.high
        ..low = row.low
        ..a = row.quantity
        ..vol = row.volume
        ..rateChange = row.changeRate
        ..time = row.timestamp;
}

class _MarketTickers {
  Map<String, MSXFuturesTicker> values = {};
  final liveRevisions = <String, int>{};
  DateTime? updated;
  Future<List<MSXFuturesTicker>>? pending;
  // 无订阅者时只保留快照；页面销毁时取消其 StreamSubscription。
  final changes =
      StreamController<List<MSXFuturesTicker>>.broadcast(sync: true);
}
