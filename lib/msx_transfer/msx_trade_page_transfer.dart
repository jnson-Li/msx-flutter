import 'package:msx/msx_futures/msx_core/msx_futures_enum_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';

/// 交易页点划转时的默认方向。
/// 现货、U 本位、RWA 现货、RWA 合约都从资金账户转入当前交易账户，币种固定 USDT。
/// 币本位和模拟盘仍从现货转出，资金账户规则不覆盖这两类市场。
class MSXTradePageTransferDirection {
  const MSXTradePageTransferDirection({
    required this.from,
    required this.to,
    required this.currency,
  });

  final String from;
  final String to;
  final String currency;

  /// 币币现货转到现货，RWA 现货转到 RWA 现货。
  static MSXTradePageTransferDirection forSpot(MSXSpotProduct product) {
    return MSXTradePageTransferDirection(
      from: MSXFundingTransferRule.fundAccount,
      to: product == MSXSpotProduct.rwa
          ? MSXFundingTransferRule.rwaSpotAccount
          : MSXFundingTransferRule.spotAccount,
      currency: MSXFundingTransferRule.currency,
    );
  }

  /// U 本位转到 U 本位合约，RWA 合约转到 RWA 合约。
  /// 其余市场沿用原方向：有交易对时用交易对币种，否则 U 本位默认 usdt、币本位默认 btc。
  static MSXTradePageTransferDirection forFutures(
    MSXKlineMarketType coinType, {
    String? quoteCoin,
    String? baseCoin,
  }) {
    if (coinType == MSXKlineMarketType.rwaFutures) {
      return const MSXTradePageTransferDirection(
        from: MSXFundingTransferRule.fundAccount,
        to: MSXFundingTransferRule.rwaContractAccount,
        currency: MSXFundingTransferRule.currency,
      );
    }
    if (coinType == MSXKlineMarketType.uType) {
      return const MSXTradePageTransferDirection(
        from: MSXFundingTransferRule.fundAccount,
        to: MSXFundingTransferRule.usdtFuturesAccount,
        currency: MSXFundingTransferRule.currency,
      );
    }
    final uBased = coinType.isUBased;
    return MSXTradePageTransferDirection(
      from: MSXTransferAccountTag.Spot.value,
      to: uBased
          ? MSXTransferAccountTag.USDTFutures.value
          : MSXTransferAccountTag.CoinFutures.value,
      currency: uBased ? (quoteCoin ?? 'usdt') : (baseCoin ?? 'btc'),
    );
  }
}
