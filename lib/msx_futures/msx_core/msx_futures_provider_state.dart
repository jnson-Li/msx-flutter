import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_coin_adl_model.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_tips_config_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart' show MSXFuturesTrade;

export 'package:msx/msx_futures/msx_core/msx_futures_provider_state_extension.dart';

/// 最近成交独立于 ticker 保存，成交时间用于 HTTP 与 WS 的去重和乱序保护。
class MSXFuturesLatestTrade {
  const MSXFuturesLatestTrade(this.price, this.time);
  final String price;
  final int time;
}

/// HTTP 请求开始时的行情版本；只记录本市场状态，不使用本机时间冒充行情时间。
class MSXFuturesTickerSnapshot {
  const MSXFuturesTickerSnapshot._(this._owner, this._request, this._liveVersions);
  final Object _owner;
  final int _request;
  final Map<String, int> _liveVersions;
}

MSXFuturesPriceModel? _futuresBenchmarkFor(
    Map<String, MSXFuturesPriceModel> quotes, String symbol) {
  final key = symbol.trim();
  return quotes[key] ?? quotes[key.toLowerCase()] ?? quotes[key.toUpperCase()];
}

class MSXFuturesSateNotifier extends StateNotifier<MSXFuturesState> {
  MSXFuturesSateNotifier(MSXKlineMarketType coinType)
      : super(MSXFuturesState.init(coinType));
  /// 每个市场共享持仓对账缓存；账号清理和销毁使在途快照失效。
  final positionSnapshotGuard = MSXFuturesPositionSnapshotGuard();

  Future<bool> refreshPositions(
      Future<List<MSXFuturesPositionModel>> Function() fetch) async {
    var applied = false;
    await positionSnapshotGuard.refresh(
      fetch: fetch,
      isActive: () => mounted,
      apply: (positions) {
        updateAllPositionList(positions);
        applied = true;
      },
    );
    return applied;
  }

  @override
  void dispose() {
    positionSnapshotGuard.invalidate();
    super.dispose();
  }

  final Map<String, int> _tickerLiveVersions = {};
  final Map<String, int> _tickerSnapshotRequests = {};
  int _tickerRequestSequence = 0;

  /// 在发起 HTTP 前捕获版本；同币对 WS 更新和并发快照分别检查，互不误伤。
  MSXFuturesTickerSnapshot beginTickerSnapshot() => MSXFuturesTickerSnapshot._(
      this, ++_tickerRequestSequence, Map.unmodifiable(_tickerLiveVersions));

  // 有可比服务端时间时以时间为准；缺时间时，只保护请求期间更新过的币对。
  // 已接受较晚发起的 HTTP 后，较早请求的无时间响应也不能反向覆盖。
  bool _acceptTickerSnapshot(MSXFuturesTickertModel ticker,
      MSXFuturesTickertModel? old, MSXFuturesTickerSnapshot? request) {
    if (request != null && !identical(request._owner, this)) return false;
    if (old == null) return true;
    if (_isOlderTicker(ticker, old)) return false;
    if (_tickerTime(ticker) > 0 && _tickerTime(old) > 0) return true;
    // 兼容旧调用方：未捕获请求版本时，仍不能证明无时间戳快照足够新。
    if (request == null) return false;
    final key = ticker.s.trim().toLowerCase();
    return (_tickerLiveVersions[key] ?? 0) == (request._liveVersions[key] ?? 0) &&
        request._request >= (_tickerSnapshotRequests[key] ?? 0);
  }

  void _recordTickerUpdate(String symbol, MSXFuturesTickerSnapshot? request) {
    final key = symbol.trim().toLowerCase();
    if (request == null) {
      _tickerLiveVersions[key] = (_tickerLiveVersions[key] ?? 0) + 1;
    } else {
      final previous = _tickerSnapshotRequests[key] ?? 0;
      if (request._request > previous) _tickerSnapshotRequests[key] = request._request;
    }
  }

  // 重置数据
  void clearLastSymbolData(MSXFuturesSymbolModel newSymbolM) {
    final s = state.copyWith(orderSide: state.orderSide);
    if (s.symbolM.symbol == newSymbolM.symbol) {
      return;
    }
    s.triggerPriceInputValue = "";
    s.priceInputFillValue = "";
    s.priceInputValue = "";
    s.isUserClick = false;
    // s.countInputValue = ""; // 不能直接清空, 要更新UI数据
    // s.sliderValue = 0; // 不能直接清空, 要更新UI数据
    // s.isEnabledProfitLoss = false;
    s.isCanPlaceOrder = true;
    if (s.coinType.isUBased == false) {
      s.balanceM = MSXFuturesBalanceModel.fromMap({});
    }
    // 普通合约和 RWA 切换币对均恢复本市场有效缓存，HTTP/WS 到达后再更新。
    final cachedTicker = _cachedTicker(s.allCoinTickersMap, newSymbolM.symbol);
    s.tickerM = cachedTicker != null
        ? MSXFuturesTickertModel.fromMap({
            ...cachedTicker.toMap(), 's': newSymbolM.symbol,
          })
        : MSXFuturesTickertModel.fromMap({});
    s.indexPriceM =
        MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.INDEX);
    s.markPriceM =
        MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.MARK);
    s.fundRateM = MSXFuturesFundRateModel.fromMap({});
    s.symbolLeverList = [];
    s.validCouponList = [];
    // s.futuresPageTypes = MSXJCFuturesPageType.none.defaultSort;
    // 更新
    state = s;
  }

  /// UI数据
  void updateStrategyType(MSXJCAllCoinStrategyType type) {
    state = state.copyWith(strategyType: type);
  }

  void updateOrderSide(MSXPositionDirection side) {
    state = state.copyWith(orderSide: side);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateOrderType(MSXFuturesOrderType type) {
    state = state.copyWith(orderType: type);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateTrackType(MSXJCFuturesTrackType type) {
    state = state.copyWith(trackType: type);
  }

  void updatePriceType(MSXJCCoinSelectedPrice type) {
    state = state.copyWith(priceType: type);
  }

  void updateIsPlanMarketPrice(bool flag) {
    state = state.copyWith(isPlanMarketPrice: flag);
  }

  void updateTriggerPriceInputValue(String value) {
    final price = value.removeGroupingSeparator();
    state = state.copyWith(triggerPriceInputValue: price);
  }

  void updatePriceInputFillValue(String value, bool isUserClick) {
    // final price = state.getFinalStepPrice(value);
    final price =
        state.getFinalStepPrice(value.removeGroupingSeparator() ?? "");
    state = state.copyWith(priceInputFillValue: ""); //清空触发监听事件
    state = state.copyWith(
        priceInputFillValue: price,
        priceInputValue: price,
        isUserClick: isUserClick);
  }

  void updatePriceInputValue(String value) {
    final v = value.removeGroupingSeparator();
    state = state.copyWith(priceInputValue: v);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateCountInputValue(String value) {
    if (state.countInputValue == value) {
      return;
    }
    // 手动输入金额后需退出滑杆模式，否则下单张数仍会优先按旧百分比计算。
    state = state.copyWith(
      countInputValue: value,
      sliderValue: value.trim().isNotEmpty ? 0 : state.sliderValue,
    );
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateUnitType(MSXUnitType unitType) {
    state = state.copyWith(unitType: unitType);
    updateIsShowLiqPrice(false);
  }

  void updateSliderValue(int value) {
    state = state.copyWith(sliderValue: value);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
    if (value > 0) {
      updateCountInputValue("");
    }
  }

  void updateIsEnabledProfitLoss(bool value) {
    state = state.copyWith(isEnabledProfitLoss: value);
  }

  void updateIsSelectedActivatePrice(bool value) {
    state = state.copyWith(isSelectedActivatePrice: value);
  }

  void updateCallbackVal(String value) {
    state = state.copyWith(callbackVal: value);
  }

  void updateActivationPrice(String value) {
    state = state.copyWith(activationPrice: value);
  }

  void updateActivationPriceType(MSXJCCoinSelectedPrice value) {
    state = state.copyWith(activationPriceType: value);
  }

  void updateIsCanPlaceOrder(bool value) {
    state = state.copyWith(isCanPlaceOrder: value);
  }

  /// Biz数据
  /// [complete] 为 true 表示本市场全量配置刚从网络加载成功；为 false 表示来自本地缓存等
  /// 不完整来源；不传时沿用原标记（其他页面写入的同源网络快照）。空列表一律视为未就绪。
  /// 可用余额只在配置完整时才跳过列表中不存在的仓位，避免冷启动时漏算其他仓位亏损。
  void updateAllSymbolList(List<MSXFuturesSymbolModel> list, {bool? complete}) {
    state = state.copyWith(
      allSymbolList: list,
      allSymbolListComplete:
          list.isNotEmpty && (complete ?? state.allSymbolListComplete),
    );
  }

  void updateAllLeverList(List<MSXFuturesLeverageResult> list) {
    state = state.copyWith(allLeverList: list);
  }

  void updateSymbol(MSXFuturesSymbolModel model) {
    state = state.copyWith(symbolM: model);
  }

  /// 切换成功后同步空仓配置；全币对设置只更新明确支持目标类型的币对，
  /// 不修改杠杆、其他市场或持仓。后续查询持仓和账户模式仍以服务端为准。
  void applyMarginTypeChange({
    required String symbol,
    required String positionType,
    required bool allSymbols,
  }) {
    MSXFuturesSymbolModel update(MSXFuturesSymbolModel model) {
      if ((!allSymbols && model.symbol != symbol) ||
          !model.supportsPositionType(positionType)) {
        return model;
      }
      return MSXFuturesSymbolModel.fromMap({
        ...model.toMap(),
        'initPositionType': positionType,
      });
    }

    state = state.copyWith(
      symbolM: update(state.symbolM),
      allSymbolList: state.allSymbolList.map(update).toList(),
    );
  }

  /// 调整杠杆成功后同步本地展示（无持仓时页面读 initLeverage）
  void applyLeverageChange({
    required String symbol,
    required int leverage,
    required String positionSide,
    String? positionType,
    bool isSimpleMode = false,
  }) {
    MSXFuturesSymbolModel updateSymbolInit(MSXFuturesSymbolModel model) {
      final map = model.toMap();
      map['initLeverage'] = leverage;
      if (positionType != null) {
        map['initPositionType'] = positionType;
      }
      return MSXFuturesSymbolModel.fromMap(map);
    }

    final nextSymbol = state.symbolM.symbol.toLowerCase() == symbol.toLowerCase()
        ? updateSymbolInit(state.symbolM)
        : null;

    final nextSymbolList = [
      for (final item in state.allSymbolList)
        if (item.symbol.toLowerCase() == symbol.toLowerCase())
          updateSymbolInit(item)
        else
          item
    ];

    final nextPositions = [
      for (final item in state.allPositionList)
        if (item.symbol.toLowerCase() == symbol.toLowerCase() &&
            item.welfareAccount == false &&
            (isSimpleMode || item.positionSide == positionSide))
          item
            ..leverage = leverage
            ..positionType = positionType ?? item.positionType
        else
          item
    ];

    state = state.copyWith(
      symbolM: nextSymbol,
      allSymbolList: nextSymbolList,
      allPositionList: nextPositions,
    );
  }

  void updateBalanceModelList(List<MSXFuturesBalanceModel> list) {
    if (list.isEmpty) {
      return;
    }
    state = state.copyWith(balanceModelList: list);
  }

  /// 全量快照替换旧余额和详情兜底，同轮有效详情优先于列表中的同币种记录。
  void applyTradingBalanceSnapshot(
    List<MSXFuturesBalanceModel> balances, {
    required String? coin,
    MSXFuturesBalanceModel? detail,
  }) {
    final key = coin?.toLowerCase();
    final selected = detail ??
        balances.firstWhereOrNull((item) => item.coin.toLowerCase() == key);
    state = state.copyWith(
      balanceM: selected ?? MSXFuturesBalanceModel.fromMap({}),
      balanceModelList: [
        for (final item in balances)
          if (detail == null || item.coin.toLowerCase() != key) item,
        if (detail != null) detail,
      ],
      failedTradingBalanceCoins: const {},
    );
  }

  /// 单币详情成功但没有余额时，仅清理对应结算币的缓存和详情兜底。
  void clearTradingCoinBalance(String coin) {
    final key = coin.toLowerCase();
    state = state.copyWith(
      balanceM: state.balanceM.coin.toLowerCase() == key
          ? MSXFuturesBalanceModel.fromMap({})
          : state.balanceM,
      balanceModelList: [
        for (final item in state.balanceModelList)
          if (item.coin.toLowerCase() != key) item,
      ],
      failedTradingBalanceCoins: {...state.failedTradingBalanceCoins}
        ..remove(key),
    );
  }

  void markTradingBalanceRefreshFailed(String coin) {
    final key = coin.toLowerCase();
    if (state.failedTradingBalanceCoins.contains(key)) return;
    state = state.copyWith(
      failedTradingBalanceCoins: {...state.failedTradingBalanceCoins, key},
    );
  }

  /// 账号身份变化时清理账号私有数据，避免新账号请求完成前展示旧账号信息。
  void clearAccountScopedData() {
    positionSnapshotGuard.invalidate();
    state = state.copyWith(
      balanceM: MSXFuturesBalanceModel.fromMap({}),
      balanceModelList: [],
      failedTradingBalanceCoins: const {},
      allPositionList: [],
      allLimitMarketEntrustList: [],
      allStopPLEntrustList: [],
      allPlanEntrustList: [],
      allTrackOrdersList: [],
      staleCurrentOrderKinds: const {},
      stepRateM: MSXFuturesUserStepRateModel.fromMap({}),
      validCouponList: [],
      bonusCongList: [],
      positionAdlList: [],
      profileInfoM: MSXProfileInfo.fromJson({}),
      futuresPageTypes: MSXJCFuturesPageType.none.defaultSort,
    );
  }

  void updateBalanceM(MSXFuturesBalanceModel balanceM) {
    final key = balanceM.coin.toLowerCase();
    final index = state.balanceModelList.indexWhere(
        (e) => e.coin.toLowerCase() == key);
    final list = state.balanceModelList
        .map((e) => MSXFuturesBalanceModel.fromMap(e.toMap()))
        .toList();
    if (index != -1) {
      list[index] = balanceM;
    } else {
      list.add(balanceM);
    }
    state = state.copyWith(
      balanceM: balanceM,
      balanceModelList: list,
      failedTradingBalanceCoins: state.failedTradingBalanceCoins.contains(key)
          ? ({...state.failedTradingBalanceCoins}..remove(key))
          : state.failedTradingBalanceCoins,
    );
  }

  // 合约只接收当前币对的正数价格，空值和较旧时间戳不能清空或回退有效行情。
  // 市场隔离由各自的 StateNotifier 保证，币对只规范大小写，不猜测别名。
  bool _isValidTicker(MSXFuturesTickertModel m) =>
      m.s.trim().isNotEmpty &&
      (Decimal.tryParse(m.c) ?? Decimal.zero) > Decimal.zero;

  double _tickerTime(MSXFuturesTickertModel m) {
    if (!m.t.isFinite || m.t <= 0) return 0;
    return m.t < 100000000000 ? m.t * 1000 : m.t;
  }

  bool _isOlderTicker(MSXFuturesTickertModel m, MSXFuturesTickertModel old) =>
      _tickerTime(m) > 0 && _tickerTime(old) > 0 &&
      _tickerTime(m) < _tickerTime(old);

  // 保留原有缓存键的公开契约；先精确查找，再兼容大小写与首尾空白。
  // 无效记录不能作为切换币对或全量快照的兜底价格。
  MSXFuturesTickertModel? _cachedTicker(
      Map<String, MSXFuturesTickertModel> map, String symbol) {
    final key = symbol.trim().toLowerCase();
    final exact = map[symbol] ?? map[key];
    MSXFuturesTickertModel? result = exact != null && _isValidTicker(exact) &&
        exact.s.trim().toLowerCase() == key ? exact : null;
    for (final ticker in map.values) {
      if (ticker.s.trim().toLowerCase() == key && _isValidTicker(ticker)) {
        if (result == null || _isOlderTicker(result, ticker)) result = ticker;
      }
    }
    return result;
  }

  bool updateTicker(MSXFuturesTickertModel m,
      {MSXFuturesTickerSnapshot? snapshotRequest}) {
    final symbol = state.symbolM.symbol;
    if (!_isValidTicker(m) ||
        m.s.trim().toLowerCase() != symbol.trim().toLowerCase()) {
      return false;
    }
    if (_isValidTicker(state.tickerM) && _isOlderTicker(m, state.tickerM)) {
      return false;
    }
    // 全量 WS 可能先更新持仓价格缓存，晚到的单币快照不能把该缓存回写为旧值。
    final cached = _cachedTicker(state.allCoinTickersMap, symbol);
    if (cached != null && _isOlderTicker(m, cached)) return false;
    if (snapshotRequest != null &&
        (!_acceptTickerSnapshot(m, cached, snapshotRequest) ||
            !_acceptTickerSnapshot(m,
                _isValidTicker(state.tickerM) ? state.tickerM : null, snapshotRequest))) {
      return false;
    }
    _recordTickerUpdate(symbol, snapshotRequest);
    m = MSXFuturesTickertModel.fromMap({...m.toMap(), 's': symbol});
    var dic = <String, MSXFuturesTickertModel>{};
    dic.addAll(state.allCoinTickersMap);
    dic[state.coinType == MSXKlineMarketType.rwaFutures
        ? m.s.trim().toLowerCase() : m.s] = m;
    state = state.copyWith(allCoinTickersMap: dic);
    state = state.copyWith(tickerM: m);
    return true;
  }

  // HTTP 列表按成交时间选最新一笔，不能假设接口排序；WS 与 HTTP 共用正数价格、
  // 币对和时间校验。快照同时间不覆盖已接收数据，未知时间不冒充最新成交。
  bool updateLatestTrades(List<MSXFuturesTrade> trades,
      {bool snapshot = false, String? positionSymbol}) {
    // 非当前持仓也需要成交快照兜底；仍按显式币对和成交时间隔离缓存。
    final symbol = (positionSymbol ?? state.symbolM.symbol).trim().toLowerCase();
    if (symbol.isEmpty) return false;
    final previous = state.latestTrades[symbol];
    MSXFuturesLatestTrade? candidate;
    for (final trade in trades) {
      if (trade.symbol?.trim().toLowerCase() != symbol) continue;
      final price = trade.price?.trim() ?? '';
      final rawTime = trade.time ?? 0;
      if ((Decimal.tryParse(price) ?? Decimal.zero) <= Decimal.zero || rawTime <= 0) {
        continue;
      }
      final time = rawTime < 100000000000 ? rawTime * 1000 : rawTime;
      if (candidate == null || time > candidate.time) {
        candidate = MSXFuturesLatestTrade(price, time);
      }
    }
    if (candidate == null ||
        (previous != null && (candidate.time < previous.time ||
            (candidate.time == previous.time &&
                (snapshot || candidate.price == previous.price))))) {
      return false;
    }
    state = state.copyWith(latestTrades: {
      ...state.latestTrades, symbol: candidate,
    });
    return true;
  }

  void updateMarkPrice(MSXFuturesPriceModel m, {
    Map<String, MSXFuturesPriceModel>? snapshotBase,
  }) {
    updateAllMarkPriceList([m], snapshotBase: snapshotBase);
    final accepted = state.markPriceFor(m.s);
    if (accepted != null) state = state.copyWith(markPriceM: accepted);
  }

  void updateIndexPrice(MSXFuturesPriceModel m, {
    Map<String, MSXFuturesPriceModel>? snapshotBase,
  }) {
    updateAllIndexPriceList([m], snapshotBase: snapshotBase);
    final accepted = state.indexPriceFor(m.s);
    if (accepted != null) state = state.copyWith(indexPriceM: accepted);
  }

  void updateStepRateM(MSXFuturesUserStepRateModel m) {
    state = state.copyWith(stepRateM: m);
  }

  void updateFundRateM(MSXFuturesFundRateModel m) {
    state = state.copyWith(fundRateM: m);
  }

  void updateProfileInfo(MSXProfileInfo model) {
    state = state.copyWith(profileInfoM: model);
  }

  void updateSymbolLeverList(List<MSXFuturesLeverageModel> list) {
    state = state.copyWith(symbolLeverList: list);
  }

  void updateValidCouponList(List<MSXFuturesCouponModel> list) {
    state = state.copyWith(validCouponList: list);
  }

  void updateBonusConfigList(List<MSXFuturesBounsConfigModel> list) {
    state = state.copyWith(bonusCongList: list);
  }

  void updateAllPositionList(List<MSXFuturesPositionModel> list) {
    state = state.copyWith(allPositionList: list);
  }

  void updateAllLimitMarketEntrustList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allLimitMarketEntrustList: list);
  }

  void updateAllStopPLEntrustList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allStopPLEntrustList: list);
  }

  void updateAllPlanEntrustList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allPlanEntrustList: list);
  }

  void updateAllTrackOrdersList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allTrackOrdersList: list);
  }

  void setCurrentOrdersStale(MSXFuturesEntrustTabType kind, bool stale) {
    final previous = state.staleCurrentOrderKinds;
    if (previous.contains(kind) == stale) return;
    final updated = {...previous};
    if (stale) {
      updated.add(kind);
    } else {
      updated.remove(kind);
    }
    state = state.copyWith(staleCurrentOrderKinds: Set.unmodifiable(updated));
  }

  void updatePositionAdlList(List<MSXJCFuturesCoinAdlModel> list) {
    state = state.copyWith(positionAdlList: list);
  }

  void updateAllCoinTickerList(List<MSXFuturesTickertModel> list,
      {bool snapshot = true, MSXFuturesTickerSnapshot? snapshotRequest}) {
    // HTTP 携带请求起始版本：无时间戳且期间未更新的币对允许刷新。
    // WS 不经过 HTTP 并发保护；服务端时间更旧的数据始终拒绝。
    // 仅在当前单币价格缺失时提升缓存，不使用其他币对或标记价冒充成交价。
    final map = {...state.allCoinTickersMap};
    // 为批量合并建立临时索引，避免每条 ticker 都遍历整个缓存。
    final indexed = <String, MSXFuturesTickertModel>{};
    for (final ticker in map.values) {
      if (!_isValidTicker(ticker)) continue;
      final key = ticker.s.trim().toLowerCase();
      final old = indexed[key];
      if (old == null || _isOlderTicker(old, ticker)) indexed[key] = ticker;
    }
    for (final ticker in list) {
      if (!_isValidTicker(ticker)) continue;
      final key = state.coinType == MSXKlineMarketType.rwaFutures
          ? ticker.s.trim().toLowerCase() : ticker.s;
      final normalizedSymbol = ticker.s.trim().toLowerCase();
      final old = indexed[normalizedSymbol];
      if (snapshot
          ? !_acceptTickerSnapshot(ticker, old, snapshotRequest)
          : old != null && _isOlderTicker(ticker, old)) {
        continue;
      }
      _recordTickerUpdate(ticker.s, snapshot ? snapshotRequest : null);
      map[key] = ticker;
      indexed[normalizedSymbol] = ticker;
    }
    state = state.copyWith(allCoinTickersMap: map);
    final cached = _cachedTicker(map, state.symbolM.symbol);
    if (!_isValidTicker(state.tickerM) && cached != null) {
      // 缓存提升不属于新的 WS 事件，不额外推进实时版本。
      state = state.copyWith(tickerM: MSXFuturesTickertModel.fromMap({
        ...cached.toMap(), 's': state.symbolM.symbol,
      }));
    }
  }

  void updateAllCoinTicker(MSXFuturesTickertModel model) {
    // 抽屉的单条行情来自 WS，不能误按 HTTP 快照拦截缺时间戳的更新。
    updateAllCoinTickerList([model], snapshot: false);
  }

  Map<String, MSXFuturesPriceModel> beginBenchmarkSnapshot({required bool mark}) =>
      mark ? state.allMarkPriceMap : state.allIndexPriceMap;

  void updateAllIndexPriceList(List<MSXFuturesPriceModel> list, {
    Map<String, MSXFuturesPriceModel>? snapshotBase,
  }) {
    final previous = state.allIndexPriceMap;
    final next = _mergeBenchmarks(previous, list, snapshotBase);
    if (!identical(previous, next)) state = state.copyWith(allIndexPriceMap: next);
  }

  void updateAllMarkPriceList(List<MSXFuturesPriceModel> list, {
    Map<String, MSXFuturesPriceModel>? snapshotBase,
  }) {
    final previous = state.allMarkPriceMap;
    final next = _mergeBenchmarks(previous, list, snapshotBase);
    if (!identical(previous, next)) state = state.copyWith(allMarkPriceMap: next);
  }

  Map<String, MSXFuturesPriceModel> _mergeBenchmarks(
      Map<String, MSXFuturesPriceModel> previous,
      List<MSXFuturesPriceModel> incoming,
      Map<String, MSXFuturesPriceModel>? snapshotBase) {
    var result = previous;
    for (final price in incoming) {
      final symbol = price.s.trim();
      if (symbol.isEmpty || (Decimal.tryParse(price.p) ?? Decimal.zero) <= Decimal.zero) {
        continue;
      }
      final key = [symbol, symbol.toLowerCase(), symbol.toUpperCase()]
          .firstWhere(result.containsKey, orElse: () => symbol);
      final old = result[key];
      final oldTimestamp = old?.latestKnownTimestamp ?? 0;
      final timestamped = price.t > 0;
      if (timestamped && price.t < oldTimestamp) continue;
      if (snapshotBase != null) {
        // 同时刻保留现有推送。无时间戳时只接受请求期间未变动的币对。
        if (timestamped && price.t == oldTimestamp) continue;
        if (!identical(previous[key], snapshotBase[key]) &&
            (!timestamped || (old?.t ?? 0) <= 0)) {
          continue;
        }
      }
      if (identical(result, previous)) result = {...previous};
      result[key] = !timestamped && oldTimestamp > 0
          ? price.copyWith(previousTimestamp: oldTimestamp)
          : price;
    }
    return result;
  }

  void updateOptionalList(List<String> list) {
    state = state.copyWith(optionalList: list);
  }

  // void updatePlateList(List<MSXPlateConfig> list) {
  //   state = state.copyWith(plateList: list);
  // }
  void updateTrackEntrust(MSXFuturesOrderModel model) {
    state = state.copyWith(trackEntrust: model);
  }

  void updateIsShowLiqPrice(bool isShow) {
    state = state.copyWith(isShowLiqPrice: isShow);
  }

  // List<MSXJCFuturesPageType> futuresPageTypes
  void updateFuturesPageTypes(List<MSXJCFuturesPageType> futuresPageTypes) {
    state = state.copyWith(futuresPageTypes: futuresPageTypes);
  }

  // 更新市场提示配置
  void updateMarketTipsConfig(MSXFuturesMarketTipsConfigModel model) {
    state = state.copyWith(marketTipsConfig: model);
  }
}

class MSXFuturesState {
  MSXFuturesState.init(this.coinType) {
    // 保持 U 本位默认按币数量展示；用户可在单位设置中主动切换为张。
    unitType = coinType.isUBased ? MSXUnitType.amount : MSXUnitType.cont;
  }

  /// UI数据
  // 合约类型
  MSXKlineMarketType coinType = MSXKlineMarketType.uType;
  // 开仓/平仓
  MSXPositionDirection orderSide = MSXPositionDirection.OPEN;
  // 订单种类（默认市价单）
  MSXFuturesOrderType orderType = MSXFuturesOrderType.MARKET;
  // 跟踪委托的比例或者价距
  MSXJCFuturesTrackType trackType = MSXJCFuturesTrackType.ratio;
  // 订单策略
  MSXJCAllCoinStrategyType strategyType = MSXJCAllCoinStrategyType.gtc;
  // 触发价类型
  MSXJCCoinSelectedPrice priceType = MSXJCCoinSelectedPrice.NEW;
  // 计划单是否为市价
  bool isPlanMarketPrice = true;
  // 触发价输入框值
  String triggerPriceInputValue = "";
  // 价格输入框填充值 (点击最新/标记价格填充)
  String priceInputFillValue = "";
  // 价格输入框值
  String priceInputValue = "";
  // 数量输入框值
  String countInputValue = "";
  // 价格填充是不是用户点击的
  bool isUserClick = false;
  // 数量单位类型
  MSXUnitType unitType = MSXUnitType.cont;
  // 滑动条的值
  int sliderValue = 0;
  // 盘口显示类型
  MSXFuturesDepthShowType depthShowType = MSXFuturesDepthShowType.both;
  // 盘口显示价格精度
  // int depthShowPircePrecision = 4;
  // 开启/关闭止盈止损
  bool isEnabledProfitLoss = false;
  // 是否选择了激活价格
  bool isSelectedActivatePrice = false;
  // 回调幅度配置值,大于0
  String callbackVal = "";
  // 激活价格,非必填
  String activationPrice = "";
  // 激活价格的触发价格类型
  MSXJCCoinSelectedPrice activationPriceType = MSXJCCoinSelectedPrice.NEW;

  /// 是否可以下单（默认可以下单）
  bool isCanPlaceOrder = true;

  /// Biz数据
  // 原生所有交易对列表
  List<MSXFuturesSymbolModel> allSymbolList = [];
  // 交易对列表是否为本市场网络加载成功的完整配置，缓存或空列表为 false
  bool allSymbolListComplete = false;
  // 所有交易对杠杆分层数据
  List<MSXFuturesLeverageResult> allLeverList = [];

  // 交易对Model（当前选中）
  MSXFuturesSymbolModel symbolM = MSXFuturesSymbolModel.fromMap({});
  // 交易对余额
  MSXFuturesBalanceModel balanceM = MSXFuturesBalanceModel.fromMap({});
  // 交易对行情（最新价格）
  MSXFuturesTickertModel tickerM = MSXFuturesTickertModel.fromMap({});
  Map<String, MSXFuturesLatestTrade> latestTrades = const {};

  MSXFuturesPriceModel? markPriceFor(String symbol) =>
      _futuresBenchmarkFor(allMarkPriceMap, symbol);

  MSXFuturesPriceModel? indexPriceFor(String symbol) =>
      _futuresBenchmarkFor(allIndexPriceMap, symbol);

  /// 交易页面/交互使用：当前币对最近成交优先，缺失时回退 ticker。
  String get latestTradeOrTickerPrice =>
      latestTradeOrTickerPriceFor(symbolM.symbol);

  String latestTradeOrTickerPriceFor(String symbol) {
    final key = symbol.trim().toLowerCase();
    final trade = latestTrades[key];
    // 其他持仓币对不使用可能过期的最近成交缓存，优先读取持续更新的 ticker。
    if (key == symbolM.symbol.trim().toLowerCase() && trade != null) return trade.price;
    final tickerPrice = tickerLastPriceFor(symbol);
    return tickerPrice.isNotEmpty ? tickerPrice : trade?.price ?? '';
  }

  /// 可用余额估算使用：只读全市场 ticker 快照，不回退最近成交或单币行情。
  String balanceTickerPriceFor(String symbol) {
    final key = symbol.trim().toLowerCase();
    final ticker = allCoinTickersMap[symbol] ?? allCoinTickersMap[key];
    return _validTickerLastPrice(ticker, key);
  }

  /// 普通行情回退：当前币对 tickerM 优先，其他币对读全量 ticker 缓存。
  String tickerLastPriceFor(String symbol) {
    final key = symbol.trim().toLowerCase();
    final current = _validTickerLastPrice(tickerM, key);
    if (current.isNotEmpty && tickerM.s.trim().toLowerCase() == key) return current;
    final cached = allCoinTickersMap[symbol] ?? allCoinTickersMap[key];
    return _validTickerLastPrice(cached, key);
  }

  String _validTickerLastPrice(MSXFuturesTickertModel? ticker, String key) {
    if (ticker == null || ticker.s.trim().toLowerCase() != key ||
        (Decimal.tryParse(ticker.c) ?? Decimal.zero) <= Decimal.zero) {
      return '';
    }
    return ticker.c;
  }
  // 指数价格
  MSXFuturesPriceModel indexPriceM =
      MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.INDEX);
  // 标记价格
  MSXFuturesPriceModel markPriceM =
      MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.MARK);
  // 阶梯费率
  MSXFuturesUserStepRateModel stepRateM = MSXFuturesUserStepRateModel.fromMap({});
  // 资金费率
  MSXFuturesFundRateModel fundRateM = MSXFuturesFundRateModel.fromMap({});
  // 持仓列表数据（所有交易对）
  List<MSXFuturesPositionModel> allPositionList = [];
  // 当前限价/市价委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allLimitMarketEntrustList = [];
  // 当前止盈止损委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allStopPLEntrustList = [];
  // 当前计划委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allPlanEntrustList = [];
  // 当前跟踪委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allTrackOrdersList = [];
  Set<MSXFuturesEntrustTabType> staleCurrentOrderKinds = const {};
  // 杠杆分层数据（当前选中交易对）
  List<MSXFuturesLeverageModel> symbolLeverList = [];
  // 可用优惠券列表 （当前选中交易对）
  List<MSXFuturesCouponModel> validCouponList = [];
  // 体验金配置
  List<MSXFuturesBounsConfigModel> bonusCongList = [];
  // ADL信息（自动减仓）
  List<MSXJCFuturesCoinAdlModel> positionAdlList = [];
  // 所有行情列表(取最新价格)
  Map<String, MSXFuturesTickertModel> allCoinTickersMap = {};
  // 所有标记价格
  Map<String, MSXFuturesPriceModel> allMarkPriceMap = {};
  // 所有指数价格
  Map<String, MSXFuturesPriceModel> allIndexPriceMap = {};
  // 自选列表
  List<String> optionalList = [];
  // 用户信息
  MSXProfileInfo profileInfoM = MSXProfileInfo.fromJson({});
  // 是否是自选
  bool get isOptional {
    if (optionalList.contains(symbolM.symbol)) {
      return true;
    }
    return false;
  }

  /// 用户资金列表
  List<MSXFuturesBalanceModel> balanceModelList = [];
  Set<String> failedTradingBalanceCoins = const {};

  /// 侧边栏分区列表
  // List<MSXPlateConfig> plateList = [];
  /// 跟踪委托
  MSXFuturesOrderModel trackEntrust = MSXFuturesOrderModel.fromMap({});
  // 是否显示预估强平价格
  bool isShowLiqPrice = false;
  //
  List<MSXJCFuturesPageType> futuresPageTypes = MSXJCFuturesPageType.none.defaultSort;
  // 市场提示配置
  MSXFuturesMarketTipsConfigModel marketTipsConfig =
      MSXFuturesMarketTipsConfigModel.fromMap({});

  MSXFuturesState({
    required this.coinType,
    required this.orderSide,
    required this.orderType,
    required this.trackType,
    required this.strategyType,
    required this.priceType,
    required this.isPlanMarketPrice,
    required this.triggerPriceInputValue,
    required this.priceInputFillValue,
    required this.priceInputValue,
    required this.countInputValue,
    required this.isUserClick,
    required this.unitType,
    required this.sliderValue,
    required this.depthShowType,
    // required this.depthShowPircePrecision,
    required this.isEnabledProfitLoss,
    required this.isSelectedActivatePrice,
    required this.callbackVal,
    required this.activationPrice,
    required this.activationPriceType,
    required this.isCanPlaceOrder,
    required this.allSymbolList,
    this.allSymbolListComplete = false,
    required this.allLeverList,
    required this.symbolM,
    required this.balanceM,
    required this.tickerM,
    this.latestTrades = const {},
    required this.indexPriceM,
    required this.markPriceM,
    required this.stepRateM,
    required this.fundRateM,
    required this.allPositionList,
    required this.allLimitMarketEntrustList,
    required this.allStopPLEntrustList,
    required this.allPlanEntrustList,
    required this.allTrackOrdersList,
    this.staleCurrentOrderKinds = const {},
    required this.symbolLeverList,
    required this.validCouponList,
    required this.bonusCongList,
    required this.positionAdlList,
    required this.allCoinTickersMap,
    required this.allMarkPriceMap,
    required this.allIndexPriceMap,
    required this.optionalList,
    required this.profileInfoM,
    required this.balanceModelList,
    this.failedTradingBalanceCoins = const {},
    required this.trackEntrust,
    required this.isShowLiqPrice,
    // required this.plateList,
    required this.futuresPageTypes,
    required this.marketTipsConfig,
  });

  MSXFuturesState copyWith({
    MSXKlineMarketType? coinType,
    MSXPositionDirection? orderSide,
    MSXFuturesOrderType? orderType,
    MSXJCFuturesTrackType? trackType,
    MSXJCAllCoinStrategyType? strategyType,
    MSXJCCoinSelectedPrice? priceType,
    bool? isPlanMarketPrice,
    String? triggerPriceInputValue,
    String? priceInputFillValue,
    String? priceInputValue,
    String? countInputValue,
    bool? isUserClick,
    MSXUnitType? unitType,
    int? sliderValue,
    MSXFuturesDepthShowType? depthShowType,
    // int? depthShowPircePrecision,
    bool? isEnabledProfitLoss,
    bool? isSelectedActivatePrice,
    String? callbackVal,
    String? activationPrice,
    MSXJCCoinSelectedPrice? activationPriceType,
    bool? isCanPlaceOrder,
    List<MSXFuturesSymbolModel>? allSymbolList,
    bool? allSymbolListComplete,
    List<MSXFuturesLeverageResult>? allLeverList,
    MSXFuturesSymbolModel? symbolM,
    MSXFuturesBalanceModel? balanceM,
    MSXFuturesTickertModel? tickerM,
    Map<String, MSXFuturesLatestTrade>? latestTrades,
    MSXFuturesPriceModel? indexPriceM,
    MSXFuturesPriceModel? markPriceM,
    MSXFuturesUserStepRateModel? stepRateM,
    MSXFuturesFundRateModel? fundRateM,
    List<MSXFuturesPositionModel>? allPositionList,
    List<MSXFuturesOrderModel>? allLimitMarketEntrustList,
    List<MSXFuturesOrderModel>? allStopPLEntrustList,
    List<MSXFuturesOrderModel>? allPlanEntrustList,
    List<MSXFuturesOrderModel>? allTrackOrdersList,
    Set<MSXFuturesEntrustTabType>? staleCurrentOrderKinds,
    List<MSXFuturesOrderModel>? allEntrustList,
    List<MSXFuturesLeverageModel>? symbolLeverList,
    List<MSXFuturesCouponModel>? validCouponList,
    List<MSXFuturesBounsConfigModel>? bonusCongList,
    List<MSXJCFuturesCoinAdlModel>? positionAdlList,
    Map<String, MSXFuturesTickertModel>? allCoinTickersMap,
    Map<String, MSXFuturesPriceModel>? allMarkPriceMap,
    Map<String, MSXFuturesPriceModel>? allIndexPriceMap,
    List<String>? optionalList,
    MSXProfileInfo? profileInfoM,
    List<MSXFuturesBalanceModel>? balanceModelList,
    Set<String>? failedTradingBalanceCoins,
    MSXFuturesOrderModel? trackEntrust,
    bool? isShowLiqPrice,
    // List<MSXPlateConfig>? plateList,
    List<MSXJCFuturesPageType>? futuresPageTypes,
    MSXFuturesMarketTipsConfigModel? marketTipsConfig,
  }) {
    return MSXFuturesState(
      coinType: coinType ?? this.coinType,
      orderSide: orderSide ?? this.orderSide,
      orderType: orderType ?? this.orderType,
      trackType: trackType ?? this.trackType,
      strategyType: strategyType ?? this.strategyType,
      priceType: priceType ?? this.priceType,
      isPlanMarketPrice: isPlanMarketPrice ?? this.isPlanMarketPrice,
      triggerPriceInputValue:
          triggerPriceInputValue ?? this.triggerPriceInputValue,
      priceInputFillValue: priceInputFillValue ?? this.priceInputFillValue,
      priceInputValue: priceInputValue ?? this.priceInputValue,
      countInputValue: countInputValue ?? this.countInputValue,
      isUserClick: isUserClick ?? this.isUserClick,
      unitType: unitType ?? this.unitType,
      sliderValue: sliderValue ?? this.sliderValue,
      depthShowType: depthShowType ?? this.depthShowType,
      // depthShowPircePrecision: depthShowPircePrecision ?? this.depthShowPircePrecision,
      isEnabledProfitLoss: isEnabledProfitLoss ?? this.isEnabledProfitLoss,
      isSelectedActivatePrice:
          isSelectedActivatePrice ?? this.isSelectedActivatePrice,
      callbackVal: callbackVal ?? this.callbackVal,
      activationPrice: activationPrice ?? this.activationPrice,
      activationPriceType: activationPriceType ?? this.activationPriceType,
      isCanPlaceOrder: isCanPlaceOrder ?? this.isCanPlaceOrder,
      allSymbolList: allSymbolList ?? this.allSymbolList,
      allSymbolListComplete:
          allSymbolListComplete ?? this.allSymbolListComplete,
      allLeverList: allLeverList ?? this.allLeverList,
      symbolM: symbolM ?? this.symbolM,
      balanceM: balanceM ?? this.balanceM,
      tickerM: tickerM ?? this.tickerM,
      latestTrades: latestTrades ?? this.latestTrades,
      indexPriceM: indexPriceM ?? this.indexPriceM,
      markPriceM: markPriceM ?? this.markPriceM,
      stepRateM: stepRateM ?? this.stepRateM,
      fundRateM: fundRateM ?? this.fundRateM,
      allPositionList: allPositionList ?? this.allPositionList,
      allLimitMarketEntrustList:
          allLimitMarketEntrustList ?? this.allLimitMarketEntrustList,
      allStopPLEntrustList: allStopPLEntrustList ?? this.allStopPLEntrustList,
      allPlanEntrustList: allPlanEntrustList ?? this.allPlanEntrustList,
      allTrackOrdersList: allTrackOrdersList ?? this.allTrackOrdersList,
      staleCurrentOrderKinds: staleCurrentOrderKinds ?? this.staleCurrentOrderKinds,
      symbolLeverList: symbolLeverList ?? this.symbolLeverList,
      validCouponList: validCouponList ?? this.validCouponList,
      bonusCongList: bonusCongList ?? this.bonusCongList,
      positionAdlList: positionAdlList ?? this.positionAdlList,
      allCoinTickersMap: allCoinTickersMap ?? this.allCoinTickersMap,
      allMarkPriceMap: allMarkPriceMap ?? this.allMarkPriceMap,
      allIndexPriceMap: allIndexPriceMap ?? this.allIndexPriceMap,
      optionalList: optionalList ?? this.optionalList,
      profileInfoM: profileInfoM ?? this.profileInfoM,
      balanceModelList: balanceModelList ?? this.balanceModelList,
      failedTradingBalanceCoins:
          failedTradingBalanceCoins ?? this.failedTradingBalanceCoins,
      // plateList: plateList ?? this.plateList,
      trackEntrust: trackEntrust ?? this.trackEntrust,
      isShowLiqPrice: isShowLiqPrice ?? this.isShowLiqPrice,
      futuresPageTypes: futuresPageTypes ?? this.futuresPageTypes,
      marketTipsConfig: marketTipsConfig ?? this.marketTipsConfig,
    );
  }
}
