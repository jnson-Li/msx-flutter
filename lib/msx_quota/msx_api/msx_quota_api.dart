import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

class MSXQuotaApi {
  //获取合约交易对开盘价列表的接口
  static Future<List<MSXOpenPriceBean>> getFutureOpenPrice() async {
    try {
      Map<String, dynamic> params = {};
      params['timezone'] = timeZoneSettingController.timezone;
      final resultJson = await MSXRequest().get(
          path: '/ex/future-u/market/public/q/open-price', queryParameters: params);

      if (resultJson is List) {
        var list =
        resultJson.map((e) => MSXOpenPriceBean.fromJson(e)).toList();
        return list;
      }
    } catch (e) {}

    return [];
  }

  //获取现货交易对开盘价列表的接口
  static Future<List<MSXOpenPriceBean>> getSpotOpenPrice() async {
    try {
      Map<String, dynamic> params = {};
      params['timezone'] = timeZoneSettingController.timezone;
      final resultJson = await MSXRequest().get(
          path: '/ex/spot/market/public/kline/open-price', queryParameters: params);

      if (resultJson is List) {
        var list =
        resultJson.map((e) => MSXOpenPriceBean.fromJson(e)).toList();
        return list;
      }
    } catch (e) {}

    return [];
  }


}
