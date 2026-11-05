// import 'package:frame/common/common_export.dart';
// import 'package:frame/constants/environment_const.dart';
// import 'package:shared_data/service/config_service.dart';

class MSXCommonlH5Url {
  MSXCommonlH5Url._();

  /// 福利中心
  static const wealCenterUrl = 'benefit-center?hidNav=true';

  /// Pre-IPO
  static const preIPOUrl = 'preipo?hidNav=true';

  ///福利中心使用卷
  static const wealCenterUseUrl =
      'activity/coupon?hidNav=true&page=weal&status=0';

  /// 算力补贴url
  static const powerSubsidyUrl = 'futures/hash-rate?hidNav=false';

  /// 福利中心
  static const rateDiscount = 'rate';

  ///充值引导
  static const DEPOSIT_GUIDE = '/deposit-guide?hidNav=false';

  /// about US
  static const about = '/about';

  ///引导3ds
  static const guide3DS = 'dsAuth?hidNav=true';

  ///绑卡
  static const msxPayBindCard = 'jupay-bindcard?hidNav=false&backToFinish=true';

  ///订单成功
  static const msxPayOrder = 'jupay-order?hidNav=false&backToFinish=true';
}
