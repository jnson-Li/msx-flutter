import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

//
const String kCopyTradeFutures = "copy-trade-futures";
//
const String kFuturesU = "futures-u";
//
const String kFuturesC = "futures-c";
const String kFuturesSim = "futures-sim";


class MSXHomeTabSelectEvent {}

class MSXMarketTabSelectEvent {
  /// 一级 tab quota 自选 spot 现货 futures 合约
  final String? firstTab;

  /// 二级 tab
  /// 如果是一级是自选的话就是 spot 现货 futures 合约
  /// 如果是一级是现货的话就是 usd btc eth alts zone
  /// 如果是一级是合约的话就是 usd-m U本位,coin-m 币本位
  final String? secondTab;

  /// 只支持版本 如果是板块的话就是 板块id
  final String? thirdTab;

  MSXMarketTabSelectEvent({this.firstTab, this.secondTab, this.thirdTab});
}

///现货交易侧边栏
class MSXSpotTabSelectEvent {
  final String? secondTab;//plate
  final String? thirdTab;

  MSXSpotTabSelectEvent({this.secondTab, this.thirdTab});
}
/// 交易
class MSXTradeTabSelectEvent {
  // 现货还是杠杆 spot margin
  final MSXKlineMarketType? type;
  // 市场
  final String? symbol;
  // sell buy
  final String? side;

  //交易页面的tab
  final int? tabIndex;

  // 链 on chain专用
  final String? chain;
  // 合约地址 on chain专用
  final String? address;

  MSXTradeTabSelectEvent(this.symbol, this.side, this.type,{this.tabIndex, this.chain, this.address});
}

class MSXFuturesTabSelectEvent {
  // 合约类型 futures-u futures-c
  final String? type;
  // 市场
  final String? symbol;
  //  open   close
  final String? side;
  // 体验金券ID
  final String? experienceId;

  MSXFuturesTabSelectEvent({this.type, this.symbol, this.side, this.experienceId});
}

// 合约交易页面U本位、币本位tab切换
class MSXFuturesPageTabSelectEvent {
  // 合约类型 futures-u futures-c
  final String? type;
  // 市场
  final String? symbol;

  MSXFuturesPageTabSelectEvent({this.type, this.symbol});
}

class MSXFinanceTabSelectEvent {
  //  资金钱包类型
  ///finance

// index=overview 总览(默认）

// index=spot 现货

// index=margin 杠杆

// index=futures 合约

// index=stock 股票

// index=financial 理财
  final String? type;

  MSXFinanceTabSelectEvent(this.type);
}

class MSXFinanceContractSelectEvent {
  final String? tabName;
  MSXFinanceContractSelectEvent({this.tabName});
}

class MSXAppTabSelectEvent {
  
  final String? type;
  final int? index;
  /// 是否应该自动切换到「我的卡券」tab（当合约气泡显示时）
  final bool? shouldAutoSwitchToCoupons;

  MSXAppTabSelectEvent({this.type, this.index, this.shouldAutoSwitchToCoupons});
}

class MSXOnChainFavLoadEvent {
  MSXOnChainFavLoadEvent();
}

class MSXFuturesCouponsRefreshEvent {
  final MSXKlineMarketType coinType;
  MSXFuturesCouponsRefreshEvent({required this.coinType});
}
