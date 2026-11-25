import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/logger.dart';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

///原生sp的值迁移到flutter
class MSXNativeSpMigrate {



  ///迁移计价币种
  ///先看flutter缓存里有没有计价币种信息，没有的话从原生里拿试一下
  static void setNativeCurrencyCache() async {

    String currency = '';

    if(currency.isEmpty){
      currency = await MSXConvertRepository().getCurrency();
    }
    if (!MSXConvertRepository().setCurrency(currency)) {
      logger.w('Failed to restore pricing currency from local preferences');
    }
  }

  ///迁移token
  ///先看flutter缓存里有没有token信息，没有的话从原生里拿试一下
  static Future<MSXUserInfoModel?> getNativeUserInfoCache() async {
    final userInfo = await MSXUserInfoManager().getCachedUserInfo();

    if (userInfo == null) {
      String? token;

      if (token.isNullOrEmpty) {
        return null;
      } else {
        final info = await MSXUserInfoManager().getUserInfoFromApi(token: token);
        return info;
      }
    } else {
      return userInfo;
    }
  }
}
