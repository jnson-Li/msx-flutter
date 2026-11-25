import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

class MSXMiniKlineMarketController extends ChangeNotifier {
  String? symbol;
  String? marketType;
  bool isUpdateSymbol = false;

  /// 最新价（展示最新价/计算持仓未实现盈亏）
  double? newPrice;
  bool isUpdateNewPrice = false;

  /// 标记价格（计算持仓未实现盈亏）
  double? markPrice;
  bool isUpdateMarkPrice = false;

  /// 深度买一卖一
  double? seller1stPrice;
  double? buyer1stPrice;
  bool isUpdateAskBid = false;

  /// 现货当前委托
  List<MSXSpotOrderInfo>? spotOpenOrders;
  bool isUpdateSpotOpenOrders = false;

  /// 持仓
  List<MSXFuturesPosition>? positions;
  bool isUpdatePositions = false;

  bool isUpdateFuturesOpenOrders = false;

  // 限价｜市价
  List<MSXFuturesOrderModel>? futuresOrder;

  // 止盈止损
  List<MSXFuturesOrderModel>? futuresStopPL;

  // 计划委托
  List<MSXFuturesOrderModel>? futuresEntrust;

  // 跟踪委托
  List<MSXFuturesOrderModel>? futuresTrack;

  /// 切换市场
  changeMiniKChartSymbol(String marketType, String symbol) {
    this.symbol = symbol;
    this.marketType = marketType;
    isUpdateSymbol = true;
    notifyListeners();
    isUpdateSymbol = false;
  }

  /// 行情更新
  updateNewPrice(double? newPrice) {
    this.newPrice = newPrice;
    isUpdateNewPrice = true;
    notifyListeners();
    isUpdateNewPrice = false;
  }

  /// 标价价格更新
  updateMarkPrice(double? markPrice) {
    this.markPrice = markPrice;
    isUpdateMarkPrice = true;
    notifyListeners();
    isUpdateMarkPrice = false;
  }

  /// 更新买一卖一价
  updateBestAskAndBid(double? seller1stPrice, double? buyer1stPrice) {
    this.seller1stPrice = seller1stPrice;
    this.buyer1stPrice = buyer1stPrice;
    isUpdateAskBid = true;
    notifyListeners();
    isUpdateAskBid = false;
  }

  /// 更新现货当前委托
  updateSpotOpenOrders(List<MSXSpotOrderInfo>? spotOpenOrders) {
    this.spotOpenOrders = spotOpenOrders;
    isUpdateSpotOpenOrders = true;
    notifyListeners();
    isUpdateSpotOpenOrders = false;
  }

  /// 更新合约持仓
  updateFuturesPositions(List<MSXFuturesPosition>? positions) {
    this.positions = positions;
    isUpdatePositions = true;
    notifyListeners();
    isUpdatePositions = false;
  }

  /// 更新合约当前委托
  updateFuturesOpenOrders(
      List<MSXFuturesOrderModel>? futuresOrder,
      List<MSXFuturesOrderModel>? futuresStopPL,
      List<MSXFuturesOrderModel>? futuresEntrust,
      List<MSXFuturesOrderModel>? futuresTrack) {
    this.futuresOrder = futuresOrder;
    this.futuresStopPL = futuresStopPL;
    this.futuresEntrust = futuresEntrust;
    this.futuresTrack = futuresTrack;
    isUpdateFuturesOpenOrders = true;
    notifyListeners();
    isUpdateFuturesOpenOrders = false;
  }
}
