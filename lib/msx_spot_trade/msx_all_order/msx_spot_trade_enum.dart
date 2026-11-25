import 'package:dartx/dartx.dart';

enum MSXBizType {
  spot('SPOT'),
  // etf('ETF'),
  lever('LEVER'),
  futures('FUTURES'),
  onChain('onChain'),
  stock('EQUITY');

  final String value;

  const MSXBizType(this.value);

  // bool isEtf(){
  //   return this == MSXBizType.etf;
  // }

  static MSXBizType? fromString(dynamic value) =>
      MSXBizType.values.firstOrNullWhere(
        (element) => element.value == value,
      );
}

enum MSXSymbolType {
  normal('normal');

  final String value;

  const MSXSymbolType(this.value);
}

enum MSXSpotOrderType {
  current, //当前委托
  history, //历史委托
  deal, //成交历史
  loan, //借款历史
  repayment, //还款历史
  interest //利息历史
}

enum MSXSpotTradeSide {
  buy('BUY'),
  sell('SELL');

  final String value;

  const MSXSpotTradeSide(this.value);

  static MSXSpotTradeSide? fromString(dynamic value) => MSXSpotTradeSide.values
      .firstOrNullWhere((element) => element.value == value);
}

enum MSXOrderType {
  limit('LIMIT'),
  market('MARKET'),
  profitLoss('ENTRUST_PROFIT'), //止盈止损
  tracking('ENTRUST_TRACK'); //跟踪委托

  final String value;

  const MSXOrderType(this.value);
}

enum MSXSpotTradeScreenType {
  all, //全部的筛选条件：交易对，方向，日期，订单类型，状态
  deal, //交易对，方向，日期
  other //交易对，日期
}

enum MSXOrderStatus {
  partiallyFilled('PARTIALLY_FILLED'), //部分成交
  filled('FILLED'), //完全成交
  canceled('CANCELED'), //已撤销
  pendingCancel('PENDING_CANCEL'), // 待撤销
  newError('NEW_ERROR'), // 报单失败
  rejected('REJECTED'), //平台拒单---页面中归为已撤销
  expired('EXPIRED'), //已过期
  news('NEW'), //待激活或待触发:activeState = INACTIVE是待激活
  triggered('TRIGGERED'); //已触发

  final String value;

  const MSXOrderStatus(this.value);

  static MSXOrderStatus? fromString(dynamic value) =>
      MSXOrderStatus.values.firstOrNullWhere((element) => element.value == value);
}

enum MSXTakerMaker {
  taker('TAKER'),
  maker('MAKER');

  final String value;

  const MSXTakerMaker(this.value);

  static MSXTakerMaker? fromString(dynamic value) =>
      MSXTakerMaker.values.firstOrNullWhere((element) => element.value == value);
}

/// 链上委托类型
enum MSXOnChainEntrustType {
  /// 当前委托
  current('current'),

  /// 历史委托
  history('history');

  final String value;

  const MSXOnChainEntrustType(this.value);

  static MSXOnChainEntrustType? fromString(dynamic value) =>
      MSXOnChainEntrustType.values
          .firstOrNullWhere((element) => element.value == value);
}
