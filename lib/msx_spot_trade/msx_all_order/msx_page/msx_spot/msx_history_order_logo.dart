import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// 订单图标按产品查币种配置，RWA 不能回查普通现货的同名币种。
/// 请求失败向页面抛出，供页面保留已有图标并在刷新时重试。
Future<String> loadHistoryOrderLogo({
  required MSXSpotProduct product,
  required String baseCurrency,
  required Future<List<MSXCurrencyConfig>> Function() loadRwaCurrencies,
  required Future<MSXCurrencyConfig?> Function(String currency)
      loadSpotCurrency,
}) async {
  final currency = baseCurrency.trim().toLowerCase();
  if (currency.isEmpty) return '';

  if (product == MSXSpotProduct.rwa) {
    final currencies = await loadRwaCurrencies();
    for (final config in currencies) {
      if (config.currency?.toLowerCase() == currency) {
        return config.logo ?? '';
      }
    }
    return '';
  }

  return (await loadSpotCurrency(currency))?.logo ?? '';
}
