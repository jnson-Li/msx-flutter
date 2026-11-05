
import 'package:msx/msx_apis/msx_public/msx_country_code_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';

/// 国家缓存
class MSXCountryCacheManager {
  /// 获取全部国家
  MSXCountryInfoModel? all;

  /// jumio初级认证获取国家
  // MSXCountryInfoModel? jumioKyc;

  /// 手机号注册或手机号换绑或者手机号认证获取国家
  MSXCountryInfoModel? mobile;

  /// 邮箱注册获取没有被限制注册的国家
  MSXCountryInfoModel? reg;

  /// jc初级认证获取国家
  MSXCountryInfoModel? jcKyc;

  /// kyc页面获取国家
  MSXCountryInfoModel? kycAuth;

  /// kyc页面获取国家
  MSXCountryInfoModel? msxCard;

  MSXCountryCacheManager._internal();

  factory MSXCountryCacheManager() => _instance;

  static final MSXCountryCacheManager _instance = MSXCountryCacheManager._internal();

  /// 刷新国家缓存
  void refreshCountryCache() {
    for (var behavior in MSXUserBehavior.values) {
      if(behavior.value==MSXUserBehavior.msxCard.value){
        return;
      }
      MSXCountryCodeRepository()
          .getCountryInfos(userBehaviorEnum: behavior)
          .then((value) {
        _setInfo(value, behavior);
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    }
  }

  Future<MSXCountryInfoModel?> getCountryInfo(
      {required MSXUserBehavior behavior}) async {
    MSXCountryInfoModel? info = _getInfo(behavior);
    if (info == null) {
      try {
        info = await MSXCountryCodeRepository().getCountryInfos(
            userBehaviorEnum: behavior);
        _setInfo(info, behavior);
        return info;
      } catch (e) {
        return null;
      }
    } else {
      return info;
    }
  }

  MSXCountryInfoModel? _getInfo(MSXUserBehavior behavior) {
    switch (behavior) {
      case MSXUserBehavior.all:
        return all;
      // case MSXUserBehavior.jumioKyc:
      //   return jumioKyc;
      case MSXUserBehavior.mobile:
        return mobile;
      case MSXUserBehavior.reg:
        return reg;
      case MSXUserBehavior.jcKyc:
        return jcKyc;
      case MSXUserBehavior.kycAuth:
        return kycAuth;
      case MSXUserBehavior.msxCard:
        return msxCard;
        break;
    }
  }

  void _setInfo(MSXCountryInfoModel? info, MSXUserBehavior behavior) async {
    switch (behavior) {
      case MSXUserBehavior.all:
        all = info;
        break;
      // case MSXUserBehavior.jumioKyc:
      //   jumioKyc = info;
      //   break;
      case MSXUserBehavior.mobile:
        mobile = info;
        break;
      case MSXUserBehavior.reg:
        reg = info;
        break;
      case MSXUserBehavior.jcKyc:
        jcKyc = info;
        break;
      case MSXUserBehavior.kycAuth:
        kycAuth = info;
        break;
      case MSXUserBehavior.msxCard:
        msxCard =info;
        break;
    }
  }


}
