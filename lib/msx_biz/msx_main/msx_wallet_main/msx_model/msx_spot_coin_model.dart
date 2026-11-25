
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXWalletSpotCoinModel {
  // 币种id
  String? coinId;
  // 币种logo
  String? coinLogo;
  // 币种名称
  String? coinName;
  // 币种全称
  String? coinFullName;
  // 币种可用额度
  String? coinAvailableQuota;
  // 币种冻结额度
  String? coinFreezeQuota;
  // 折合额度
  String? coinConvertAmount;
  // 详情页面需要字段
  // 充值状态[0=关;1=开]
  int? depositStatus;
  // 提现状态[0=关;1=开]
  int? withdrawStatus;
  // 划转开关[0=关;1=开]
  int? transferEnabled;
  // 小额资产兑换开关[0=关;1=开]
  int? convertEnabled;
  // 币种精度
  int? coinPrecision;
  // 币种权重
  int? coinWeight;
  // 总资产
  String? coinTotalAmount;

//是否上架。 1上架，0:下架
  int? isListing;

  String? displayName;
  double convertedAmountAsDouble() {
    return coinConvertAmount?.reverseFormat() ?? 0;
  }

  MSXWalletSpotCoinModel();
}
