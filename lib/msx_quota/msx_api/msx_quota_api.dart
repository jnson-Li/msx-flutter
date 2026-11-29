import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

class MSXQuotaApi {
  /// 合约今开。币合约默认传 `0`，RWA 合约传 `1`。
  static Future<List<MSXOpenPriceBean>> getFutureOpenPrice({
    String? assetType,
  }) async {
    try {
      final params = <String, dynamic>{
        'timezone': timeZoneSettingController.timezone,
        // 不传 assetType 会返回全部品种，币合约默认传 0。
        'assetType': assetType ?? msxCryptoFuturesAssetType,
      };
      final resultJson = await MSXRequest().get(
          path: '/ex/future-u/market/public/q/open-price',
          queryParameters: params);

      if (resultJson is List) {
        return resultJson.map((e) => MSXOpenPriceBean.fromJson(e)).toList();
      }
    } catch (e, s) {
      logger.e('合约开盘价加载失败', error: e, stackTrace: s);
    }

    return [];
  }

  //获取现货交易对开盘价列表的接口。RWA 现货传 assetType=1。
  static Future<List<MSXOpenPriceBean>> getSpotOpenPrice({int? assetType}) async {
    try {
      Map<String, dynamic> params = {};
      params['timezone'] = timeZoneSettingController.timezone;
      // 不传 assetType 会返回全部品种，币币默认传 0。
      params['assetType'] = assetType ?? msxCryptoSpotAssetType;
      final resultJson = await MSXRequest().get(
          path: '/ex/spot/market/public/kline/open-price', queryParameters: params);

      if (resultJson is List) {
        var list =
        resultJson.map((e) => MSXOpenPriceBean.fromJson(e)).toList();
        return list;
      }
    } catch (e, s) {
      logger.e('现货开盘价加载失败', error: e, stackTrace: s);
    }

    return [];
  }


}
