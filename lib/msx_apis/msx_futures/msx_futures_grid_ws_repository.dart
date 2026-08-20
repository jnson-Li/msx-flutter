import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

mixin MSXFuturesGridListener {
  /// 最新价格
  void didReceiveFuturesTickerData(MSXFuturesTicker data, String symbol);
  /// 标记价格
  void didReceiveFuturesMarkPriceData(MSXFuturesPriceModel data, String symbol);
}

class MSXFuturesGridWSRepository with FuturesListener {
  MSXFuturesGridWSRepository({required this.type, required this.delegate}) {
    type.wsManager().addListener(this);
  }

  final MSXKlineMarketType type;
  final MSXFuturesGridListener? delegate;

  List<String>? _lastFollowSymbolList; // 上次订阅的交易对

  /// 移除websocket监听者
  void removeListener() {
    // 取消上一次订阅
    if (_lastFollowSymbolList != null) {
      stopMarketFollow(symbolList: _lastFollowSymbolList!);
    }
    type.wsManager().removeListener(this);
  }

  /// 开始交易对订阅
  void startMarketFollow({required List<String> symbolList}) {
    // 取消上一次订阅
    if (_lastFollowSymbolList != null) {
      stopMarketFollow(symbolList: _lastFollowSymbolList!);
    }
    final list = symbolList.toSet().toList();
    _lastFollowSymbolList = list;
    final tikcerParam = {
      'method': "subscribe",
      'params': list.map((e) => "ticker@$e").toList(),
    };
    final markPriceParam = {
      'method': "subscribe",
      'params': list.map((e) => "mark_price@$e").toList(),
    };
    type.wsManager().addChannelParam(tikcerParam, "grid_ticker");
    type.wsManager().addChannelParam(markPriceParam, "grid_mark_price");
  }

  // 停止交易对订阅
  void stopMarketFollow({required List<String> symbolList}) {
    final list = symbolList.toSet().toList();
    final tikcerParam = {
      'method': "unsubscribe",
      'params': list.map((e) => "ticker@$e").toList(),
    };
    final markPriceParam = {
      'method': "unsubscribe",
      'params': list.map((e) => "mark_price@$e").toList(),
    };
    type.wsManager().removeChannelParam(tikcerParam, "grid_ticker");
    type.wsManager().removeChannelParam(markPriceParam, "grid_mark_price");
  }

  /// 标记价格
  @override
  void didReceiveFuturesMarkPriceData(FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
    // logger.i("didReceiveFuturesMarkPriceData ${data.symbol} ${data.price}");
    final model = MSXFuturesPriceModel.fromPrice(data).copyWith(type: MSXJCCoinSelectedPrice.MARK);
    delegate?.didReceiveFuturesMarkPriceData(model, symbol);
  }

  /// ticker
  @override
  void didReceiveFuturesTickerData(FuturesWsManager manager, MSXFuturesTicker data, String symbol) {
    delegate?.didReceiveFuturesTickerData(data, symbol);
  }

}
