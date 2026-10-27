import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 两类现货共用成本价接口，金额始终以原始十进制字符串提交。
class MSXSpotAssetCostRepository {
  MSXSpotAssetCostRepository({
    Future<dynamic> Function(String path, Map<String, dynamic> data)? post,
  }) : _post = post ?? _postJson;

  static const path = '/ex/spot/balance/asset/cost';
  final Future<dynamic> Function(String, Map<String, dynamic>) _post;

  static Future<dynamic> _postJson(String path, Map<String, dynamic> data) =>
      MSXRequest().postJson(path: path, data: data);

  /// 当前交易对属于被编辑资产时沿用它，否则按该资产的 USDT 交易对取价精度。
  /// 不能把其他资产的精度或币种数量精度当作成本价精度；配置缺失时保持未知。
  static int? pricePrecisionForAsset({
    required String currency,
    required MSXSpotMarketConfig? currentMarket,
    required MSXSpotMarketConfig? usdtMarket,
  }) {
    final base = currency.toLowerCase();
    if (base.isEmpty) return null;
    if (currentMarket?.baseCurrency?.toLowerCase() == base) {
      return currentMarket?.pricePrecision;
    }
    if (usdtMarket?.baseCurrency?.toLowerCase() == base &&
        usdtMarket?.quoteCurrency?.toLowerCase() == 'usdt') {
      return usdtMarket?.pricePrecision;
    }
    return null;
  }

  /// 逐位校验输入，不截断或四舍五入，超限尾零也按超出精度处理。
  static bool isValidPrice(String value, {required int? pricePrecision}) {
    if (pricePrecision == null || pricePrecision < 0) return false;
    final text = value.trim();
    final parts = text.split('.');
    return RegExp(r'^\d{1,8}(\.\d+)?$').hasMatch(text) &&
        (parts.length == 1 || parts[1].length <= pricePrecision) &&
        Decimal.tryParse(text) != null;
  }

  Future<void> save(
      {required String currency, required String costPrice,
      required int? pricePrecision}) async {
    if (currency.isEmpty ||
        currency.trim() != currency ||
        !isValidPrice(costPrice, pricePrecision: pricePrecision)) {
      throw ArgumentError('Invalid asset cost input');
    }
    // 请求包装器已验证业务 code；成功 data=null 也是成功，不以返回数据判失败。
    await _post(path, {'currency': currency, 'costPrice': costPrice.trim()});
  }
}
