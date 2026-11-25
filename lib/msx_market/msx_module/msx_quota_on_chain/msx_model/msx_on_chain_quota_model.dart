
import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';

class MSXOnChainQuotaList {

  int? pageSize;
  int? pageNum;
  int? total;
  List<MSXOnChainQuotaModel>? items;

  MSXOnChainQuotaList.fromJson(Map<String, dynamic> json) {
    pageSize = json.getInt('pageSize');
    pageNum = json.getInt('pageNum');
    total = json.getInt('total');
    if (json['items'] is List) {
      items = (json['items'] as List).map(
        (e) => MSXOnChainQuotaModel.fromJson(e),
      ).toList();
    }
  }
}


class MSXOnChainQuotaModel {
  String? chain;
  String? chainCoinSymbol;//链原生代币
  String? chainImage;
  String? symbol;
  String? image;
  String? contractAddress;
  // String? latestPrice;
  String? latestPriceInUsd;
  double? latestPriceInUsdF;//最新价原始字段
  double? openPrice;
  int? numberOfHolder;
  double? tradingVolume;
  String? formattedTradingVolume;
  String? formattedTradingQuantity;
  String? tradingQuantity;
  String? poolCap;
  String? formattedPoolCap;
  String? marketCap;
  String? fullyMarketCap;
  String? formattedFullyMarketCap;
  int? isWatch;
  int? displayDecimal;
  /// 代币发射平台名称
  String? launchpad;
  /// 代币发射平台图标
  String? launchpadImage;
  /// 风险类型：0-无风险，1-榜单未收录过，2-高风险，3-禁止交易，4-黑名单
  MSXOnChainRiskType riskType = MSXOnChainRiskType.none;
  /// 风险详情: 0-无风险，1-权限未丢弃，2-合约未开源，3-貔貅币，4-代币合约异常
  MSXOnChainRiskDetail riskDetail = MSXOnChainRiskDetail.none;
  /// 是否官方认证金标
  bool? isOfficialCertGoldMark;
  /// 是否已被删除
  bool? isDeleted;

  MSXOnChainQuotaModel({
    this.chain,
    this.chainCoinSymbol,
    this.chainImage,
    this.symbol,
    this.image,
    this.contractAddress,
    this.latestPriceInUsd,
    this.latestPriceInUsdF,
    this.numberOfHolder,
    this.tradingVolume,
    this.tradingQuantity,
    this.poolCap,
    this.marketCap,
    this.fullyMarketCap,
    this.isWatch,
    this.displayDecimal,
    this.launchpad,
    this.launchpadImage,
    this.openPrice,
  });

  MSXOnChainQuotaModel.fromJson(Map<String, dynamic> json) {
    chain = json.getString('chain');
    chainCoinSymbol = json.getString('chainCoinSymbol');
    chainImage = json.getString('chainImage');
    symbol = json.getString('symbol');
    image = json.getString('image');
    contractAddress = json.getString('contractAddress');
    // latestPrice = json.getString('latestPrice');
    latestPriceInUsd = json.getString('latestPriceInUsd');
    latestPriceInUsdF = json.getDouble('latestPriceInUsdF');
    openPrice = json.getDouble('openPrice');
    numberOfHolder = json.getInt('numberOfHolder');
    tradingVolume = json.getDouble('tradingVolume');
    formattedTradingVolume = json.getString('formattedTradingVolume');
    formattedTradingQuantity = json.getString('formattedTradingQuantity');
    tradingQuantity = json.getString('tradingQuantity');
    poolCap = json.getString('poolCap');
    formattedPoolCap = json.getString('formattedPoolCap');
    marketCap = json.getString('marketCap');
    fullyMarketCap = json.getString('fullyMarketCap');
    formattedFullyMarketCap = json.getString('formattedFullyMarketCap');
    isWatch = json.getInt('isWatch');
    displayDecimal = json.getInt('displayDecimal');
    launchpad = json.getString('launchpad');
    launchpadImage = json.getString('launchpadImage');
    riskType = MSXOnChainRiskType.fromValue(json.getInt('riskType'));
    riskDetail = MSXOnChainRiskDetail.fromValue(json.getInt('riskDetail'));
    isOfficialCertGoldMark = json.getBool('isOfficialCertGoldMark');
    isDeleted = json.getBool('isDeleted');
  }

  double? get priceChange {
    if (latestPriceInUsdF != null && openPrice != null) {
      if (openPrice! == 0.0) {
        return 0;
      }
      return (latestPriceInUsdF! - openPrice!) / openPrice! * 100;
    }
    return null;
  }

  /// 展示的价格，自行处理精度的优先使用原始价格
  String? get displayPrice {
    if (latestPriceInUsdF != null) {
      return latestPriceInUsdF.toString();
    }
    return latestPriceInUsd;
  }


  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['chain'] = chain;
    data['chainCoinSymbol'] = chainCoinSymbol;
    data['symbol'] = symbol;
    data['image'] = image;
    data['contractAddress'] = contractAddress;
    // data['latestPrice'] = latestPrice;
    data['latestPriceInUsd'] = latestPriceInUsd;
    data['priceChange'] = priceChange;
    data['numberOfHolder'] = numberOfHolder;
    data['tradingVolume'] = tradingVolume;
    data['tradingQuantity'] = tradingQuantity;
    data['poolCap'] = poolCap;
    data['formattedPoolCap'] = formattedPoolCap;
    data['marketCap'] = marketCap;
    data['fullyMarketCap'] = fullyMarketCap;
    data['formattedFullyMarketCap'] = formattedFullyMarketCap;
    data['isWatch'] = isWatch;
    data['displayDecimal'] = displayDecimal;
    data['launchpad'] = launchpad;
    data['launchpadImage'] = launchpadImage;
    data['riskType'] = riskType.value;
    data['riskDetail'] = riskDetail.value;
    data['isOfficialCertGoldMark'] = isOfficialCertGoldMark;
    data['isDeleted'] = isDeleted;
    return data;
  }
}