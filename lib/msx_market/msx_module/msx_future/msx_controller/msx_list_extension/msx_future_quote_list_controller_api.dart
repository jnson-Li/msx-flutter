import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

extension MSXAPI on MSXFutureQuotaListController {
  /// 刷新数据
  Future<void> refreshData({
    bool forceRefresh = false,
    bool isRefreshMarketConfig = false,
  }) async {
    if (isRefreshing.value && !forceRefresh) {
      return;
    }
    try {
      isRefreshing.value = true;

      if (isRefreshMarketConfig) {
        MSXFuturesMarketConfigRepository().updateMarketConfig(isUFutures: true);
      }

      // 首次加载显示加载状态
      if (listData.isEmpty) {
        isLoading.value = true;
        triggerQuotaListUpdate(reason: '首次加载展示加载状态');
      }
      int startTime1 = DateTime.now().millisecondsSinceEpoch;
      // 获取折合币种单位
      convertCoinUnit.value = pageController?.convertCoinUnit.value;
      futureApiLog(
          '[FutureQuotaList] MSXAPI time 1 time: ${DateTime.now().millisecondsSinceEpoch - startTime1}ms 获取折合币种单位完成 [${tabBean.name ?? tabBean.id}]');

      // 请求数据
      int startTime = DateTime.now().millisecondsSinceEpoch;
      // 若存在子板块，优先使用选中的子板块作为 quotaBean
      final MSXQuotaItemModel quotaBeanForRequest =
          (subplates.isNotEmpty && currentSubplate != null)
              ? currentSubplate!.value
              : tabBean;

      final result = await apiRepo.obtainTypeSymbolList(
        quotaBean: quotaBeanForRequest,
        uFutures: true,
        isOptional: quotaBeanForRequest.id == MSXQuotaItemIdEnum.optional.value,
        currentIndex: 0,
      );
      futureApiLog(
          '[FutureQuotaList] quotaBeanForRequest: ${quotaBeanForRequest.name} id ${quotaBeanForRequest.id} result: ${result.second.map((e) => e.symbol).toList()}');
      futureApiLog(
          '[FutureQuotaList] MSXAPI time 2 time: ${DateTime.now().millisecondsSinceEpoch - startTime}ms 获取标签数据完成 [${quotaBeanForRequest.name ?? quotaBeanForRequest.id}]');

      var symbolList = result.second;
      if (result.first == true) {
        symbolList = [];
      }
      List<MSXFuturesQuotaListBean?>? upcomingList;

      // 工作副本，避免中途多次写入 listData 造成不必要的刷新机会
      List<MSXFuturesQuotaListBean> workingList = symbolList;

      // 初始化“原始顺序”基于接口返回的 symbolList，而不是 ticker 返回的数据
      // 这样在第三次点击（取消排序）时，能严格恢复到接口给的初始顺序
      if (sortType.value == MSXQuotaSortTypeEnum.none) {
        originalOrderData = List<MSXFuturesQuotaListBean>.from(workingList);
      }

      //特殊tab处理
      if (quotaBeanForRequest.id == MSXQuotaItemIdEnum.newest.value) {
        int startTime2 = DateTime.now().millisecondsSinceEpoch;
        final newestResult = await processNewestData(result.second);
        symbolList = newestResult.symbolList;
        upcomingList = newestResult.upcomingList;
        // 应用 newest 过滤结果到工作副本，并在未排序时重置原始顺序
        workingList = symbolList;
        if (sortType.value == MSXQuotaSortTypeEnum.none) {
          originalOrderData =
              List<MSXFuturesQuotaListBean>.from(workingList);
        }
        futureApiLog(
            '[FutureQuotaList] MSXAPI time 3 time: ${DateTime.now().millisecondsSinceEpoch - startTime2}ms  获取upcoming数据完成 [${tabBean.name}]');
      }

      // 获取ticker数据（包含价格、涨跌幅、交易量等实时数据）
      // 注意：此处应基于工作副本而非 listData 判断，否则首次加载未写入 listData 会导致跳过获取与初始化原始顺序
      if (workingList.isNotEmpty) {
        final symbolKeys = workingList
            .map((e) => e.symbol ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        futureApiLog(
            '[FutureQuotaList] MSXAPI 开始获取Ticker数据 - symbols: [${symbolKeys.take(5).join(', ')}${symbolKeys.length > 5 ? '...' : ''}], 总数: ${symbolKeys.length}');

        final tickerData = await apiRepo.obtainTabSymbolTickers(
          tabList: workingList.toList(),
          typeApi: apiType,
          isOptional: false,
          refresh: isRefreshMarketConfig,
        );
        futureApiLog(
            '[FutureQuotaList] MSXAPI 获取Ticker数据完成 - 返回数据量: ${tickerData.length}');
        // 调试日志：验证涨跌幅数据
        if (tickerData.isNotEmpty) {
          futureApiLog(
              '[FutureQuotaList] MSXAPI Ticker数据示例 - symbol: ${tickerData.first.symbol}, cr: ${tickerData.first.cr}, realCr: ${tickerData.first.realCr}');
        }

        workingList = tickerData;
      }

      // 处理即将上线数据（与主列表独立）
      if (upcomingList != null) {
        upcomingListData
          ..clear()
          ..addAll(upcomingList);
        futureApiLog('[FutureQuotaList] 即将上线数据UI更新完成');
      }

      // 排序
      if (sortType.value != MSXQuotaSortTypeEnum.none) {
        futureApiLog(
            '[FutureQuotaList] MSXAPI 开始排序数据 - 排序方式: ${sortType.value.name}');
        final sortedList = await apiRepo.sortFuturesQuotaList(
          workingList
              .cast<MSXFuturesQuotaListBean>()
              .toList(),
          sortType.value,
          tabBean.id == MSXQuotaItemIdEnum.optional.value,
        );
        workingList = sortedList.cast<MSXFuturesQuotaListBean>();
        futureApiLog('[FutureQuotaList] MSXAPI 排序完成 - 数据量: ${sortedList.length}');
      }

      // 标记加载完成。成功拿到结果后清掉断网空态，空列表交给界面显示暂无数据。
      loadFailed = false;
      isLoading.value = false;
      refreshController.refreshCompleted();

      // 只触发一次UI更新（横向/纵向滚动中则暂缓，结束后补发）
      final bool isHorizontalScrolling =
          pageController?.isUserHorizontalScrolling.value == true;
      final bool isVertScrolling = isUserVerticalScrolling.value == true;
      // 将最终数据一次性写入 listData，减少多次 assignAll
      listData
        ..clear()
        ..addAll(workingList);

      // 确保刷新后建立/更新 WS 监听（避免仅在滚动时才建立导致无实时更新）
      if (isActive) {
        if (tickersWorker == null) {
          startWatchingSymbols(eventName: 'refreshDataCompleted');
        } else {
          // 已有监听时仅刷新关注集合
          final Set<String> currentSymbols = listData
              .map((e) => e.symbol ?? '')
              .where((s) => s.isNotEmpty)
              .toSet();
          watchedSymbols.value = currentSymbols;
        }
      }

      if (isHorizontalScrolling || isVertScrolling) {
        futureLog('[FutureQuotaList] [${tabBean.name}] 正在滚动中，暂缓初始/刷新全量UI更新',
            tag: 'FutureUI');
      } else {
        triggerQuotaListUpdate(reason: '刷新完成');
      }

      // WebSocket监听在横向滚动开始且为当前页时再建立
    } catch (e) {
      futureError('[FutureQuotaList] refreshData 异常', error: e);
      // 没有旧列表时才进入断网空态，避免刷新失败把已有行情刷成失败页。
      if (listData.isEmpty) {
        loadFailed = true;
      }
      isLoading.value = false;
      refreshController.refreshFailed();
      triggerQuotaListUpdate(reason: '刷新异常');
    } finally {
      isLoading.value = false;
      isRefreshing.value = false;
    }
  }

  /// 开始监听特定symbols的WebSocket数据
  void startWatchingSymbols({String? eventName}) {
    futureWsLog('[FutureQuotaList] WS监听启用 [${tabBean.name}] - 事件: $eventName');

    if (isActive == false) {
      futureWsLog('[FutureQuotaList] [${tabBean.name}] 非当前页面，跳过建立WS监听');
      return;
    }

    if (pageController == null) {
      futureError(
          '[FutureQuotaList] [${tabBean.name}] 创建监听失败 - pageController: null');
      return;
    }

    // 刷新关注集合
    final Set<String> currentSymbols = listData
        .map((e) => e.symbol)
        .where((s) => s != null && s.isNotEmpty)
        .cast<String>()
        .toSet();
    watchedSymbols.value = currentSymbols;
    futureWsLog(
        '[FutureQuotaList] [${tabBean.name}] 关注symbols: ${currentSymbols.take(5).join(', ')}${currentSymbols.length > 5 ? '...' : ''} (共${currentSymbols.length}个)');
    if (currentSymbols.isEmpty) return;

    // 重建监听
    tickersWorker?.dispose();
    tickersWorker = ever<Map<String, MSXTickerModel>>(
      shared.tickersDataMapShared,
      (Map<String, MSXTickerModel> _) {
        // 滚动或不可见时，不处理/不缓冲数据
        if (!isActive || isScrolling) {
          if (shouldLogWsDebug()) {
            futureWsLog(
                '[FutureQuotaList] WS回调跳过 [${tabBean.name}] active: $isActive, hScroll: $isHorizontalScrolling, vScroll: $isVerticalScrolling');
          }
          return;
        }

        if (watchedSymbols.value.isEmpty) return;
        if (shouldLogWsDebug()) {
          final int watchedCount = watchedSymbols.value.length;
          final List<String> sampleWatched =
              watchedSymbols.value.take(5).toList();
          final int totalTickers = shared.tickersDataMapShared.length;
          futureWsLog(
              '[FutureQuotaList] WS匹配 [${tabBean.name}] 监听symbols: $watchedCount 示例: ${sampleWatched.join(', ')} | 全部tickers: $totalTickers');
        }
        final Map<String, MSXTickerModel> data = {};
        for (final symbol in watchedSymbols.value) {
          final t = shared.tickersDataMapShared[symbol];
          if (t != null) data[symbol] = t;
        }
        if (shouldLogWsDebug()) {
          final int matched = data.length;
          final int watched = watchedSymbols.value.length;
          final Set<String> unmatched =
              watchedSymbols.value.difference(data.keys.toSet());
          final List<String> sampleUnmatched = unmatched.take(5).toList();
          futureWsLog(
              '[FutureQuotaList] WS匹配结果 [${tabBean.name}] 匹配: $matched/$watched${sampleUnmatched.isNotEmpty ? ' | 未匹配示例: ${sampleUnmatched.join(', ')}' : ''}');
        }
        futureWsLog(
            '[FutureQuotaList] WS匹配结果 [${tabBean.name}] data: ${data.length} this: ${identityHashCode(this)}');
        if (data.isNotEmpty) {
          // 合并到缓冲（相同 symbol 的数据使用最新值覆盖），再触发单消费者批量处理
          wsPendingTickersBuffer.addAll(data);
          _scheduleConsumeWsBuffer();
        }
      },
    );
    futureWsLog('[FutureQuotaList] [${tabBean.name}] 已建立 tickersDataMap 监听');

    // 首次同步：若当前在滚动或不可见，则不做种子同步，等滚动停止后再同步最新数据
    if (!isScrolling && isActive) {
      reseedFromCurrentTickers(reason: 'startWatchingSymbols');
    }
  }

  /// 停止WebSocket监听 - 使用Worker.dispose()方式
  void stopWatchingSymbols({String? eventName}) {
    futureWsLog(
        '[FutureQuotaList] WS监听停止 [${tabBean.name}] - event: $eventName');
    if (tickersWorker != null) {
      tickersWorker!.dispose();
      tickersWorker = null;
    }
    watchedSymbols.value = {};
  }

  /// 从当前 tickersDataMap 同步一次全量最新值并处理（不使用缓冲，直接处理）
  void reseedFromCurrentTickers({String? reason}) async {
    if (pageController == null) {
      triggerQuotaListUpdate(reason: 'reseed(noPageController)');
      return;
    }
    if (watchedSymbols.value.isEmpty) {
      triggerQuotaListUpdate(reason: 'reseed(noWatchedSymbols)');
      return;
    }
    final Map<String, MSXTickerModel> seed = {};
    for (final String symbol in watchedSymbols.value) {
      final MSXTickerModel? ticker = shared.tickersDataMapShared[symbol];
      if (ticker != null) seed[symbol] = ticker;
    }
    if (shouldLogWsDebug()) {
      futureWsLog(
          '[FutureQuotaList] reseed tickers [${tabBean.name}] items: ${seed.length}, reason: $reason');
    }
    if (seed.isNotEmpty) {
      await _handleTickersDataMap(seed);
    } else {
      // 即便没有新数据，也进行一次全量UI刷新
      triggerQuotaListUpdate(reason: 'reseed(emptySeed)');
    }
  }

  /// 处理从页面Controller传来的Map格式WebSocket数据
  Future<void> _handleTickersDataMap(Map<String, MSXTickerModel> dataMap) async {
    final methodStartTime = DateTime.now().millisecondsSinceEpoch;
    if (listData.isEmpty || dataMap.isEmpty) {
      futureWsLog(
          '[SpotQuotaList] WebSocket [TabName ${tabBean.name}] 跳过处理 - listData: ${listData.length}, dataMap: ${dataMap.length}');
      return;
    }

    if (shouldLogWsDebug()) {
      futureWsLog(
          '[FutureQuotaList] WebSocket [TabName ${tabBean.name}] ===== 开始处理WebSocket数据 =====');
    }
    // 串行由排队机制保证

    try {
      // 将Map转换为List格式，以便使用现有的处理逻辑
      final data = dataMap.values.toList();

      // 调试：记录接收到的WebSocket数据（节流打印，且避免不必要的字符串拼接与集合构造）
      if (shouldLogWsDebug()) {
        futureWsLog(
            '[FutureQuotaList] WebSocket [TabName ${tabBean.name}] 接收到 ${data.length} 条数据');
      }


      apiRepo.dealWsTickersDatas(data, listData).then((value) {
        value?.let((self) {
          if (self.isEmpty) {
            return;
          }
          apiRepo
              .sortFuturesQuotaList(value, sortType.value, false, sortDefault: false)
              .then(
            (value) {
              listData.clear();
              listData.addAll(value);
              // 全量更新UI（横向/纵向滚动中则暂缓，结束后补发）
              final uiUpdateStartTime = DateTime.now().millisecondsSinceEpoch;
              final bool isHorizScrolling =
                  pageController?.isUserHorizontalScrolling.value == true;
              final bool isVertScrolling =
                  isUserVerticalScrolling.value == true;
              if (isHorizScrolling || isVertScrolling) {
                if (shouldLogWsDebug()) {
                  futureWsLog(
                      '[FutureQuotaList] scrollingWorker [${tabBean.name}] 滚动中，暂缓全量UI更新');
                }
              } else {
                triggerQuotaListUpdate(reason: 'WS 数据更新');
              }
              final uiUpdateEndTime = DateTime.now().millisecondsSinceEpoch;
              if (shouldLogWsDebug()) {
                futureWsLog(
                    '[FutureQuotaList] WebSocket [TabName ${tabBean.name}] UI更新完成 - 耗时: ${uiUpdateEndTime - uiUpdateStartTime}ms');
              }
            },
          );
        });
      });
    } catch (e, s) {
      futureError(
          '[FutureQuotaList] WebSocket [TabName ${tabBean.name}] 数据处理失败',
          error: e,
          stackTrace: s);
    } finally {
      final finalTime = DateTime.now().millisecondsSinceEpoch - methodStartTime;
      futureWsLog(
          '[FutureQuotaList] WebSocket _handleTickersDataMap[TabName ${tabBean.name}] 方法总耗时: ${finalTime}ms');
    }
  }

  /// 触发一次 WS 缓冲的批量消费（如已有消费进行中则略过，待其结束后会再触发）
  void _scheduleConsumeWsBuffer() {
    if (isConsumingWsBuffer) return;
    _consumeWsBuffer();
  }

  /// 单消费者批量消费 WS 缓冲：
  /// - 将当前缓冲复制为一个 batch 并清空缓冲
  /// - 处理 batch 后，若期间有新数据入缓冲，则安排微任务继续消费，直到清空
  Future<void> _consumeWsBuffer() async {
    if (isConsumingWsBuffer) {
      // 正在处理中，新数据已自动合并到 _wsPendingTickersBuffer，无需额外操作
      return;
    }

    isConsumingWsBuffer = true;
    try {
      // 取出当前所有待处理数据，清空缓存
      final batch = Map<String, MSXTickerModel>.from(wsPendingTickersBuffer);
      wsPendingTickersBuffer.clear();

      if (batch.isNotEmpty) {
        await _handleTickersDataMap(batch);

        // 处理完成后，检查是否有新数据进来，如果有则再处理一次
        if (wsPendingTickersBuffer.isNotEmpty) {
          // 递归调用处理剩余数据（但由于 _isConsumingWsBuffer 已重置，会重新进入处理流程）
          Future.microtask(() => _consumeWsBuffer());
        }
      }
    } finally {
      isConsumingWsBuffer = false;
    }
  }
}
