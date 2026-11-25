import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';

/// 未登录状态，本地Cache的自选数据结构，新逻辑优化点如下：
/// 1. 旧的数据结构为 MSXOnChainQuotaModel，太多字段，容易达到本地缓存的阀值导致缓存失败
/// 2. 未登录状态下存储的代币信息并不是最新的，对业务会造成数据污染（比如代币风险配置、发射图标、价格等中途会发生改变的一些值）
///
/// 优化后仅保存网络、名称、合约地址字段，配合 /token/detail/batch 接口获取最新的代币信息
class MSXOptionalSymbolCacheModel {
  /// 代币网络
  String? chain;

  /// 代币网络
  String? symbol;

  /// 代币合约地址
  String? address;

  MSXOptionalSymbolCacheModel({
    this.chain,
    this.symbol,
    this.address,
  });

  MSXOptionalSymbolCacheModel.fromJson(Map<String, dynamic> json) {
    chain = json.getString('chain');
    symbol = json.getString('symbol');
    address = json.getString(
      'address',
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['chain'] = chain;
    data['symbol'] = symbol;
    data['address'] = address;
    return data;
  }

  MSXOptionalSymbolCacheModel.fromQuotaModel(MSXOnChainQuotaModel model) {
    chain = model.chain;
    symbol = model.symbol;
    address = model.contractAddress;
  }
}
