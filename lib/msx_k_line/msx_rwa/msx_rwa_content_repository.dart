import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';

typedef MSXRwaContentGet = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

Future<dynamic> _msxRwaContentHttpGet({
  required String path,
  Map<String, dynamic>? queryParameters,
}) {
  return MSXRequest().get(path: path, queryParameters: queryParameters);
}

/// RWA 新闻、研报。现货和合约字段相同，只是公共行情路径不同，都不需要登录。
class MSXRwaContentRepository implements MSXRwaContentSource {
  MSXRwaContentRepository({MSXRwaContentGet? get})
      : _get = get ?? _msxRwaContentHttpGet;

  final MSXRwaContentGet _get;

  @override
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  }) async {
    final name = symbol.trim();
    final requestPage = page < 1 ? 1 : page;
    final requestSize = _requestSize(size);
    // 交易对还没准备好时不打接口，页面按空列表展示。
    if (name.isEmpty) {
      return MSXRwaContentPage.parse(
        null,
        page: requestPage,
        size: requestSize,
      );
    }
    final raw = await _get(
      path: msxRwaContentPagePath(market),
      queryParameters: {
        'symbol': name,
        'contentType': kind.apiValue,
        'page': requestPage,
        'size': requestSize,
      },
    );
    return MSXRwaContentPage.parse(raw, page: requestPage, size: requestSize);
  }

  @override
  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  }) async {
    if (id <= 0) {
      throw ArgumentError.value(id, 'id', 'rwa content id must be positive');
    }
    final raw = await _get(
      path: msxRwaContentDetailPath(market),
      queryParameters: {'id': id},
    );
    return MSXRwaContentDetail.parse(raw);
  }

  int _requestSize(int size) {
    if (size < 1) {
      return msxRwaContentPageSize;
    }
    if (size > 100) {
      return 100;
    }
    return size;
  }
}
