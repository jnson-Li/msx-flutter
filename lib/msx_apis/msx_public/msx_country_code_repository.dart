import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXCountryCodeRepository {
  MSXCountryCodeRepository({MSXRequest? request}) : _request = request;

  final MSXRequest? _request;
  final String uaUserPath = '/ex/user';

  /// 根据操作类型以及设备类型以及语言获取国家信息
  String get _countryInfos => '$uaUserPath/user/country/countryInfos';
}

extension MSXCountryCodeRequest on MSXCountryCodeRepository {
  /// 根据操作类型以及设备类型以及语言获取国家信息
  Future<MSXCountryInfoModel?> getCountryInfos(
      {required MSXUserBehavior userBehaviorEnum}) async {
    // 兼容仍传入旧卡业务类型的调用方，公共接口沿用 All 参数。
    final behavior = userBehaviorEnum == MSXUserBehavior.juCard
        ? MSXUserBehavior.all
        : userBehaviorEnum;
    final result = await (_request ?? MSXRequest()).get(
      path: _countryInfos,
      queryParameters: {'userBehaviorEnum': behavior.value},
    );
    return result == null ? null : MSXCountryInfoModel.fromMap(result);
  }
}
