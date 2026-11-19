// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_snapshot_loader.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager_v2.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_typedef.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_order_book_quantity_format.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:rxdart/rxdart.dart';
import 'package:worker_manager/worker_manager.dart';

/// 合约和现货limit改成1000
int kDepthRepositoryLimit = 1000;

/// 深度数据类型
enum MSXDepthType {
  /// 买方深度
  bid,

  /// 卖方深度
  ask,
}

class MSXDepthItem {
  /// 价格
  double price;

  /// 数量
  double amount;

  /// 按原始字符串精确合并的数量，用于统计、展示和回填。
  String? rawAmountDecimal;

  /// 原始价格逐档计算的精确计价币数量，用于展示。
  String? rawAmountInQuoteDecimal;

  /// 累计数量
  double depthAmount;

  ///数量（计价币种）
  double amountInQuote;

  ///累计数量（计价币种）
  double depthAmountInQuote;

  /// 深度类型
  MSXDepthType type;

  ///该条记录是否有订单
  bool? hasOrder;

  MSXDepthItem(
      {required this.price,
      required this.amount,
      required this.depthAmount,
      required this.type,
      required this.amountInQuote,
      required this.depthAmountInQuote,
      this.hasOrder,
      this.rawAmountDecimal,
      this.rawAmountInQuoteDecimal});
}

abstract class MSXDepthListener {
  /// 未格式化的原始数据
  void didReceiveDepthData(
      {required String symbol, required List<MSXDepthItem> asks, required List<MSXDepthItem> bids});

  /// 格式化后的深度数据
  /// 用于交易和K线的盘口数据展示
  /// 已经根据档位价格进行深度数量的合并处理 直接使用就好了
  void didReceiveFormattedDepthData(
      String symbol, List<MSXDepthItemModel> listBuy, List<MSXDepthItemModel> listSell);
}

class MSX_DepthModel {
  /// 时间戳
  int timestamp = 0;

  /// 最后更新记录
  int lastUpdateId = 0;

  /// 买盘 [price: quantity]
  Map<String, String> bids = {};

  /// 卖盘 [price: quantity]
  Map<String, String> asks = {};

  /// 第一数据更新记录（ws 使用）
  int firstUpdateId = 0;

  /// 交易对
  String symbol = '';

  MSX_DepthModel(
      {this.lastUpdateId = 0,
      this.bids = const <String, String>{},
      this.asks = const <String, String>{},
      this.symbol = ''});

  MSX_DepthModel.fromSpotDepth(MSXSpotDepth model) {
    timestamp = model.timestamp ?? 0;
    lastUpdateId = model.lastUpdateId ?? 0;
    bids = model.bids ?? <String, String>{};
    asks = model.asks ?? <String, String>{};
    firstUpdateId = model.firstUpdateId ?? 0;
    symbol = model.symbol ?? '';
  }

  /// [fallbackSymbol] 为本次请求的交易对。无盘口的合约（如 RWA）快照会返回
  /// HTTP 200 但 s/u/b/a 全是 null，此时用请求的交易对补齐，
  /// 否则 [MSXDepthProducer.historyCome] 会把它当成其他交易对丢弃，
  /// 页面收不到任何回调而一直显示骨架。
  MSX_DepthModel.fromFuturesDepth(MSXFuturesDepth model, {String? fallbackSymbol}) {
    timestamp = model.timestamp ?? 0;
    lastUpdateId = model.lastUpdateId ?? 0;
    bids = model.bids ?? <String, String>{};
    asks = model.asks ?? <String, String>{};
    final responseSymbol = model.symbol;
    symbol = (responseSymbol == null || responseSymbol.isEmpty)
        ? (fallbackSymbol ?? '')
        : responseSymbol;
  }

  MSX_DepthModel.fromFuturesDepthUpdate(MSXFuturesDepthUpdate model) {
    timestamp = model.timestamp ?? 0;
    lastUpdateId = model.lastUpdateId ?? 0;
    bids = model.bids ?? <String, String>{};
    asks = model.asks ?? <String, String>{};
    firstUpdateId = model.firstUpdateId ?? 0;
    symbol = model.symbol ?? '';
  }

  /// 买盘达到 2000 档时，删除价格最低的 1000 档，保留更接近成交价的高价买单。
  /// 修改前：用 bids 的价格遍历，却调用 asks.remove，导致买盘未被裁剪；
  /// 若卖盘存在相同价格，还会误删卖盘，因此不能把该操作视为必然无效果。
  /// 修改后：按数值价格升序选出最低的 1000 档，仅从 bids 删除，asks 保持不变。
  /// 保留原有“达到 2000 档才触发、每次删除 1000 档”的策略，
  /// 并非每次裁剪到只剩 1000 档；先复制键列表，避免遍历原 Map 时修改它。
  void trimExcessBids() {
    if (bids.length < 2000) return;

    logger.d("depth 买盘达到 2000 档，裁剪最低价的 1000 档 bids");
    final keys = bids.keys.toList();
    keys.sort((a, b) => a.toDouble().compareTo(b.toDouble()));
    keys.take(1000).forEach(bids.remove);
  }

  /// WS 合并按精确数量判零，极小非零挂单不能因 double 下溢而被当作撤单。
  MSX_DepthModel combine(MSX_DepthModel model) {
    model.asks.forEach((key, value) {
      if (Decimal.parse(value) == Decimal.zero) {
        asks.remove(key);
      } else {
        asks[key] = value;
      }
    });

    model.bids.forEach((key, value) {
      if (Decimal.parse(value) == Decimal.zero) {
        bids.remove(key);
      } else {
        bids[key] = value;
      }
    });

    return MSX_DepthModel(
      symbol: symbol,
      lastUpdateId: model.lastUpdateId,
      asks: asks,
      bids: bids,
    );
  }
}

abstract class MSXDepthRepository {
  /// 获取价格精度
  final CallBack<int>? getPricePrecision;

  /// 获取数量精度
  final CallBack<int>? getAmountPrecision;

  /// 是否需要处理精度还有订单等额外信息
  /// 如果 true 就使用 didReceiveFormattedDepthData 这个方法
  final bool needFormatted;

  // 获取卖盘挂单委托订单
  final CallBack<List<double>>? getSellOrderList;

  final CallBack<List<String>>? getSellOrderListOfOrderId;

  // 获取买盘挂单委托订单
  final CallBack<List<double>>? getBuyOrderList;

  final CallBack<List<String>>? getBuyOrderListOfOrderId;

  late MSXDepthProducer _depthProducer;

  /// 是否是股票
  final bool isStock;

  /// 设置当前深度步进 0.1 0.01 1 10 100
  void changeDepthStep(String depthStp) {
    _depthProducer.changeDepthStp(depthStp);
  }

  /// 获取当前深度需要展示的个数
  void setLevelSize(int askLevel, int bidLevel) {
    _depthProducer.setDepthLevel(askLevel, bidLevel);
  }

  MSXDepthRepository(
      {this.getPricePrecision,
      this.getAmountPrecision,
      this.getSellOrderList,
      this.getBuyOrderList,
      this.getBuyOrderListOfOrderId,
      this.getSellOrderListOfOrderId,
      this.needFormatted = false,
      this.isStock = false,
      this.delegate}) {
    _depthProducer = MSXDepthProducer(
        getAmountPrecision: getAmountPrecision,
        getPricePrecision: getPricePrecision,
        getBuyOrderList: getBuyOrderList,
        getSellOrderList: getSellOrderList,
        getBuyOrderListOfOrderId: getBuyOrderListOfOrderId,
        getSellOrderListOfOrderId: getSellOrderListOfOrderId,
        needFormatted: needFormatted,
        isStock: isStock,
        onSnapshotRequired: () {
          if (_lastSymbol != null) _snapshotLoader.refresh();
        },
        onError: (e) {
          // if (_lastSymbol != null) {
          //   _getData(symbol: _lastSymbol!, limit: _limit ?? 1000);
          // }
        });
    _depthProducer.delegate = delegate;
    // 由仓库统一补偿快照；缓存溢出、等待超时和序列缺口共用一个请求调度器。
    _snapshotLoader = MSXDepthSnapshotLoader<MSX_DepthModel>(
      load: () => _getDepth(symbol: _lastSymbol!, limit: _limit ?? 1000),
      onData: _depthProducer.historyCome,
      onError: (error) {
        logger.w('深度快照请求失败，延迟重试：${error.runtimeType}');
      },
    );
  }

  late final MSXDepthSnapshotLoader<MSX_DepthModel> _snapshotLoader;

  MSXDepthListener? delegate;

  /// 上次订阅的市场
  String? _lastSymbol;
  int? _limit;

  /// 开始订阅
  void startDepthFollow({required String symbol, required int limit, bool? isCallAuction}) {
    _limit = limit;
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
      if (_lastSymbol != symbol) {}
    }
    _limit = limit;
    _depthProducer.changeSymbol(symbol);
    // 开始同时请求全量，订阅增量
    _addFollow(symbol: symbol);
    _getData(symbol: symbol, limit: limit);
    if (!(isCallAuction ?? false)) {
      _callAuctionTimer?.cancel();
    }
    if (isCallAuction ?? false) {
      startTimer(symbol: symbol, limit: limit);
    }
  }

  /// 停止订阅
  void stopDepthFollow({String? symbol}) {
    _callAuctionTimer?.cancel();
    if (symbol != null && symbol.isNotEmpty) {
      _removeFollow(symbol: symbol);
    } else if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }
    _limit = null;
  }

  var startTime = 0;

  /// 已有请求期间只记录一次刷新需求，避免相同 limit 的 Rx 值不变而漏掉补偿。
  void _enqueueHistoryRequest({required String symbol, required int limit}) {
    if (_lastSymbol == symbol) _snapshotLoader.refresh();
  }
  Timer? _callAuctionTimer;

  void startTimer({required String symbol, required int limit}) {
    // 先执行一次
    _getcallAcutionData(symbol: symbol, limit: limit).then((value) {
      if (value != null) {
        _depthProducer.historyCome(value);
      }
    });

    // 如果已有定时器，先取消
    _callAuctionTimer?.cancel();

    // 启动新的定时器，每3秒执行一次
    _callAuctionTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _getcallAcutionData(symbol: symbol, limit: limit).then((value) {
        if (value != null) {
          _depthProducer.historyCome(value);
        }
      });
    });
  }

  /// 获取集合竞价深度数据
  Future<MSX_DepthModel?> _getcallAcutionData({required String symbol, required int limit}) async {
    final result = await MSXSpotRepository().getCallActuionDepth(symbol: symbol, limit: limit);
    return result != null ? MSX_DepthModel.fromSpotDepth(result) : null;
  }

  /// 请求行情
  void _getData({required String symbol, required int limit}) {
    startTime = DateTime.now().millisecondsSinceEpoch;
    _snapshotLoader.start();
  }

  Future<MSX_DepthModel?> _getDepth({required String symbol, required int limit});

  /// 开始订阅
  void _addFollow({required String symbol}) {
    _lastSymbol = symbol;

    _addDepthFollow(symbol: symbol);
  }

  void _addDepthFollow({required String symbol});

  /// 取消订阅
  void _removeFollow({required String symbol}) {
    _lastSymbol = null;
    // 停止订阅后释放等待缓存和超时计时器，并使尚未返回的 REST 响应失效。
    _snapshotLoader.stop();
    _depthProducer.changeSymbol(null);

    _removeDepthFollow(symbol: symbol);
  }

  void _removeDepthFollow({required String symbol});

  /// 增量更新
  void _receiveDepthUpdateData(
    MSX_DepthModel data, {
    required String symbol,
  }) {
    if (_lastSymbol != symbol) {
      return;
    }
    try {
      // logger.d("depth ws bids ${data.bids}");
      // logger.d("depth ws asks ${data.asks}");
      _depthProducer.wsDataCome(data);
    } catch (e) {
      if (e is MSXDepthContinuousException) {
        logger.e("深度数据不连续重新请求历史数据");
        // 与缓存溢出共用单请求调度，持续断档也不会并发启动补偿。
        _enqueueHistoryRequest(symbol: symbol, limit: _limit ?? 1000);
      } else {
        rethrow;
      }
    }
  }
}

class MSXSpotDepthRepository extends MSXDepthRepository with SpotPublicListener {
  MSXSpotDepthRepository(
      {super.getPricePrecision,
      super.getAmountPrecision,
      super.getSellOrderList,
      super.getBuyOrderList,
      super.getBuyOrderListOfOrderId,
      super.getSellOrderListOfOrderId,
      super.needFormatted = false,
      super.delegate});

  @override
  Future<MSX_DepthModel?> _getDepth({required String symbol, required int limit}) async {
    final result = await MSXSpotRepository().depth(symbol: symbol, limit: limit);
    return result != null ? MSX_DepthModel.fromSpotDepth(result) : null;
  }

  @override
  void _addDepthFollow({required String symbol}) {
    SpotPublicWsManager().addChannel(SpotPublicTopic(SpotPublicEvent.depthUpdate, args: [symbol]));
    SpotPublicWsManager().addListener(this);
  }

  @override
  void _removeDepthFollow({required String symbol}) {
    SpotPublicWsManager()
        .removeChannel(SpotPublicTopic(SpotPublicEvent.depthUpdate, args: [symbol]));
    SpotPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveDepthUpdateData(SpotPublicWsManager manager, MSXSpotDepth data, String symbol) {
    _receiveDepthUpdateData(MSX_DepthModel.fromSpotDepth(data), symbol: symbol);
  }
}

class MSXStockDepthRepository extends MSXDepthRepository with StockPublicListener {
  MSXStockDepthRepository(
      {super.getPricePrecision,
      super.getAmountPrecision,
      super.getSellOrderList,
      super.getBuyOrderList,
      super.getBuyOrderListOfOrderId,
      super.getSellOrderListOfOrderId,
      super.needFormatted = false,
      super.isStock = true,
      super.delegate});

  @override
  Future<MSX_DepthModel?> _getDepth({required String symbol, required int limit}) async {
    final result = await MSXStocksApi.getDepth(symbol: symbol, limit: limit);
    return result != null ? MSX_DepthModel.fromSpotDepth(result) : null;
  }

  @override
  void _addDepthFollow({required String symbol}) {
    StockPublicWsManager()
        .addChannel(StockPublicTopic(StockPublicEvent.depth, args: [symbol, _limit]));
    StockPublicWsManager().addListener(this);
  }

  @override
  void _removeDepthFollow({required String symbol}) {
    StockPublicWsManager()
        .removeChannel(StockPublicTopic(StockPublicEvent.depth, args: [symbol, _limit]));
    StockPublicWsManager().removeListener(this);
  }

  @override
  void onReceiveDepthData(StockPublicWsManager manager, MSXSpotDepth data, String symbol, int limit) {
    _receiveDepthUpdateData(MSX_DepthModel.fromSpotDepth(data), symbol: symbol);
  }
}

class MSXFuturesDepthRepository extends MSXDepthRepository with FuturesListener {
  MSXFuturesDepthRepository({
    required this.type,
    super.delegate,
    super.getPricePrecision,
    super.getAmountPrecision,
    super.getSellOrderList,
    super.getBuyOrderList,
    super.needFormatted = false,
  });

  final MSXKlineMarketType type;
  Timer? _resyncTimer;
  String? _pendingDepthSymbol;
  int? _pendingDepthLimit;

  // 前台、重连、下拉刷新共用同一调度器，100ms 内的请求合并，切换币对取最后目标。
  // 同币对保留现有 WS 订阅引用，只重置增量同步基线并补快照，避免重复增加订阅计数。
  void synchronizeDepth({required String symbol, required int limit}) {
    if (symbol.isEmpty) return;
    _pendingDepthSymbol = symbol;
    _pendingDepthLimit = limit;
    _resyncTimer ??= Timer(const Duration(milliseconds: 100), () {
      _resyncTimer = null;
      final target = _pendingDepthSymbol;
      final targetLimit = _pendingDepthLimit;
      _pendingDepthSymbol = null;
      _pendingDepthLimit = null;
      if (target == null || targetLimit == null) return;
      if (_lastSymbol != target || _limit != targetLimit) {
        startDepthFollow(symbol: target, limit: targetLimit);
      } else {
        // 丢弃旧同步基线与等待增量；旧 HTTP 和 worker 结果分别由各自代次保护失效。
        // 保留当前可见盘口，待新快照及其连续增量同步成功后再替换。
        _depthProducer._clearDepthData();
        _snapshotLoader.refresh();
      }
    });
  }

  @override
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {
    // 若正在切换币对，重连必须沿用待切换目标，不能把旧订阅重新排到队尾。
    final symbol = _pendingDepthSymbol ?? _lastSymbol;
    final limit = _pendingDepthLimit ?? _limit;
    if (isConnected && symbol != null && limit != null) {
      synchronizeDepth(symbol: symbol, limit: limit);
    }
  }

  @override
  void startDepthFollow({required String symbol, required int limit, bool? isCallAuction}) {
    _cancelPendingSynchronization();
    super.startDepthFollow(symbol: symbol, limit: limit, isCallAuction: isCallAuction);
  }

  void _cancelPendingSynchronization() {
    _resyncTimer?.cancel();
    _resyncTimer = null;
    _pendingDepthSymbol = null;
    _pendingDepthLimit = null;
  }

  @override
  void stopDepthFollow({String? symbol}) {
    // 页面隐藏或销毁时取消未执行的恢复任务，防止延迟回调重新打开后台订阅。
    _cancelPendingSynchronization();
    super.stopDepthFollow(symbol: symbol);
  }

  void updateOrderbookShowcount(int value) {
    _depthProducer.updateOrderbookShowcount(value);
  }

  @override
  Future<MSX_DepthModel?> _getDepth({required String symbol, required int limit}) async {
    final result = await MSXFuturesRepository(type: type).depth(symbol: symbol, level: limit);
    return result != null
        ? MSX_DepthModel.fromFuturesDepth(result, fallbackSymbol: symbol)
        : null;
  }

  @override
  void _addDepthFollow({required String symbol}) {
    type.wsManager().addChannel(FuturesTopic(FuturesEvent.depthUpdate, args: [symbol]));
    type.wsManager().addListener(this);
  }

  @override
  void _removeDepthFollow({required String symbol}) {
    type.wsManager().removeChannel(FuturesTopic(FuturesEvent.depthUpdate, args: [symbol]));
    type.wsManager().removeListener(this);
  }

  // MARK: - FuturesListener

  @override
  void didReceiveFuturesDepthUpdateData(
      FuturesWsManager manager, MSXFuturesDepthUpdate data, String symbol) {
    _receiveDepthUpdateData(MSX_DepthModel.fromFuturesDepthUpdate(data), symbol: symbol);
  }
}

class MSXDepthProducer {
  MSXDepthListener? delegate;

  // 全部处理完毕的深度数据
  MSX_DepthModel? _fullDepthData;

  // 修改前：等待快照时逐条追加 WS，REST 卡住就会一直占用内存。
  // 修改后：消息数与双侧档位总数同时限流，另设独立计时器，即使 WS 停止也会释放。
  // 档位数用于约束大消息的对象数量，不代表精确的字节数或进程内存上限。
  final List<MSX_DepthModel> _tempWsData = [];
  final int maxBufferedMessages;
  final int maxBufferedLevels;
  final Duration snapshotWaitTimeout;
  final void Function()? onSnapshotRequired;
  int _bufferedLevels = 0;
  int _discardedThroughUpdateId = 0;
  Timer? _snapshotWaitTimer;
  bool _closed = false;
  int _synchronizationGeneration = 0;

  // 修改前：async void 被两个 stream 反复调用，300ms 节流不等待 worker 完成。
  // 修改后：每个 producer 最多提交一个未完成任务；期间只保留一个重算标记，
  // 不为中间状态创建 message 或排队。各 producer 独立，不占用全局任务锁。
  bool _computeRunning = false;
  bool _computePending = false;
  int _dataRevision = 0;
  int _lastStartedRevision = -1;
  final Future<MSXDepthComputeResp?> Function(MSXDepthComputeMessage)? depthComputer;
  StreamSubscription<MSX_DepthModel>? _depthSubscription;
  StreamSubscription<MSX_DepthModel>? _historySubscription;

  @visibleForTesting
  int get bufferedMessageCount => _tempWsData.length;

  @visibleForTesting
  int get bufferedLevelCount => _bufferedLevels;

  @visibleForTesting
  MSX_DepthModel? get synchronizedDepth => _fullDepthData;

  // 储存上一条记录的id 用于对比是否连续
  var _lastUpdateId = 0;

  /// 获取价格精度
  final CallBack<int>? getPricePrecision;

  /// 获取数量精度
  final CallBack<int>? getAmountPrecision;

  /// 是否需要处理精度还有订单等额外信息
  /// 如果 true 就使用 didReceiveFormattedDepthData 这个方法
  final bool needFormatted;

  /// 深度步进  0.1 0.01 1 10 100
  String? depthStp;

  /// 档位
  int bidLevel = 20;
  int askLevel = 20;
  int? _orderbookShowcount;

  // 获取卖盘挂单委托订单
  final CallBack<List<double>>? getSellOrderList;
  final CallBack<List<String>>? getSellOrderListOfOrderId;

  // 获取买盘挂单委托订单
  final CallBack<List<double>>? getBuyOrderList;
  final CallBack<List<String>>? getBuyOrderListOfOrderId;

  final StreamController<MSX_DepthModel> _streamController = StreamController<MSX_DepthModel>();

  final StreamController<MSX_DepthModel> _historyStreamController = StreamController<MSX_DepthModel>();

  final Function(Exception)? onError;

  String? symbol;

  /// 是否是股票
  final bool isStock;

  MSXDepthProducer(
      {this.getPricePrecision,
      this.depthStp,
      this.getAmountPrecision,
      required this.needFormatted,
      this.getSellOrderList,
      this.onError,
      this.getBuyOrderList,
      this.isStock = false,
      this.maxBufferedMessages = 100,
      this.maxBufferedLevels = 50000,
      this.snapshotWaitTimeout = const Duration(seconds: 10),
      this.onSnapshotRequired,
      this.depthComputer,
      this.getSellOrderListOfOrderId,
      this.getBuyOrderListOfOrderId}) {
    if (maxBufferedMessages <= 0 || maxBufferedLevels <= 0 ||
        snapshotWaitTimeout <= Duration.zero) {
      throw ArgumentError('深度缓存容量和等待时间必须大于零');
    }
    _startListener();
  }

  // 更新盘口显示行数
  void updateOrderbookShowcount(int value) {
    _orderbookShowcount = value;
    _synchronizationGeneration++;
    if (_fullDepthData != null) _addData(_fullDepthData!);
  }

  /// 修改买盘和卖盘的布进度，不设置的话就是默认
  /// 0.1 0.01 1 10 100
  void changeDepthStp(String step) {
    depthStp = step.removeGroupingSeparator()?.doubleSubmit();
    _synchronizationGeneration++;
    if (_fullDepthData != null) {
      _addData(_fullDepthData!);
    }
  }

  /// 修改买盘和卖盘的展示档位
  /// 精确的设置这个可以减少深度性能的计算
  void setDepthLevel(int askLevel, int bidLevel) {
    this.askLevel = askLevel;
    this.bidLevel = bidLevel;
    _synchronizationGeneration++;
    if (_fullDepthData != null) {
      _addData(_fullDepthData!);
    }
  }

  void changeSymbol(String? symbol) {
    if (symbol != this.symbol) {
      this.symbol = symbol;
      _clearDepthData();
      if (symbol != null) _clearData();
    }
  }

  void _startListener() {
    // 接口的历史消息立刻进行 UI 渲染
    _historySubscription = _historyStreamController.stream.listen((e) {
      _depthDataGot();
    });
    //  ws 数据节流 300 ms 推送一次到UI线程进行渲染
    _depthSubscription = _streamController.stream
        .throttle((_) => TimerStream<void>(null, const Duration(milliseconds: 300)),
            trailing: true, leading: false)
        .listen((e) {
      _depthDataGot();
    });
  }

  /// 300ms 节流继续控制通常的刷新频率；单任务约束解决“计算慢于提交”的积压。
  /// 历史快照的立即刷新也必须经过同一个入口，不能绕过并发约束。
  Future<void> _depthDataGot() async {
    if (_closed || _fullDepthData == null || _lastStartedRevision == _dataRevision) return;
    if (_computeRunning) {
      _computePending = true;
      return;
    }
    _computeRunning = true;
    _computePending = false;
    _lastStartedRevision = _dataRevision;
    try {
      await _computeDepthOnce();
    } catch (error) {
      // 失败必须释放运行标记，不能卡死后续刷新；只记录类型，避免泄露盘口/委托内容。
      logger.w('深度计算失败：${error.runtimeType}');
    } finally {
      _computeRunning = false;
      final pending = _computePending;
      _computePending = false;
      if (pending && !_closed) unawaited(_depthDataGot());
    }
  }

  // 使用静态入口，worker 闭包只捕获本次 message，不携带 producer 和监听器。
  static Future<MSXDepthComputeResp?> _executeDepthComputation(MSXDepthComputeMessage message) {
    return workerManager.execute(() => computeDepthData(message));
  }

  Future<void> _computeDepthOnce() async {
    final groupingSeparator = MSXAppInfoManager().groupSeparator();
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();
    final appIsChineseLang = MSXAppInfoManager().languageIsChinese();
    final appIsChineseSimple = MSXAppInfoManager().languageIsSimpleChinese();
    if (_fullDepthData == null) {
      return;
    }
    final event = _fullDepthData!;
    final generation = _synchronizationGeneration;
    if (event.symbol == symbol) {
      final pricePrecision = getPricePrecision?.call() ?? 6;
      final amountPrecision = getAmountPrecision?.call() ?? 4;
      final mGroupingSeparator = groupingSeparator;
      final mDecimalSeparator = decimalSeparator;
      // 卖盘达到 2000 档时删除最高价的 1000 档，保留原有裁剪策略。
      if (event.asks.length >= 2000) {
        logger.d("depth 超过 2000 条 asks");
        List<String> keys = _fullDepthData!.asks.keys.toList();
        keys.sort((a, b) => b.toDouble().compareTo(a.toDouble()));
        keys.take(1000).forEach(event.asks.remove);
      }

      // 买盘独立裁剪：达到 2000 档后删除最低价的 1000 档，不修改卖盘。
      event.trimExcessBids();

      // worker 可能等待全局线程池：在实际提交时复制盘口和委托列表，
      // 后续 WS 继续合并原始盘口，不会改变正在计算的输入；等待重算时不提前复制。
      final snapshot = MSX_DepthModel(
          symbol: event.symbol,
          lastUpdateId: event.lastUpdateId,
          bids: Map<String, String>.from(event.bids),
          asks: Map<String, String>.from(event.asks));
      final message = MSXDepthComputeMessage(
          needFormatted: needFormatted,
          isChineseLang: appIsChineseLang,
          isChineseSimple: appIsChineseSimple,
          mGroupingSeparator: mGroupingSeparator,
          mDecimalSeparator: mDecimalSeparator,
          depthStep: depthStp,
          data: snapshot,
          askLevel: _orderbookShowcount ?? askLevel,
          bidLevel: _orderbookShowcount ?? bidLevel,
          orderBuyingList: getBuyOrderList?.call().toList(),
          orderSellingList: getSellOrderList?.call().toList(),
          orderBuyingListOfOrderId: getBuyOrderListOfOrderId?.call().toList(),
          orderSellingListOfOrderId: getSellOrderListOfOrderId?.call().toList(),
          allowAmountZero: isStock,
          pricePrecision: pricePrecision,
          amountPrecision: amountPrecision);

      if (message.data.asks.isNotEmpty || message.data.bids.isNotEmpty) {
        final respNormal = await (depthComputer ?? _executeDepthComputation)(message);
        // 缓存丢弃、切币或停止后，旧计算结果不能把已失效的盘口重新发布。
        if (_closed || generation != _synchronizationGeneration) return;
        if (respNormal == null) throw StateError('深度计算未返回结果');
        // 同一订阅的正常增量不使结果失效：按完成顺序发布，再追赶最新状态，
        // 避免持续高频行情下每次结果都被丢弃、盘口永远无法刷新。
        if (respNormal.askList.isNotEmpty && respNormal.bidLists.isNotEmpty) {
          if (respNormal.askList[0].price < respNormal.bidLists[0].price) {
            logger.d("depth bid 出现倒挂");
            // XCMToast.error("出现倒挂");
            _clearDepthData();
            if (onError != null) onError!(MSXDepthPriceErrorException());
          } else {
            delegate?.didReceiveDepthData(
                symbol: respNormal.symbol, asks: respNormal.askList, bids: respNormal.bidLists);

            /// 格式化是操作 价格数字格式化 盘口数量格式化 还有盘口进度 盘口是否有我的挂单订单
            if (respNormal.needFormatted) {
              delegate?.didReceiveFormattedDepthData(
                respNormal.symbol,
                respNormal.bidFormattedLists ?? [],
                respNormal.askFormattedList ?? [],
              );
            }
          }
        } else {
          delegate?.didReceiveDepthData(
              symbol: respNormal.symbol, asks: respNormal.askList, bids: respNormal.bidLists);

          /// 格式化是操作 价格数字格式化 盘口数量格式化 还有盘口进度 盘口是否有我的挂单订单
          if (respNormal.needFormatted) {
            delegate?.didReceiveFormattedDepthData(
              respNormal.symbol,
              respNormal.bidFormattedLists ?? [],
              respNormal.askFormattedList ?? [],
            );
          }
        }
      } else {
        delegate?.didReceiveDepthData(symbol: message.data.symbol, asks: [], bids: []);
        delegate?.didReceiveFormattedDepthData(message.data.symbol, [], []);
      }
    }
  }

  /// 更新深度数据，处理后开始推送
  /// 第一步 把卖盘倒叙排序 把买盘正序排序
  /// 第二步 获取第一个盘口档位价格 也就是第一个挂单的价格
  /// 第三步 继续遍历数据把第一个盘口价格的价格和成交量累加起来
  /// 第四步 以此类推归结档位到最后一个档位（如果档位多填充完成了就停止遍历）
  /// 第五步 遍历档位价格把订单展示到档位上
  @visibleForTesting
  static Future<MSXDepthComputeResp?> computeDepthData(MSXDepthComputeMessage message) async {
    try {
      final data = message.data;
      final depthStp = message.depthStep;
      final askLevel = message.askLevel;
      final bidLevel = message.bidLevel;

      final askPrices = data.asks.keys.sorted((a, b) => a.toDouble().compareTo(b.toDouble()));
      //处理精度合并的列表数据
      var precisionBidsList = <MSXDepthItem>[];
      var precisionAsksList = <MSXDepthItem>[];
      //  委托挂单的价格
      final orderSellListFormatted = message.orderSellingList
          ?.map((e) => _getFormatPriceBy(
              precision: depthStp,
              price: e.toString(),
              isSell: true,
              mGroupingSeparator: message.mGroupingSeparator,
              mDecimalSeparator: message.mDecimalSeparator))
          .toList();
      //  委托挂单的价格
      final orderBuyingListFormatted = message.orderBuyingList
          ?.map((e) => _getFormatPriceBy(
              precision: depthStp,
              price: e.toString(),
              isSell: false,
              mGroupingSeparator: message.mGroupingSeparator,
              mDecimalSeparator: message.mDecimalSeparator))
          .toList();

      /// 上一个档位的价格
      double lastAskLevelPrice = -1;
      // 累计加起来的成交量
      double askVolumeTotal = 0;
      //累加起来的成交量（计价币种）
      double askVolumeTotalInQuota = 0;
      // 用来计算每个档位的成交量
      double tempAskLevelVolumeTotal = 0;
      // 原始数量独立按 Decimal 合并，避免占比在进入格式化层前丢失小数精度。
      Decimal exactAskLevelAmount = Decimal.zero;
      Decimal exactAskLevelQuote = Decimal.zero;
      //用来计算每个档位的成交量（计价币种）
      double tempAskLevelVolumeTotalInQuota = 0;
      // 缓存所有档位最大的成交量 用来计算Progress的值
      double maxAskVolume = 0;

      for (int i = 0; i < askPrices.length; i++) {
        /// 盘口档位都有数据了就跳出循环遍历
        if (precisionAsksList.length >= askLevel) {
          break;
        }
        final price = askPrices[i];
        final amount = data.asks[price]?.toDouble() ?? 0;
        final exactAmount = Decimal.tryParse(data.asks[price] ?? '') ?? Decimal.zero;
        // 过滤成交量为 0 的
        if (exactAmount == Decimal.zero && !message.allowAmountZero) {
          continue;
        }
        if (i != 0) {
          var lastAmount = data.asks[askPrices[i - 1]]?.toDouble() ?? 0;
          askVolumeTotal += lastAmount;

          askVolumeTotalInQuota += lastAmount * askPrices[i - 1].toDouble();
        }
        if (askVolumeTotal > maxAskVolume) {
          maxAskVolume = askVolumeTotal;
        }
        final currentLevelPrice = _getFormatPriceBy(
            precision: depthStp,
            price: price,
            isSell: true,
            mGroupingSeparator: message.mGroupingSeparator,
            mDecimalSeparator: message.mDecimalSeparator);
        if (i == 0) {
          tempAskLevelVolumeTotal = amount;
          exactAskLevelAmount = exactAmount;
          exactAskLevelQuote = exactAmount * Decimal.parse(price);
          tempAskLevelVolumeTotalInQuota = amount * price.toDouble();
        } else if (lastAskLevelPrice == currentLevelPrice) {
          tempAskLevelVolumeTotal += amount;
          exactAskLevelAmount += exactAmount;
          exactAskLevelQuote += exactAmount * Decimal.parse(price);
          tempAskLevelVolumeTotalInQuota += amount * price.toDouble();
        }
        if (currentLevelPrice != null) {
          if (lastAskLevelPrice != -1 && lastAskLevelPrice != currentLevelPrice) {
            precisionAsksList.add(MSXDepthItem(
                amount: tempAskLevelVolumeTotal,
                rawAmountDecimal: exactAskLevelAmount.toString(),
                rawAmountInQuoteDecimal: exactAskLevelQuote.toString(),
                price: lastAskLevelPrice,
                depthAmount: askVolumeTotal,
                amountInQuote: tempAskLevelVolumeTotalInQuota,
                depthAmountInQuote: askVolumeTotalInQuota,
                hasOrder:
                    orderSellListFormatted?.any((order) => order == lastAskLevelPrice) ?? false,
                type: MSXDepthType.ask));
          }
          if (lastAskLevelPrice != currentLevelPrice) {
            tempAskLevelVolumeTotal = amount;
            exactAskLevelAmount = exactAmount;
            exactAskLevelQuote = exactAmount * Decimal.parse(price);
            tempAskLevelVolumeTotalInQuota = amount * price.toDouble();
          }
          lastAskLevelPrice = currentLevelPrice;

          if (i == askPrices.length - 1) {
            precisionAsksList.add(MSXDepthItem(
                amount: tempAskLevelVolumeTotal,
                rawAmountDecimal: exactAskLevelAmount.toString(),
                rawAmountInQuoteDecimal: exactAskLevelQuote.toString(),
                price: lastAskLevelPrice,
                amountInQuote: tempAskLevelVolumeTotalInQuota,
                depthAmount: askVolumeTotal + (data.asks[askPrices[i]]?.toDouble() ?? 0),
                depthAmountInQuote: askVolumeTotalInQuota +
                    (data.asks[askPrices[i]]?.toDouble() ?? 0) * price.toDouble(),
                hasOrder:
                    orderSellListFormatted?.any((order) => order == lastAskLevelPrice) ?? false,
                type: MSXDepthType.ask));
            maxAskVolume += amount;
          }
        }
      }

      final bidPrices = data.bids.keys.sorted((a, b) => b.toDouble().compareTo(a.toDouble()));

      /// 上一个档位的价格
      double lastBidLevelPrice = -1;
      // 累计加起来的成交量
      double bidVolumeTotal = 0;
      //累加起来的成交量（计价币种）
      double bidVolumeTotalInQuota = 0;
      // 当前档位的成交量和
      double tempBidLevelVolumeTotal = 0;
      // 原始数量独立按 Decimal 合并，避免占比在进入格式化层前丢失小数精度。
      Decimal exactBidLevelAmount = Decimal.zero;
      Decimal exactBidLevelQuote = Decimal.zero;
      //用来计算每个档位的成交量（计价币种）
      double tempBidLevelVolumeTotalInQuota = 0;
      // 缓存所有档位最大的成交量 用来计算Progress的值
      double maxBidVolume = 0;
      for (int j = 0; j < bidPrices.length; j++) {
        /// 盘口档位都有数据了就跳出循环遍历
        if (precisionBidsList.length >= bidLevel) {
          break;
        }
        final price = bidPrices[j];
        final amount = data.bids[price]?.toDouble() ?? 0;
        final exactAmount = Decimal.tryParse(data.bids[price] ?? '') ?? Decimal.zero;
        // 过滤成交量为 0 的
        if (exactAmount == Decimal.zero && !message.allowAmountZero) {
          continue;
        }
        if (j != 0) {
          var lastAmount = data.bids[bidPrices[j - 1]]?.toDouble() ?? 0;
          bidVolumeTotal += lastAmount;

          bidVolumeTotalInQuota += lastAmount * bidPrices[j - 1].toDouble();
        }
        if (bidVolumeTotal > maxBidVolume) {
          maxBidVolume = bidVolumeTotal;
        }
        final currentLevelPrice = _getFormatPriceBy(
            precision: depthStp,
            price: price,
            isSell: false,
            mGroupingSeparator: message.mGroupingSeparator,
            mDecimalSeparator: message.mDecimalSeparator);
        if (j == 0) {
          tempBidLevelVolumeTotal = amount;
          exactBidLevelAmount = exactAmount;
          exactBidLevelQuote = exactAmount * Decimal.parse(price);
          tempBidLevelVolumeTotalInQuota = amount * price.toDouble();
        } else if (lastBidLevelPrice == currentLevelPrice) {
          tempBidLevelVolumeTotal += amount;
          exactBidLevelAmount += exactAmount;
          exactBidLevelQuote += exactAmount * Decimal.parse(price);
          tempBidLevelVolumeTotalInQuota += amount * price.toDouble();
        }
        if (currentLevelPrice != null) {
          if (lastBidLevelPrice != -1 && lastBidLevelPrice != currentLevelPrice) {
            precisionBidsList.add(MSXDepthItem(
                amount: tempBidLevelVolumeTotal,
                rawAmountDecimal: exactBidLevelAmount.toString(),
                rawAmountInQuoteDecimal: exactBidLevelQuote.toString(),
                price: lastBidLevelPrice,
                depthAmount: bidVolumeTotal,
                amountInQuote: tempBidLevelVolumeTotalInQuota,
                depthAmountInQuote: bidVolumeTotalInQuota,
                hasOrder:
                    orderBuyingListFormatted?.any((order) => order == lastBidLevelPrice) ?? false,
                type: MSXDepthType.bid));
          }
          if (lastBidLevelPrice != currentLevelPrice) {
            tempBidLevelVolumeTotal = amount;
            exactBidLevelAmount = exactAmount;
            exactBidLevelQuote = exactAmount * Decimal.parse(price);
            tempBidLevelVolumeTotalInQuota = amount * price.toDouble();
          }
          lastBidLevelPrice = currentLevelPrice;
          //
          if (j == bidPrices.length - 1) {
            precisionBidsList.add(MSXDepthItem(
                amount: tempBidLevelVolumeTotal,
                rawAmountDecimal: exactBidLevelAmount.toString(),
                rawAmountInQuoteDecimal: exactBidLevelQuote.toString(),
                price: lastBidLevelPrice,
                depthAmount: bidVolumeTotal + (data.bids[bidPrices[j]]?.toDouble() ?? 0),
                amountInQuote: tempBidLevelVolumeTotalInQuota,
                depthAmountInQuote: bidVolumeTotalInQuota +
                    (data.bids[bidPrices[j]]?.toDouble() ?? 0) * lastBidLevelPrice,
                hasOrder:
                    orderBuyingListFormatted?.any((order) => order == lastBidLevelPrice) ?? false,
                type: MSXDepthType.bid));
            maxBidVolume += amount;
          }
        }
      }

      List<MSXDepthItemModel> askFormattedList = [];
      List<MSXDepthItemModel> bidFormattedList = [];
      var pricePrecision = message.pricePrecision;
      if (depthStp?.contains(".") == true) {
        pricePrecision = (depthStp!.length) - 2;
      } else {
        if (depthStp.isNotNullOrBlank) {
          pricePrecision = 0;
        }
      }
      final maxVolume = max(maxAskVolume, maxBidVolume);
      // 卖盘的
      var askDisplayTotal = Decimal.zero;
      var askDisplayQuoteTotal = Decimal.zero;
      askFormattedList = precisionAsksList.map((element) {
        askDisplayTotal += Decimal.parse(element.rawAmountDecimal!);
        askDisplayQuoteTotal += Decimal.parse(element.rawAmountInQuoteDecimal!);
        return MSXDepthItemModel(
            amount: element.amount.toString().toDecimalString(
                minDigits: message.amountPrecision,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                scale: message.amountPrecision),
            totalAmount: element.depthAmount.toString().toDecimalString(
                minDigits: message.amountPrecision,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                scale: message.amountPrecision),
            showAmount: formatOrderBookQuantity(element.rawAmountDecimal,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: message.amountPrecision,
                scale: message.amountPrecision),
            showTotalAmount: formatOrderBookQuantity(askDisplayTotal.toString(),
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: message.amountPrecision,
                scale: message.amountPrecision),
            amountInQuote: element.amountInQuote.toString().toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            showAmountInQuote: formatOrderBookQuantity(
                element.rawAmountInQuoteDecimal,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            totalAmountInQuote: element.depthAmountInQuote.toString().toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            showTotalAmountInQuote: formatOrderBookQuantity(
                askDisplayQuoteTotal.toString(),
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            price: element.price.toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: pricePrecision,
                scale: pricePrecision),
            amountDecimal: element.rawAmountDecimal,
            rawAmountDecimal: element.rawAmountDecimal,
            progress: element.depthAmount / maxVolume,
            hasOrder: element.hasOrder);
      }).toList();
      // 买盘的
      var bidDisplayTotal = Decimal.zero;
      var bidDisplayQuoteTotal = Decimal.zero;
      bidFormattedList = precisionBidsList.map((element) {
        bidDisplayTotal += Decimal.parse(element.rawAmountDecimal!);
        bidDisplayQuoteTotal += Decimal.parse(element.rawAmountInQuoteDecimal!);
        return MSXDepthItemModel(
            amount: element.amount.toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: message.amountPrecision,
                isNeedGroupSeparator: false,
                scale: message.amountPrecision),
            totalAmount: element.depthAmount.toString().toDecimalString(
                minDigits: message.amountPrecision,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                scale: message.amountPrecision),
            showAmount: formatOrderBookQuantity(element.rawAmountDecimal,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: message.amountPrecision,
                scale: message.amountPrecision),
            showTotalAmount: formatOrderBookQuantity(bidDisplayTotal.toString(),
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: message.amountPrecision,
                scale: message.amountPrecision),
            amountInQuote: element.amountInQuote.toString().toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            showAmountInQuote: formatOrderBookQuantity(
                element.rawAmountInQuoteDecimal,
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            totalAmountInQuote: element.depthAmountInQuote.toString().toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            showTotalAmountInQuote: formatOrderBookQuantity(
                bidDisplayQuoteTotal.toString(),
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            price: element.price.toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: pricePrecision,
                scale: pricePrecision),
            amountDecimal: element.rawAmountDecimal,
            rawAmountDecimal: element.rawAmountDecimal,
            progress: element.depthAmount / maxVolume,
            hasOrder: element.hasOrder);
      }).toList();
      return MSXDepthComputeResp(
          symbol: data.symbol,
          needFormatted: message.needFormatted,
          bidFormattedLists: bidFormattedList,
          askFormattedList: askFormattedList,
          maxAskVolume: maxAskVolume,
          maxBidVolume: maxBidVolume,
          askList: precisionAsksList,
          bidLists: precisionBidsList);
    } catch (e) {
      // 将失败交回调度入口记录并释放运行状态，不再静默返回 null。
      throw MSXDepthComputeException(e.runtimeType.toString());
    }
  }

  /// 清理缓存同时取消等待计时器，所有成功、切币、停止和失败路径共用。
  void _clearWsBuffer() {
    _tempWsData.clear();
    _bufferedLevels = 0;
    _snapshotWaitTimer?.cancel();
    _snapshotWaitTimer = null;
  }

  /// 丢弃增量后不能继续使用旧快照：记录已丢弃的最高序号作为快照下限。
  /// 即使缓存随后为空，也只接受覆盖该序号的新快照，防止静默遗漏盘口变化。
  void _discardBufferAndResync(int throughUpdateId) {
    _synchronizationGeneration++;
    _discardedThroughUpdateId = max(_discardedThroughUpdateId, throughUpdateId);
    _clearWsBuffer();
    _fullDepthData = null;
    _lastUpdateId = 0;
    onSnapshotRequired?.call();
  }

  void _bufferDepth(MSX_DepthModel depth) {
    final levels = depth.bids.length + depth.asks.length;
    // 在入队前判断，单条超大消息也不能突破上限；整批废弃后重新同步，
    // 不采用“删最早一条后继续拼接”，因为那会破坏快照与增量的连续性。
    if (_tempWsData.length >= maxBufferedMessages ||
        _bufferedLevels + levels > maxBufferedLevels) {
      _discardBufferAndResync(depth.lastUpdateId);
      return;
    }
    _tempWsData.add(depth);
    _bufferedLevels += levels;
    _lastUpdateId = depth.lastUpdateId;
    // 从本批第一条消息开始计时，后续消息不延长等待期限。
    _snapshotWaitTimer ??= Timer(snapshotWaitTimeout, () {
      if (!_closed && _tempWsData.isNotEmpty) {
        _discardBufferAndResync(_tempWsData.last.lastUpdateId);
      }
    });
  }

  void historyCome(MSX_DepthModel depth) {
    if (_closed || symbol != depth.symbol) return;
    if (isStock) {
      // 股票 WS 为全量，保留已有行为，不进入增量缓存及重同步规则。
      _fullDepthData ??= depth;
    } else {
      if (depth.lastUpdateId < _discardedThroughUpdateId) {
        onSnapshotRequired?.call();
        return;
      }
      final merged = _mergeDepthData(depth, _tempWsData);
      if (merged == null) {
        // 快照太旧、无法接上缓存时不发布残缺盘口，继续等待补偿快照。
        onSnapshotRequired?.call();
        return;
      }
      _synchronizationGeneration++;
      _fullDepthData = merged;
      _lastUpdateId = merged.lastUpdateId;
      _discardedThroughUpdateId = 0;
      _clearWsBuffer();
    }
    _historyStreamController.sink.add(depth);
    _addData(_fullDepthData!);
  }

  void wsDataCome(MSX_DepthModel depth) {
    // 迟到的其他交易对消息不能清空当前交易对的等待缓存。
    if (_closed || symbol != depth.symbol) return;
    if (isStock) {
      _lastUpdateId = depth.lastUpdateId;
      _fullDepthData = depth;
      _addData(depth);
      return;
    }
    if (_fullDepthData == null) {
      if (_tempWsData.isNotEmpty && depth.firstUpdateId != _lastUpdateId + 1) {
        final discardedId = max(_lastUpdateId, depth.firstUpdateId - 1);
        _discardBufferAndResync(discardedId);
      }
      _bufferDepth(depth);
      return;
    }
    if (depth.lastUpdateId <= _lastUpdateId) return;
    if (depth.firstUpdateId == _lastUpdateId + 1) {
      _fullDepthData!.combine(depth);
      _fullDepthData!.lastUpdateId = depth.lastUpdateId;
      _lastUpdateId = depth.lastUpdateId;
      _addData(_fullDepthData!);
    } else {
      // 已同步盘口发生断档，同样转入有界等待状态，不展示跨越缺口的结果。
      _discardBufferAndResync(max(_lastUpdateId, depth.firstUpdateId - 1));
      _bufferDepth(depth);
    }
  }

  /// 快照必须覆盖被丢弃的序号，并与保留增量衔接；重放时推进 lastUpdateId。
  /// 修改前无法衔接也返回历史快照，可能把缺失增量的盘口当作已同步数据发布。
  /// 新逻辑先验证整段序列，再修改快照，失败返回 null 并触发补偿。
  MSX_DepthModel? _mergeDepthData(MSX_DepthModel historyData, List<MSX_DepthModel> wsData) {
    var lastId = historyData.lastUpdateId;
    final pending = <MSX_DepthModel>[];
    for (final update in wsData) {
      if (update.lastUpdateId <= lastId) continue;
      if (update.firstUpdateId > lastId + 1) return null;
      pending.add(update);
      lastId = update.lastUpdateId;
    }
    var merged = historyData;
    for (final update in pending) {
      merged = merged.combine(update);
    }
    return merged;
  }

  void _clearData() {
    _addData(MSX_DepthModel(symbol: symbol!, bids: {}, asks: {}, lastUpdateId: 0));
  }

  void _clearDepthData() {
    _synchronizationGeneration++;
    _clearWsBuffer();
    _discardedThroughUpdateId = 0;
    _lastUpdateId = 0;
    _fullDepthData = null;
  }

  void _addData(MSX_DepthModel data) {
    if (_closed) return;
    _dataRevision++;
    _streamController.sink.add(data);
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _computePending = false;
    // 取消节流订阅可释放其尾部事件和计时器；已提交的 worker 不强制中断，
    // 等待返回后由关闭/同步版本检查丢弃结果，且不再派发下一项任务。
    _depthSubscription?.cancel();
    _historySubscription?.cancel();
    _clearDepthData();
    _historyStreamController.close();
    _streamController.close();
  }

  /// 通过精度来把价格格式化一下
  /// precision 0.1 0.01 0 1 10 100
  /// price 价格
  /// isSell 卖盘还是买盘
  static double? _getFormatPriceBy(
      {required String? precision,
      required String price,
      required String mDecimalSeparator,
      required String mGroupingSeparator,
      required bool isSell}) {
    // 没有布进的话直接返回价格
    if (precision == null) {
      return price.toDouble();
    }
    if (precision.contains(".") == true) {
      int length = (precision.length) - 2;
      return price
          .toDecimalString(
              mDecimalSeparator: mDecimalSeparator,
              mGroupingSeparator: mGroupingSeparator,
              minDigits: length,
              scale: length,
              mode: !isSell ? MSXRoundingMode.floor : MSXRoundingMode.ceil)
          ?.replaceAll(mGroupingSeparator, '')
          .doubleSubmit(mDecimalSeparator: mDecimalSeparator)
          .toDoubleOrNull();
    } else {
      int length = (precision.length) - 1;
      return !isSell
          ? (((Decimal.parse(price) / Decimal.parse(pow(10, length).toDouble().toString()))
                      .floor()) *
                  BigInt.from(pow(10, length)))
              .toString()
              .toDouble()
          : (((Decimal.parse(price) / Decimal.parse(pow(10, length).toDouble().toString()))
                      .ceil()) *
                  BigInt.from(pow(10, length)))
              .toString()
              .toDouble();
    }
  }

  Stream<MSX_DepthModel> get dataStream => _streamController.stream;
}

/// 深度子线程计算消息模型
class MSXDepthComputeMessage {
  MSX_DepthModel data;
  int askLevel, bidLevel, pricePrecision, amountPrecision;
  String? depthStep;
  bool allowAmountZero; //允许数量为0
  bool needFormatted, isChineseLang, isChineseSimple;
  String mDecimalSeparator, mGroupingSeparator;
  List<double>? orderBuyingList, orderSellingList; //挂单的订单价格列表
  List<String>? orderBuyingListOfOrderId, orderSellingListOfOrderId; //挂单的订单id列表
  MSXDepthComputeMessage(
      {required this.data,
      required this.mGroupingSeparator,
      required this.mDecimalSeparator,
      required this.askLevel,
      required this.isChineseLang,
      required this.isChineseSimple,
      required this.bidLevel,
      required this.pricePrecision,
      required this.amountPrecision,
      required this.depthStep,
      required this.needFormatted,
      this.orderBuyingList,
      this.orderSellingList,
      this.allowAmountZero = false,
      this.orderBuyingListOfOrderId,
      this.orderSellingListOfOrderId});
}

class MSXDepthComputeResp {
  List<MSXDepthItem> askList;
  List<MSXDepthItem> bidLists;
  bool needFormatted;
  List<MSXDepthItemModel>? askFormattedList;
  List<MSXDepthItemModel>? bidFormattedLists;
  String symbol;
  double maxAskVolume, maxBidVolume;

  MSXDepthComputeResp(
      {required this.askList,
      required this.bidLists,
      required this.symbol,
      required this.maxAskVolume,
      required this.maxBidVolume,
      required this.needFormatted,
      this.askFormattedList,
      this.bidFormattedLists});
}

class MSXDepthContinuousException implements Exception {
  @override
  String toString() => "深度推送不连续";
}

class MSXDepthHistoryException implements Exception {
  @override
  String toString() => "深度历史和推送不能衔接";
}

class MSXDepthPriceErrorException implements Exception {
  @override
  String toString() => " 出现倒挂价格行为";
}

/// 仅携带失败类型，不把原始盘口、委托或异常文本跨 isolate 传回日志。
class MSXDepthComputeException implements Exception {
  final String causeType;
  MSXDepthComputeException(this.causeType);
}
