import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';

/// 资产页划转入口。点进来的账户放在「从」，下面的「到」用原来那一对的另一侧。
class MSXWalletTransferEntry {
  const MSXWalletTransferEntry({
    required this.from,
    required this.to,
    required this.currency,
  });

  final String from;
  final String to;
  final String currency;

  static final MSXWalletTransferEntry _spotToFutures = MSXWalletTransferEntry(
    from: MSXTransferAccountTag.Spot.value,
    to: MSXTransferAccountTag.USDTFutures.value,
    currency: 'usdt',
  );

  static final MSXWalletTransferEntry _futuresToSpot = MSXWalletTransferEntry(
    from: MSXTransferAccountTag.USDTFutures.value,
    to: MSXTransferAccountTag.Spot.value,
    currency: 'usdt',
  );

  static final MSXWalletTransferEntry _fundingToSpot = MSXWalletTransferEntry(
    from: MSXTransferAccountTag.Fund.value,
    to: MSXTransferAccountTag.Spot.value,
    currency: 'usdt',
  );

  static final MSXWalletTransferEntry _onChainToSpot = MSXWalletTransferEntry(
    from: MSXTransferAccountTag.CeDefi.value,
    to: MSXTransferAccountTag.Spot.value,
    currency: 'sol',
  );

  static final MSXWalletTransferEntry _MSXPayToSpot = MSXWalletTransferEntry(
    from: MSXTransferAccountTag.MSXPay.value,
    to: MSXTransferAccountTag.Spot.value,
    currency: 'usdt',
  );

  static final MSXWalletTransferEntry _stockToSpot = MSXWalletTransferEntry(
    from: MSXTransferAccountTag.Stock.value,
    to: MSXTransferAccountTag.Spot.value,
    currency: 'usdt',
  );

  /// JuPay 资产详情和钱包里的 JuPay 是同一个方向。
  static final MSXWalletTransferEntry msxPayDetail = _MSXPayToSpot;

  /// 按资产页类型给出划转方向。没有划转入口时返回 null。
  /// [juPayDetail] 用于 JuPay 资产详情。它的类型值和 RWA 合约都是 10，不能靠类型值区分。
  static MSXWalletTransferEntry? forWalletType(
    int type, {
    bool msxPayDetail = false,
  }) {
    if (msxPayDetail) {
      return _MSXPayToSpot;
    }
    // 总览没有自己的账户，和现货一样从现货转到 U 本位。
    switch (type) {
      case WALLET_OVERVIEW:
      case WALLET_SPOT:
        return _spotToFutures;
      case WALLET_CONTRACT:
        return _futuresToSpot;
      case WALLET_NEW_FUNDING:
        return _fundingToSpot;
      case WALLET_ONCHAIN:
        return _onChainToSpot;
      case WALLET_FOUNDS:
        return _MSXPayToSpot;
      case WALLET_STOCK:
        return _stockToSpot;
      default:
        return null;
    }
  }
}
