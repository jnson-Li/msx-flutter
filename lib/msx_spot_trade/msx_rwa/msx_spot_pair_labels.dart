import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 委托和确认弹框统一从交易对配置取名称，缺失时使用原始币种或 symbol。
/// 不查询币种缓存，避免 RWA 币种不存在于普通现货缓存时显示空名称。
class MSXSpotPairLabels {
  MSXSpotPairLabels(
      {MSXSpotMarketConfig? config, String? symbol, String? displayName}) {
    final raw =
        (symbol ?? config?.symbol ?? '').trim().replaceAll('_', '/').split('/');
    final display = (config?.displayName ?? '').trim();
    final preferred = display.isNotEmpty ? display : (displayName ?? '').trim();
    final parts = preferred.split('/');
    String label(int index, String? currency) {
      if (parts.length == 2 && parts[index].trim().isNotEmpty) {
        return parts[index].trim();
      }
      if (currency?.trim().isNotEmpty == true) {
        return currency!.trim().toUpperCase();
      }
      if (raw.length == 2 && raw[index].trim().isNotEmpty) {
        return raw[index].trim().toUpperCase();
      }
      return '--';
    }

    base = label(0, config?.baseCurrency);
    quote = label(1, config?.quoteCurrency);
    _baseCurrency = (config?.baseCurrency ?? (raw.length == 2 ? raw[0] : ''))
        .trim()
        .toLowerCase();
    _quoteCurrency = (config?.quoteCurrency ?? (raw.length == 2 ? raw[1] : ''))
        .trim()
        .toLowerCase();
  }

  late final String base;
  late final String quote;
  late final String _baseCurrency;
  late final String _quoteCurrency;
  String get pair => '$base/$quote';

  /// 按实际资产匹配单位，手续费为基础币时保留 .M，为计价币时显示 USDT。
  /// 第三方抵扣币优先使用币种显示名，缺失时展示原始币种，不能误标为基础币。
  String unitForCurrency(String? currency, {String? cachedDisplayName}) {
    final normalized = currency?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return '--';
    if (normalized == _baseCurrency) return base;
    if (normalized == _quoteCurrency) return quote;
    final cached = cachedDisplayName?.trim() ?? '';
    return cached.isNotEmpty ? cached : normalized.toUpperCase();
  }

  /// 可用余额单位优先沿用币种缓存名称；缓存缺失时使用交易对标签，保留 RWA 后缀。
  String availableBaseUnit(String? cachedDisplayName) {
    final cached = cachedDisplayName?.trim() ?? '';
    return cached.isEmpty ? base : cached;
  }

  /// 可卖金额以计价币计量，缓存缺失时仍显示交易对中的计价币单位。
  String availableQuoteUnit(String? cachedDisplayName) {
    final cached = cachedDisplayName?.trim() ?? '';
    return cached.isEmpty ? quote : cached;
  }
}
