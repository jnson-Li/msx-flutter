//合约信息接口定义
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_funding_rates_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_index_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_fund_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_limits_model.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_single_fund_rate_model.dart';

class MSXFuturesInformationRepository {
  /// Web 的合约信息查询共用公开市场路径，RWA 通过 symbol 区分。
  String _publicMarketPath(String marketKey) =>
      '/ex/${marketKey == 'rwa-futures' ? 'future-u' : marketKey}/market/public';

  /// 获取资金费率列表
  Future<MSXFundingRatesPaging?> getFundingRatesList({
    required String futuresTypeApi,
    required String symbol,
    String? id,
  }) async {
    final result = await MSXRequest().get(
        path: '${_publicMarketPath(futuresTypeApi)}/q/funding-rate-record',
        queryParameters: {
          'direction': "NEXT",
          'id': id,
          'limit': "10",
          'symbol': symbol,
        });
    return result == null ? null : MSXFundingRatesPaging.fromJson(result);
  }

  /// 获取单个资金费率
  Future<MSXFundingSingleRatesModel?> getFundRate({
    required String futuresTypeApi,
    required String symbol,
  }) async {
    final result = await MSXRequest().get(
        path: '${_publicMarketPath(futuresTypeApi)}/q/funding-rate',
        queryParameters: {
          'symbol': symbol,
        });
    return result == null ? null : MSXFundingSingleRatesModel.fromJson(result);
  }

  /// 获取风险保障基金列表
  Future<MSXRiskFundPaging?> getRiskFundList({
    required String futuresTypeApi,
    required String symbol,
    String? id,
  }) async {
    final result = await MSXRequest().get(
        path: '${_publicMarketPath(futuresTypeApi)}/contract/risk-balance',
        queryParameters: {
          'symbol': symbol,
          'direction': "NEXT",
          'limit': "20",
          'id': id,
        });
    return result == null ? null : MSXRiskFundPaging.fromJson(result);
  }

  /// 获取合约指数列表
  Future<List<MSXIndexRoot?>?> getIndexList({
    required String futuresTypeApi,
    required String symbol,
    required String interval,
    String? endTime,
  }) async {
    final result = await MSXRequest().get(
        path: '${_publicMarketPath(futuresTypeApi)}/q/kline',
        queryParameters: {
          'symbol': symbol,
          'interval': interval,
          'limit': "50",
          'endTime': endTime,
          'timezone': timeZoneSettingController.timezone,
        });
    if (result != null && result is List) {
      return result.map((e) {
        return MSXIndexRoot.fromJson(e);
      }).toList();
    }
    return null;
  }

  /// 获取合约信息风险限额列表
  Future<MSXLeverageBracketResult?> getRiskLimitsList(
      {required String futuresTypeApi, required String symbol}) async {
    final result = await MSXRequest().get(
        path: '${_publicMarketPath(futuresTypeApi)}/leverage/bracket/detail',
        queryParameters: {
          'symbol': symbol,
        });
    return result == null ? null : MSXLeverageBracketResult.fromJson(result);
  }
}
