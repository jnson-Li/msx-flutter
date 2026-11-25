import 'package:msx/msx_extension/msx_json_extension.dart';

class MSXOnChainTickerModel {
  String? address;//合约地址
  int? time;//最新时间(time)，毫秒
  String? price;//最新价格(latestPriceInUsd)
  double? originPrice;//最新价格(latestPriceInUsd)原始数据
  double? openPrice;//开盘价
  String? holders;//持仓地址(numberOfHolder)
  String? marketCap;//流通市值(formattedFullyMarketCap)
  String? vol;//成交额(formattedTradingVolume)
  double? originVol;//成交额(formattedTradingVolume) -原始数据
  String? poolCap;//流动性(USD)(formattedPoolCap)
  String? notFormattedPoolCap;//未BMK格式化流动性(USD)(notFormattedPoolCap)
  String? quantity;// 成交量(formattedTradingQuantity)
  String? poolAddress;// 池子地址(poolAddress)
  String? poolValueUsd;// 池子总价值(poolValueUsd)
  String? baseAmount;// 基础币数量(baseAmount)
  String? quoteAmount;// 报价币数量(quoteAmount)
  String? baseValueUsd;// 基础币USD价值,KMB格式
  String? quoteValueUsd;// 报价币USD价值,KMB格式

  /// k线页专用 start
  String? top10Positions;// Top10 持仓(top10Positions)
  bool? notFreeze;// 不可冻结(notFreeze), 1 -> true, 0 -> false
  bool? notMint;// 不可铸币(notMint), 1 -> true, 0 -> false
  bool? liquidityLocked;// 流动性锁定(liquidityLocked), 1 -> true, 0 -> false
  /// k线页专用 end

  MSXOnChainTickerModel.fromJson(Map<String, dynamic> json) {
    address = json.getString('s');
    time = json.getInt('t');
    price = json.getString('lpiu');
    originPrice = json.getDouble(
      'lpiuF',
    );
    openPrice = json.getDouble('op');
    holders = json.getString('noh');
    marketCap = json.getString('ffmc');
    vol = json.getString('ftv');
    originVol = json.getDouble('ftvF');
    poolCap = json.getString('fpc');
    notFormattedPoolCap = json.getString('nfpc');
    quantity = json.getString('ftq');
    top10Positions = json.getString('tp');
    notFreeze = json.getBool('nf');
    notMint = json.getBool('nm');
    liquidityLocked = json.getBool('ll');
    poolAddress = json.getString('pa');
    poolValueUsd = json.getString('pv');
    baseAmount = json.getString('ba');
    quoteAmount = json.getString('qa');
    baseValueUsd = json.getString('bvu');
    quoteValueUsd = json.getString('qvu');
  }

  //涨跌幅(priceChange) 0.5 -> 0.5%
  double? get priceChange {
    if (originPrice != null && openPrice != null) {
      if (openPrice! == 0.0) {
        return 0;
      }
      return (originPrice! - openPrice!) / openPrice! * 100;
    }
    return null;
  }

  /// 展示的价格，自行处理精度的优先使用原始价格
  String? get displayPrice {
    if (originPrice != null) {
      return originPrice.toString();
    }
    return price;
  }
}