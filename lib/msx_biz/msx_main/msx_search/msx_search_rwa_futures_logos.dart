import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';

/// 搜索仅加载图标所需的币种详情及全部现货币种，不额外请求行情和板块。
class MSXSearchRwaFuturesLogos {
  MSXSearchRwaFuturesLogos({
    MSXRwaFuturesMarketSource? source,
    String? Function(String)? cachedLogo,
  })  : _source = source ?? MSXRwaFuturesHttpMarketSource(),
        _cachedLogo = cachedLogo ??
            ((coin) => MSXCurrencyConfigRepository()
                .getCurrencyConfig(currency: coin)
                ?.logo);

  final MSXRwaFuturesMarketSource _source;
  final String? Function(String) _cachedLogo;
  Future<void>? _loading;
  Map<String, String> _coinSpots = {};
  Map<String, String> _logos = {};

  Future<String?> resolve({
    required String baseCoin,
    required String symbolSpotCoin,
  }) async {
    await (_loading ??= _load());
    return msxRwaFuturesRowLogo(
      baseCoin: baseCoin,
      symbolSpotCoin: symbolSpotCoin,
      coinSpots: _coinSpots,
      logoOf: (coin) {
        final own = _logos[coin.trim().toLowerCase()]?.trim() ?? '';
        return own.isNotEmpty ? own : _cachedLogo(coin);
      },
    );
  }

  Future<void> _load() async {
    // 两份数据独立降级；一侧失败仍使用另一侧和既有缓存，不丢弃搜索结果。
    await Future.wait([
      _source.fetchCoins().then((coins) {
        _coinSpots = msxRwaFuturesCoinSpotMap(coins);
      }).catchError((Object error, StackTrace stack) {
        logger.e('搜索 RWA 合约币种映射加载失败', error: error, stackTrace: stack);
      }),
      _source.fetchLogos().then((logos) {
        _logos = logos;
      }).catchError((Object error, StackTrace stack) {
        logger.e('搜索 RWA 合约图标加载失败', error: error, stackTrace: stack);
      }),
    ]);
  }
}
