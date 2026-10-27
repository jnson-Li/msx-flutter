import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 两类现货共用成本价接口，金额始终以原始十进制字符串提交。
class MSXSpotAssetCostRepository {
  MSXSpotAssetCostRepository({
    Future<dynamic> Function(String path, Map<String, dynamic> data)? post,
  }) : _post = post ?? _postJson;

  static const path = '/ex/spot/balance/asset/cost';
  final Future<dynamic> Function(String, Map<String, dynamic>) _post;

  static Future<dynamic> _postJson(String path, Map<String, dynamic> data) =>
      MSXRequest().postJson(path: path, data: data);

  static bool isValidPrice(String value) {
    final text = value.trim();
    return RegExp(r'^\d+(\.\d+)?$').hasMatch(text) &&
        Decimal.tryParse(text) != null;
  }

  Future<void> save(
      {required String currency, required String costPrice}) async {
    if (currency.isEmpty ||
        currency.trim() != currency ||
        !isValidPrice(costPrice)) {
      throw ArgumentError('Invalid asset cost input');
    }
    // 请求包装器已验证业务 code；成功 data=null 也是成功，不以返回数据判失败。
    await _post(path, {'currency': currency, 'costPrice': costPrice.trim()});
  }
}
