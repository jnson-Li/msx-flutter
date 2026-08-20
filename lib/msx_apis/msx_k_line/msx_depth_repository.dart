// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_typedef.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:get/get.dart';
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
      this.hasOrder});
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

  MSX_DepthModel.fromFuturesDepth(MSXFuturesDepth model) {
    timestamp = model.timestamp ?? 0;
    lastUpdateId = model.lastUpdateId ?? 0;
    bids = model.bids ?? <String, String>{};
    asks = model.asks ?? <String, String>{};
    symbol = model.symbol ?? '';
  }

  MSX_DepthModel.fromFuturesDepthUpdate(MSXFuturesDepthUpdate model) {
    timestamp = model.timestamp ?? 0;
    lastUpdateId = model.lastUpdateId ?? 0;
    bids = model.bids ?? <String, String>{};
    asks = model.asks ?? <String, String>{};
    firstUpdateId = model.firstUpdateId ?? 0;
    symbol = model.symbol ?? '';
  }

  /// 合并数据
  MSX_DepthModel combine(MSX_DepthModel model) {
    model.asks.forEach((key, value) {
      if (value.toDouble() == 0) {
        asks.remove(key);
      } else {
        asks[key] = value;
      }
    });

    model.bids.forEach((key, value) {
      if (value.toDouble() == 0) {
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
        onError: (e) {
          // if (_lastSymbol != null) {
          //   _getData(symbol: _lastSymbol!, limit: _limit ?? 1000);
          // }
        });
    _depthProducer.delegate = delegate;
  }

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

  /// 历史补偿请求防抖（按 symbol 500ms 内只触发一次
  final Map<String, RxInt> _historyRequestRx = {};
  final Map<String, Worker> _historyRequestWorkers = {};

  RxInt _ensureHistoryRx(String symbol) {
    final RxInt? existing = _historyRequestRx[symbol];
    if (existing != null) return existing;

    final rx = 0.obs;
    final worker = debounce<int>(rx, (int limit) {
      _getData(symbol: symbol, limit: limit);
    }, time: const Duration(seconds: 1));
    _historyRequestRx[symbol] = rx;
    _historyRequestWorkers[symbol] = worker;
    return rx;
  }

  void _enqueueHistoryRequest({required String symbol, required int limit}) {
    _ensureHistoryRx(symbol).value = limit;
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
    _getDepth(symbol: symbol, limit: limit).then((value) {
      if (value != null) {
        _depthProducer.historyCome(value);
      }
    }).onError((error, stackTrace) {
      if (error is MSXDepthHistoryException) {
        _getData(symbol: symbol, limit: limit);
      }
    });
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
    // 清理该 symbol 的历史请求防抖（GetX Worker）
    final Worker? worker = _historyRequestWorkers.remove(symbol);
    worker?.dispose();
    _historyRequestRx.remove(symbol);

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
        // Thomas: 这块会爆发大量短时间大量请求，1s内请求10次左右
        // 先使用1s 内按 symbol 防抖，避免短时间大量请求
        _enqueueHistoryRequest(symbol: symbol, limit: _limit ?? 1000);
        //_getData(symbol: symbol, limit: _limit ?? 1000);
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

  void updateOrderbookShowcount(int value) {
    _depthProducer.updateOrderbookShowcount(value);
  }

  @override
  Future<MSX_DepthModel?> _getDepth({required String symbol, required int limit}) async {
    final result = await MSXFuturesRepository(type: type).depth(symbol: symbol, level: limit);
    return result != null ? MSX_DepthModel.fromFuturesDepth(result) : null;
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

  // 历史的数据
  MSX_DepthModel? _historyData;

  // 全部处理完毕的深度数据
  MSX_DepthModel? _fullDepthData;

  // 缓存的推送深度数据
  List<MSX_DepthModel> _tempWsData = [];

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
      this.getSellOrderListOfOrderId,
      this.getBuyOrderListOfOrderId}) {
    _startListener();
  }

  // 更新盘口显示行数
  void updateOrderbookShowcount(int value) {
    _orderbookShowcount = value;
  }

  /// 修改买盘和卖盘的布进度，不设置的话就是默认
  /// 0.1 0.01 1 10 100
  void changeDepthStp(String step) {
    depthStp = step.removeGroupingSeparator()?.doubleSubmit();
    if (_fullDepthData != null) {
      _addData(_fullDepthData!);
    }
  }

  /// 修改买盘和卖盘的展示档位
  /// 精确的设置这个可以减少深度性能的计算
  void setDepthLevel(int askLevel, int bidLevel) {
    this.askLevel = askLevel;
    this.bidLevel = bidLevel;
    if (_fullDepthData != null) {
      _addData(_fullDepthData!);
    }
  }

  void changeSymbol(String? symbol) {
    if (symbol != this.symbol) {
      this.symbol = symbol;
      _historyData = null;
      _tempWsData = [];
      _lastUpdateId = 0;
      _fullDepthData = null;
      _clearData();
    }
  }

  void _startListener() {
    // 接口的历史消息立刻进行 UI 渲染
    _historyStreamController.stream.listen((e) {
      _depthDataGot();
    });
    //  ws 数据节流 300 ms 推送一次到UI线程进行渲染
    _streamController.stream
        .throttle((_) => TimerStream(true, const Duration(milliseconds: 300)),
            trailing: true, leading: false)
        .listen((e) async {
      _depthDataGot();
    });
  }

  void _depthDataGot() async {
    final groupingSeparator = MSXAppInfoManager().groupSeparator();
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();
    final appIsChineseLang = MSXAppInfoManager().languageIsChinese();
    final appIsChineseSimple = MSXAppInfoManager().languageIsSimpleChinese();
    if (_fullDepthData == null) {
      return;
    }
    final event = _fullDepthData!;
    if (event.symbol == symbol) {
      final pricePrecision = getPricePrecision?.call() ?? 6;
      final amountPrecision = getAmountPrecision?.call() ?? 4;
      final mGroupingSeparator = groupingSeparator;
      final mDecimalSeparator = decimalSeparator;
      final message = MSXDepthComputeMessage(
          needFormatted: needFormatted,
          isChineseLang: appIsChineseLang,
          isChineseSimple: appIsChineseSimple,
          mGroupingSeparator: mGroupingSeparator,
          mDecimalSeparator: mDecimalSeparator,
          depthStep: depthStp,
          data: event,
          askLevel: _orderbookShowcount ?? askLevel,
          bidLevel: _orderbookShowcount ?? bidLevel,
          orderBuyingList: getBuyOrderList?.call(),
          orderSellingList: getSellOrderList?.call(),
          orderBuyingListOfOrderId: getBuyOrderListOfOrderId?.call(),
          orderSellingListOfOrderId: getSellOrderListOfOrderId?.call(),
          allowAmountZero: isStock,
          pricePrecision: pricePrecision,
          amountPrecision: amountPrecision);

      /// 超过1000 条就移除 卖单比较大的1000条 减少计算量
      if (event.asks.length >= 2000) {
        logger.d("depth 超过 2000 条 asks");
        List<String> keys = _fullDepthData!.asks.keys.toList();
        keys.sort((a, b) => b.toDouble().compareTo(a.toDouble()));
        keys.take(1000).forEach(event.asks.remove);
      }

      /// 买单超过1000 条就移除 买单比较小的1000条 减少计算量
      if (event.bids.length >= 2000) {
        logger.d("depth 超过 2000 条 asks");
        List<String> keys = event.bids.keys.toList();
        keys.sort((a, b) => a.toDouble().compareTo(b.toDouble()));
        keys.take(1000).forEach(event.asks.remove);
      }

      /// 子isolate 进行计算逻辑
      ///
      ///
      List<String> bidsKeys = event.bids.keys.toList();
      bidsKeys.sort((a, b) => a.toDouble().compareTo(b.toDouble()));
      List<String> asksKeys = event.asks.keys.toList();
      asksKeys.sort((a, b) => a.toDouble().compareTo(b.toDouble()));

      if (message.data.asks.isNotEmpty || message.data.bids.isNotEmpty) {
        // final respNormal = await _computerDepthData(message);
        // final respNormal = await compute(_computerDepthData, message);
        final respNormal = await workerManager.execute(() => _computerDepthData(message));
        if (respNormal != null) {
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
  static Future<MSXDepthComputeResp?> _computerDepthData(MSXDepthComputeMessage message) async {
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
        // 过滤成交量为 0 的
        if (amount == 0 && !message.allowAmountZero) {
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
          tempAskLevelVolumeTotalInQuota = amount * price.toDouble();
        } else if (lastAskLevelPrice == currentLevelPrice) {
          tempAskLevelVolumeTotal += amount;
          tempAskLevelVolumeTotalInQuota += amount * price.toDouble();
        }
        if (currentLevelPrice != null) {
          if (lastAskLevelPrice != -1 && lastAskLevelPrice != currentLevelPrice) {
            precisionAsksList.add(MSXDepthItem(
                amount: tempAskLevelVolumeTotal,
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
            tempAskLevelVolumeTotalInQuota = amount * price.toDouble();
          }
          lastAskLevelPrice = currentLevelPrice;

          if (i == askPrices.length - 1) {
            precisionAsksList.add(MSXDepthItem(
                amount: tempAskLevelVolumeTotal,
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
        // 过滤成交量为 0 的
        if (amount == 0 && !message.allowAmountZero) {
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
          tempBidLevelVolumeTotalInQuota = amount * price.toDouble();
        } else if (lastBidLevelPrice == currentLevelPrice) {
          tempBidLevelVolumeTotal += amount;
          tempBidLevelVolumeTotalInQuota += amount * price.toDouble();
        }
        if (currentLevelPrice != null) {
          if (lastBidLevelPrice != -1 && lastBidLevelPrice != currentLevelPrice) {
            precisionBidsList.add(MSXDepthItem(
                amount: tempBidLevelVolumeTotal,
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
            tempBidLevelVolumeTotalInQuota = amount * price.toDouble();
          }
          lastBidLevelPrice = currentLevelPrice;
          //
          if (j == bidPrices.length - 1) {
            precisionBidsList.add(MSXDepthItem(
                amount: tempBidLevelVolumeTotal,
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
      askFormattedList = precisionAsksList.map((element) {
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
            showAmount: element.amount.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: message.amountPrecision,
                scale: message.amountPrecision),
            showTotalAmount: element.depthAmount.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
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
            showAmountInQuote: element.amountInQuote.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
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
            showTotalAmountInQuote: element.depthAmountInQuote.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
                mGroupingSeparator: message.mGroupingSeparator,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            price: element.price.toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: pricePrecision,
                scale: pricePrecision),
            amountDecimal: element.amount.toString(),
            progress: element.depthAmount / maxVolume,
            hasOrder: element.hasOrder);
      }).toList();
      // 买盘的
      bidFormattedList = precisionBidsList.map((element) {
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
            showAmount: element.amount.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
                minDigits: message.amountPrecision,
                scale: message.amountPrecision),
            showTotalAmount: element.depthAmount.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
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
            showAmountInQuote: element.amountInQuote.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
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
            showTotalAmountInQuote: element.depthAmountInQuote.toAbbreviationString(
                mDecimalSeparator: message.mDecimalSeparator,
                isChineseLanguage: message.isChineseLang,
                isChineseLanguageSimple: message.isChineseSimple,
                mGroupingSeparator: message.mGroupingSeparator,
                mode: MSXRoundingMode.truncate,
                minDigits: 6,
                scale: 6),
            price: element.price.toDecimalString(
                mDecimalSeparator: message.mDecimalSeparator,
                mGroupingSeparator: message.mGroupingSeparator,
                minDigits: pricePrecision,
                scale: pricePrecision),
            amountDecimal: element.amount.toString(),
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
    }
    return null;
  }

  void historyCome(MSX_DepthModel depth) {
    if (symbol != depth.symbol) {
      return;
    }
    _historyData = depth;
    if (isStock) {
      /// 如果ws的已经回来了，就不用更新了
      _fullDepthData ??= _historyData;
    } else {
      _fullDepthData = _mergeDepthData(_historyData!, _tempWsData);
    }
    if (_fullDepthData != null) {
      //  历史数据回来立刻提交给不延迟的 stream 显示到 UI 上
      _historyStreamController.sink.add(_historyData!);
      _addData(_fullDepthData!);
    }
  }

  void wsDataCome(MSX_DepthModel depth) {
    if (symbol != depth.symbol) {
      _tempWsData = [];
      return;
    }
    if (isStock) {
      _lastUpdateId = depth.lastUpdateId;
      _fullDepthData = depth;
      _addData(_fullDepthData!);
    } else {
      // 如果没有数据就把当前的数据缓存到数据里
      if (_fullDepthData == null) {
        if (_lastUpdateId == 0) {
          //收到第一条数据
          _tempWsData.add(depth);
          _lastUpdateId = depth.lastUpdateId;
        } else {
          if (depth.firstUpdateId == _lastUpdateId + 1) {
            // logger.d("深度 ws推送是连续的数据 没有历史数据");
            _tempWsData.add(depth);
            _lastUpdateId = depth.lastUpdateId;
          } else {
            _tempWsData.clear();
            _tempWsData.add(depth);
            _lastUpdateId = depth.lastUpdateId;
            logger.e("深度 ws推送不连续 没有历史数据");
            _fullDepthData = null;
            throw MSXDepthContinuousException();
          }
        }
      } else {
        if (_lastUpdateId + 1 == depth.firstUpdateId) {
          // logger.d("深度 ws推送是连续的数据 有历史数据");
          _lastUpdateId = depth.lastUpdateId;
          _fullDepthData!.combine(depth);
          _addData(_fullDepthData!);
        } else {
          logger.e("深度ws推送是不连续的数据 有历史数据");
          _tempWsData.clear();
          _tempWsData.add(depth);
          _fullDepthData = null;
          _lastUpdateId = depth.lastUpdateId;
          throw MSXDepthContinuousException();
        }
      }
    }
  }

  //合并历史数据
  MSX_DepthModel _mergeDepthData(MSX_DepthModel historyData, List<MSX_DepthModel> wsData) {
    if (wsData.isEmpty) {
      return historyData;
    }
    if (historyData.lastUpdateId == wsData.first.firstUpdateId - 1) {
      // 全量历史刚好在缓存队列前合并他们
      var newDepth = historyData;
      for (var e in wsData) {
        newDepth = historyData.combine(e);
      }
      _tempWsData.clear();
      return newDepth;
    }

    if (historyData.lastUpdateId >= wsData.last.lastUpdateId + 1) {
      // 全量刚好在缓存队列后
      // 直接使用历史的数据
      _tempWsData.clear();
      return historyData;
    }

    var start = wsData.indexWhere((element) =>
        (historyData.lastUpdateId + 1) >= element.firstUpdateId &&
        (historyData.lastUpdateId + 1) <= element.lastUpdateId);
    // 如果历史最后一条数据在缓存数据之间
    // 把历史和全量的进行合并他们
    if (start != -1) {
      final subList = wsData.sublist(start);
      var newDepth = historyData;
      for (var e in subList) {
        newDepth.combine(e);
      }
      _tempWsData.clear();
      return newDepth;
    }

    return historyData;
  }

  void _clearData() {
    _addData(MSX_DepthModel(symbol: symbol!, bids: {}, asks: {}, lastUpdateId: 0));
  }

  void _clearDepthData() {
    _historyData = null;
    _tempWsData = [];
    _lastUpdateId = 0;
    _fullDepthData = null;
  }

  void _addData(MSX_DepthModel data) {
    // List<String> bidsKeys = _fullDepthData!.bids.keys.toList();
    // bidsKeys.sort((a, b) => a.toDouble().compareTo(b.toDouble()));
    // List<String> asksKeys = _fullDepthData!.asks.keys.toList();
    // asksKeys.sort((a, b) => a.toDouble().compareTo(b.toDouble()));
    // // logger.d("depth fullData bidsKeys ${bidsKeys[bidsKeys.length - 1]}");
    // logger.d("depth fullData asksKeys ${asksKeys[0]}");
    _streamController.sink.add(data);
  }

  void close() {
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
