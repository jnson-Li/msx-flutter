import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

class MSXPriceInfo {
  final String convert;
  final String unit;
  final String? eqPrice;

  MSXPriceInfo({
    required this.convert,
    required this.unit,
    required this.eqPrice,
  });
}

class MSXPriceCalculatorTool {
  static String? converCoin2CurrencyCoin(String amount, {String coin = 'usdt'}) {
    amount = amount.removeGroupingSeparator() ?? '0';
    var convert = MSXConvertRepository().currency;
    var unit = MSXConvertRepository().getLegalTenderUnit();
    final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: coin, amount: amount, fiat: MSXConvertRepository().currency) ??
        '';
    return eqPrice.isEmpty ? null : '$unit$eqPrice';
  }

  static MSXPriceInfo? converCoin2CurrencyCoinToPriceInfo(String amount, {String coin = 'usdt'}) {
    amount = amount.removeGroupingSeparator() ?? '0';
    var convert = MSXConvertRepository().currency;
    var unit = MSXConvertRepository().getLegalTenderUnit();
    final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: coin, amount: amount, fiat: MSXConvertRepository().currency) ??
        '';
    return eqPrice.isEmpty
        ? MSXPriceInfo(convert: convert, unit: unit, eqPrice: null)
        : MSXPriceInfo(convert: convert, unit: unit, eqPrice: eqPrice);
  }
}
