import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';

class MSXOnChainTokenDetailModel extends MSXOnChainQuotaModel {

  String? websiteUrl; //官网url
  String? twitterUrl; //社交媒体twitter
  String? telegramUrl; //社交媒体telegram
  String? browserUrl; //区块链浏览器url
  int? createTs; //发行时间、unix时间戳、秒
  bool? notFreeze; //是否不可冻结
  bool? notMint; //是否不可铸币
  bool? liquidityLocked; //是否流动性锁定
  String? top10Positions; //top10持仓百分比
  List<MSXLiquidity>? tokenLiquidities;

  MSXOnChainTokenDetailModel.fromJson(Map<dynamic, dynamic> json) {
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
    tradingQuantity = json.getString('tradingQuantity');
    poolCap = json.getString('poolCap');
    formattedPoolCap = json.getString('formattedPoolCap');
    marketCap = json.getString('marketCap');
    fullyMarketCap = json.getString('fullyMarketCap');
    formattedFullyMarketCap = json.getString('formattedFullyMarketCap');
    isWatch = json.getInt('isWatch');
    displayDecimal = json.getInt('displayDecimal');
    websiteUrl = json.getString('websiteUrl');
    twitterUrl = json.getString('twitterUrl');
    telegramUrl = json.getString('telegramUrl');
    browserUrl = json.getString('browserUrl');
    createTs = json.getInt('createTs');
    notFreeze = json.getBool('notFreeze');
    notMint = json.getBool('notMint');
    liquidityLocked = json.getBool('liquidityLocked');
    top10Positions = json.getString('top10Positions');
    formattedTradingVolume = json.getString('formattedTradingVolume');
    formattedTradingQuantity = json.getString('formattedTradingQuantity');
    launchpad = json.getString('launchpad');
    launchpadImage = json.getString('launchpadImage');
    riskType = MSXOnChainRiskType.fromValue(json.getInt('riskType'));
    riskDetail = MSXOnChainRiskDetail.fromValue(json.getInt('riskDetail'));
    isOfficialCertGoldMark = json.getBool('isOfficialCertGoldMark');
    isDeleted = json.getBool('isDeleted');

    tokenLiquidities = json
        .getList('tokenLiquidities')
        .map(
          (e) => MSXLiquidity.fromJson(e),
        )
        .toList();
  }
}

class MSXLiquidity {
  String? baseSymbol; //基础代币
  String? baseAddress; //基础地址
  String? baseImage; //基础代币图片
  String? baseAmount; //基础代币数量
  String? baseValueUsd; //基础代币usd价值
  String? quoteSymbol; //报价货币
  String? quoteAddress; //报价货币地址
  String? quoteImage; //报价货币图片
  String? quoteAmount; //报价货币数量
  String? quoteValueUsd; //报价代币usd价值
  String? dexName; //交易平台名称
  String? dexLogo; //交易平台名称
  String? poolValue; //SOL计价池子价值
  String? poolValueUsd; //USD计价池子价值,KMB显示
  String? poolAddress; //池子地址
  String? poolExplorerUrl; //池子Url

  MSXLiquidity.fromJson(Map<String, dynamic> json) {
    baseSymbol = json.getString('baseSymbol');
    baseAddress = json.getString('baseAddress');
    baseImage = json.getString('baseImage');
    baseAmount = json.getString('baseAmount');
    baseValueUsd = json.getString('baseValueUsd');
    quoteSymbol = json.getString('quoteSymbol');
    quoteAddress = json.getString('quoteAddress');
    quoteImage = json.getString('quoteImage');
    quoteAmount = json.getString('quoteAmount');
    quoteValueUsd = json.getString('quoteValueUsd');
    dexName = json.getString('dexName');
    dexLogo = json.getString('dexLogo');
    poolValue = json.getString('poolValue');
    poolValueUsd = json.getString('poolValueUsd');
    poolAddress = json.getString('poolAddress');
    poolExplorerUrl = json.getString('poolExplorerUrl');
  }
}
