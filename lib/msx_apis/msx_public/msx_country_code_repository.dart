import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCountryCodeRepository {
  final String uaUserPath = '/ex/user';

  /// 根据操作类型以及设备类型以及语言获取国家信息
  String get _countryInfos => '$uaUserPath/user/country/countryInfos';
}

extension MSXCountryCodeRequest on MSXCountryCodeRepository {
  /// 根据操作类型以及设备类型以及语言获取国家信息
  /// [userBehaviorEnum] available values: All, JUMIO_KYC, MOBILE, REG, JC_KYC
  Future<MSXCountryInfoModel?> getCountryInfos(
      {required MSXUserBehavior userBehaviorEnum}) async {
    var parameters = {'userBehaviorEnum': userBehaviorEnum.value==MSXUserBehavior.msxCard.value?MSXUserBehavior.all.value:userBehaviorEnum.value};
    final result =
        await MSXRequest().get(path: _countryInfos, queryParameters: parameters);
    MSXCountryInfoModel? countryInfoModel;
    countryInfoModel=result != null ? MSXCountryInfoModel.fromMap(result) : null;
    ///todo 临时处理jucard国籍，后期建议新增枚举后端去筛选
    if(userBehaviorEnum.value==MSXUserBehavior.msxCard.value)
    await getMSXCardCountryLimitList(countryInfoModel);
    return countryInfoModel;
  }

  ///临时处理jucard居住国籍数据
  Future<MSXCountryInfoModel?> getMSXCardCountryLimitList(
      MSXCountryInfoModel? countryInfoModel) async {
    List<String>? limitCountry =
    await MSXCardRepository().requestCountryLimitList();
    countryInfoModel?.countryList?.removeWhere(
            (country) => limitCountry?.contains(country.shortNameAlph3)??false);
    return countryInfoModel;
  }
}
