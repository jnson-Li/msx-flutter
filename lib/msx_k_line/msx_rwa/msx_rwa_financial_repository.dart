import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial.dart';

typedef MSXRwaFinancialGet = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

Future<dynamic> _msxRwaFinancialHttpGet({
  required String path,
  Map<String, dynamic>? queryParameters,
}) {
  return MSXRequest().get(path: path, queryParameters: queryParameters);
}

/// RWA 最新财务三张表。现货和合约字段相同，只是公共行情路径不同，都不需要登录。
class MSXRwaFinancialRepository implements MSXRwaFinancialSource {
  MSXRwaFinancialRepository({MSXRwaFinancialGet? get})
      : _get = get ?? _msxRwaFinancialHttpGet;

  final MSXRwaFinancialGet _get;

  @override
  Future<MSXRwaFinancialLatest> fetchLatest({
    required MSXRwaContentMarket market,
    required String symbol,
  }) async {
    final name = symbol.trim();
    // 交易对还没准备好时不打接口，页面按空数据展示。
    if (name.isEmpty) {
      return const MSXRwaFinancialLatest();
    }
    final raw = await _get(
      path: msxRwaFinancialLatestPath(market),
      queryParameters: {'symbol': name},
    );
    return MSXRwaFinancialLatest.parse(raw);
  }
}
