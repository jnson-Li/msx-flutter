import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_apis/msx_k_line/msx_trade_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  // 只移除无效参数，成交原始字段和现有颜色标志不应发生变化。
  test('共享成交转换保持原始字段及方向标志', () {
    final trade = MSXFuturesTrade(time: 1000, price: '350', amount: '0.5',
        type: 'BID', symbol: 'AAPLUSDT').toTradeRecordModel();
    expect(trade.time, 1000);
    expect(trade.price, '350');
    expect(trade.amount, '0.5');
    expect(trade.symbol, 'AAPLUSDT');
    expect(trade.isBuy, isFalse);
  });

  // 直接投递回调验证两类市场的真实 Repository 转换，不连接 WebSocket。
  // isBuy 是历史字段名，列表将 true 显示为跌色、false 显示为涨色。
  for (final market in [MSXKlineMarketType.uType, MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures]) {
    for (final side in ['BID', 'ASK']) {
      test('$market 的 $side 成交颜色及回调参数保持一致', () {
        final listener = _TradeListener();
        final repository = MSXFuturesTradeRepository(type: market, delegate: listener);
        repository.didReceiveFuturesTradeData(_UnusedWsManager(),
            MSXFuturesTrade(type: side, price: '350', amount: '0.5'), 'AAPLUSDT');
        expect(listener.trades.single.isBuy, side == 'ASK');
        expect(listener.trades.single.price, '350');
        expect(listener.trades.single.amount, '0.5');
        expect(listener.full, isFalse);
        expect(listener.symbol, 'AAPLUSDT');
      });
    }
  }
}

// 回调参数只用于接口签名；替身不创建连接，意外访问未实现能力时由测试报错。
class _UnusedWsManager implements FuturesWsManager {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 记录调用方实际收到的数据和回调上下文，用于断言 Repository 转换结果。
class _TradeListener implements MSXTradeListener {
  List<MSXTradeModel> trades = [];
  bool? full;
  String? symbol;

  @override
  void didReceiveTradeRecentDatas(List<MSXTradeModel> datas,
      {required bool isFull, required String symbol}) {
    trades = datas;
    full = isFull;
    this.symbol = symbol;
  }
}
