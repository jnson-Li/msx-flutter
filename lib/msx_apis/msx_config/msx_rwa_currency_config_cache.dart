import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

/// 仅保存公开 RWA 币种配置，版本和列表独立于普通现货缓存。
class MSXRwaCurrencyConfigCache {
  String _version = '';
  List<MSXCurrencyConfig> _currencies = const [];
  int _requestId = 0;

  Future<List<MSXCurrencyConfig>> load(
    Future<dynamic> Function(String version) fetch,
  ) async {
    final requestId = ++_requestId;
    final result = await fetch(_version);
    if (result is! Map) {
      throw const FormatException('RWA currency config response is not a map');
    }
    final config = MSXCurrencyConfigVersion.fromJson(
      Map<String, dynamic>.from(result),
    );
    // 返回页面后会携带已有版本；同版本的空列表或省略列表表示无更新，
    // 必须保留名称和图标。只有新版本的显式空列表才清空配置。
    // 旧请求不能覆盖较新请求已经取得的配置。
    final currencies = config.currencies;
    final shouldReplace = currencies != null &&
        (currencies.isNotEmpty || config.version != _version);
    if (requestId == _requestId && shouldReplace) {
      _currencies = List.unmodifiable(config.currencies!);
      _version = config.version ?? '';
    }
    return List.of(_currencies);
  }
}
