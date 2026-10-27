import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';

abstract class MSXTradeListener {
  void didReceiveTradeRecentDatas(List<MSXTradeModel> datas,
      {required bool isFull, required String symbol});
}

class MSXTradeModel {
  /// 成交时间
  int? time;

  /// 成交价
  String? price;

  /// 成交量
  String? amount;

  /// 交易对
  String? symbol;

  /// 方向 是否是买
  bool? isBuy;

  ///股票专用 方向,0默认方向 1买入 2卖出
  int? direction;

  MSXTradeModel({this.time, this.price, this.amount, this.symbol, this.isBuy, this.direction});
}

abstract class MSXTradeRepository {
  MSXTradeRepository({this.delegate});

  MSXTradeListener? delegate;

  /// 上次订阅的市场
  String? _lastSymbol;

  /// 开始订阅
  void startTradeFollow({required String symbol, required int limit}) {
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }

    _getData(symbol: symbol, limit: limit);
  }

  /// 停止订阅
  void stopTradeFollow() {
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }
  }

  /// 请求行情
  void _getData({required String symbol, required int limit}) {
    _getTrade(symbol: symbol, limit: limit).then((value) {
      _addFollow(symbol: symbol);
    }).onError((error, stackTrace) => null);
  }

  Future<dynamic> _getTrade({required String symbol, required int limit});

  /// 开始订阅
  void _addFollow({required String symbol}) {
    _lastSymbol = symbol;

    _addTradeFollow(symbol: symbol);
  }

  void _addTradeFollow({required String symbol});

  /// 取消订阅
  void _removeFollow({required String symbol}) {
    _lastSymbol = null;

    _removeTradeFollow(symbol: symbol);
  }

  void _removeTradeFollow({required String symbol});
}

class MSXSpotTradeRepository extends MSXTradeRepository with SpotPublicListener {
  MSXSpotTradeRepository({super.delegate});

  @override
  Future<dynamic> _getTrade(
      {required String symbol, required int limit}) async {
    final result =
        await MSXSpotRepository().tradeRecent(symbol: symbol, limit: limit);
    if (result != null) {
      delegate?.didReceiveTradeRecentDatas(
          result.map((e) => e.toTradeRecordModel()).toList(),
          isFull: true,
          symbol: symbol);
    }
    return;
  }

  @override
  void _addTradeFollow({required String symbol}) {
    SpotPublicWsManager()
        .addChannel(SpotPublicTopic(SpotPublicEvent.trade, args: [symbol]));
    SpotPublicWsManager().addListener(this);
  }

  @override
  void _removeTradeFollow({required String symbol}) {
    SpotPublicWsManager()
        .removeChannel(SpotPublicTopic(SpotPublicEvent.trade, args: [symbol]));
    SpotPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveTradeData(
      SpotPublicWsManager manager, MSXSpotTrade data, String symbol) {
    delegate?.didReceiveTradeRecentDatas([data.toTradeRecordModel()],
        isFull: false, symbol: symbol);
  }
}

class MSXStockTradeRepository extends MSXTradeRepository with StockPublicListener {
  MSXStockTradeRepository({super.delegate});

  @override
  Future<dynamic> _getTrade(
      {required String symbol, required int limit}) async {
    final result =
    await MSXStocksApi.tradeRecent(symbol: symbol, limit: limit);
    if (result != null) {
      delegate?.didReceiveTradeRecentDatas(
          result.map((e) => e.toTradeRecordModel()).toList(),
          isFull: true,
          symbol: symbol);
    }
    return;
  }

  @override
  void _addTradeFollow({required String symbol}) {
    StockPublicWsManager()
        .addChannel(StockPublicTopic(StockPublicEvent.trade, args: [symbol]));
    StockPublicWsManager().addListener(this);
  }

  @override
  void _removeTradeFollow({required String symbol}) {
    StockPublicWsManager()
        .removeChannel(StockPublicTopic(StockPublicEvent.trade, args: [symbol]));
    StockPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveTradeData(
      StockPublicWsManager manager, MSXSpotTrade data, String symbol) {
    delegate?.didReceiveTradeRecentDatas([data.toTradeRecordModel()],
        isFull: false, symbol: symbol);
  }
}


class MSXFuturesTradeRepository extends MSXTradeRepository with FuturesListener {
  MSXFuturesTradeRepository({required this.type, super.delegate});

  final MSXKlineMarketType type;

  /// 成交列表把 isBuy 画成跌色。现货用它表示卖方主动成交。
  /// RWA 合约同样让卖方吃单走跌色，买方吃单走涨色。
  bool get _colorLikeSpot => type == MSXKlineMarketType.rwaFutures;

  @override
  Future<dynamic> _getTrade(
      {required String symbol, required int limit}) async {
    final result =
        await MSXFuturesRepository(type: type).deal(symbol: symbol, num: limit);
    if (result != null) {
      delegate?.didReceiveTradeRecentDatas(
          result
              .map((e) => e.toTradeRecordModel(rwa: _colorLikeSpot))
              .toList(),
          isFull: true,
          symbol: symbol);
    }
    return;
  }

  @override
  void _addTradeFollow({required String symbol}) {
    type
        .wsManager()
        .addChannel(FuturesTopic(FuturesEvent.trade, args: [symbol]));
    type.wsManager().addListener(this);
  }

  @override
  void _removeTradeFollow({required String symbol}) {
    type
        .wsManager()
        .removeChannel(FuturesTopic(FuturesEvent.trade, args: [symbol]));
    type.wsManager().removeListener(this);
  }

  // MARK: - FuturesListener

  @override
  void didReceiveFuturesTradeData(
      FuturesWsManager manager, MSXFuturesTrade data, String symbol) {
    delegate?.didReceiveTradeRecentDatas(
        [data.toTradeRecordModel(rwa: _colorLikeSpot)],
        isFull: false,
        symbol: symbol);
  }
}

extension MSXSpotTradeExt on MSXSpotTrade {
  MSXTradeModel toTradeRecordModel() {
    return MSXTradeModel(
        time: time,
        price: price,
        amount: quantity,
        symbol: symbol,
        isBuy: buyerMaker,
        direction: direction
    );
  }
}

extension MSXFuturesTradeExt on MSXFuturesTrade {
  /// ASK 卖方主动成交对应跌色，BID 买方主动成交对应涨色。
  /// 列表里 isBuy 为 true 才会画成跌色。
  MSXTradeModel toTradeRecordModel({bool rwa = false}) {
    return MSXTradeModel(
        time: time,
        price: price,
        amount: amount,
        symbol: symbol,
        isBuy: type == 'ASK');
  }
}
