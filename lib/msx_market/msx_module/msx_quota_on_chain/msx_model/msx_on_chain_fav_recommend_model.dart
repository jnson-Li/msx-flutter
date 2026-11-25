import 'package:dartx/dartx.dart';
import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';

class MSXOnChainFavRecommendModel {
  /// 网络
  String? chain;

  /// 代币名称
  String? symbol;

  /// 代币图标
  String? image;

  /// 网络图标
  String? chainImage;

  /// 代币合约地址
  String? contractAddress;

  /// 最新价格
  String? latestPriceInUsd;

  /// 开盘价格
  String? openPrice;

  MSXOnChainFavRecommendModel({
    this.chain,
    this.chainImage,
    this.symbol,
    this.image,
    this.contractAddress,
    this.latestPriceInUsd,
    this.openPrice,
  });

  MSXOnChainFavRecommendModel.fromJson(Map<String, dynamic> json) {
    contractAddress = json.getString('address');
    chain = json.getString('chain');
    chainImage = json.getString('chain_image');
    symbol = json.getString('symbol');
    image = json.getString('image');
    latestPriceInUsd = json.getString(
      'latest_price_in_usd',
    );
    openPrice = json.getString('open_price');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['address'] = contractAddress;
    data['chain'] = chain;
    data['chain_image'] = chainImage;
    data['symbol'] = symbol;
    data['image'] = image;
    data['latest_price_in_usd'] = latestPriceInUsd;
    data['open_price'] = openPrice;
    return data;
  }

  /// 转换为行情的数据结构
  MSXOnChainQuotaModel toQuotaModel() {
    return MSXOnChainQuotaModel(
      symbol: symbol,
      image: image,
      chain: chain,
      chainImage: chainImage,
      contractAddress: contractAddress,
      latestPriceInUsdF: latestPriceInUsd?.toDoubleOrNull(),
      openPrice: openPrice?.toDoubleOrNull(),
    );
  }
}