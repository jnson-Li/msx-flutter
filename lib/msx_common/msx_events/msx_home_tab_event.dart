import 'package:msx/msx_futures/msx_core/msx_futures_enum_extension.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

//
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
  final String? secondTab; //plate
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

  final MSXSpotProduct spotProduct;

  MSXTradeTabSelectEvent(this.symbol, this.side, this.type,
      {this.tabIndex,
      this.chain,
      this.address,
      this.spotProduct = MSXSpotProduct.spot});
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

  MSXFuturesTabSelectEvent(
      {this.type, this.symbol, this.side, this.experienceId});
}

/// 交易页 query 里 `product=rwa` 表示落到 RWA 合约 Tab。
const String msxRwaFuturesTradeProduct = 'rwa';

/// 把交易按钮的 market、side、product 收成合约页能识别的事件。
MSXFuturesTabSelectEvent msxFuturesTabEventFromTradeQuery({
  required String? market,
  required String? side,
  String? product,
  String? experienceId,
}) {
  final isRwa = product == msxRwaFuturesTradeProduct;
  return MSXFuturesTabSelectEvent(
    type: isRwa ? MSXKlineMarketType.rwaFutures.futuresMarketKey() : kFuturesU,
    side: side?.toLowerCase() == 'sell' ? 'close' : 'open',
    symbol: market,
    experienceId: isRwa ? null : experienceId,
  );
}

/// RWA 合约页只接收自己的跳转，普通 U 本位页不接收 RWA 交易对。
bool msxFuturesTabEventMatches(MSXKlineMarketType coinType, String? eventType) {
  if (eventType == MSXKlineMarketType.rwaFutures.futuresMarketKey()) {
    return coinType == MSXKlineMarketType.rwaFutures;
  }
  if (coinType == MSXKlineMarketType.rwaFutures) {
    return false;
  }
  return (eventType == kFuturesU) == coinType.isUBased;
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

/// 底部导航切换到钱包（XCard）Tab 事件
class MSXXcardTabSelectEvent {
  const MSXXcardTabSelectEvent();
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

  bool appliesTo(MSXKlineMarketType market, int session) => coinType == market;
}

/// 兑换成功后，通知同一登录会话的合约页刷新共用卡券列表。
class MSXFuturesCouponRedeemedEvent extends MSXFuturesCouponsRefreshEvent {
  MSXFuturesCouponRedeemedEvent({required super.coinType, required this.session});

  final int session;

  @override
  bool appliesTo(MSXKlineMarketType market, int session) =>
      this.session == session;
}

/// 列表成功刷新后同步同市场的卡券页签数量。
class MSXFuturesCouponCountEvent {
  const MSXFuturesCouponCountEvent(this.coinType, this.count, this.session);

  final MSXKlineMarketType coinType;
  final int count;
  final int session;
}
