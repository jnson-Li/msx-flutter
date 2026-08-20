import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_analysis_profit_loss_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';

// 0总资产折合字符串
String zeroTotalAssetConvertString({String? fiatSymbol}) {
  final cacheFiat = kGlobalRef.read(fiatConvertProvider);
  final fiat = fiatSymbol ?? cacheFiat;
  final decimalSeparator = MSXAppInfoManager().decimalSeparator();

  return '≈${getFiatSymbol(fiat)}0${decimalSeparator}00';
}

// 0总资产字符串
String zeroTotalAssetString({String? coinConvert}) {
  final decimalSeparator = MSXAppInfoManager().decimalSeparator();
  int decimal = coinConvert?.toLowerCase() == 'usdt' ? 4 : 8;
  return '0$decimalSeparator${'0' * decimal}';
}

// 总资产字符串
String getTotalAssetString(String? amount, {String? coinConvert}) {
  if (amount == null) {
    return zeroTotalAssetString(coinConvert: coinConvert);
  }
  int decimal = coinConvert?.toLowerCase() == 'usdt' ? 4 : 8;
  return amount.toDecimalString(minDigits: decimal, mode: MSXRoundingMode.floor) ??
      zeroTotalAssetString(coinConvert: coinConvert);
}

/// 0盈亏字符串
String profitLossZeroAmountString({String? fiatSymbol}) {
  final cacheFiat = kGlobalRef.read(fiatConvertProvider);
  final fiat = fiatSymbol ?? cacheFiat;
  final decimal = MSXAssistPriceRepository().getFiatDecimal(coin: fiat);
  final decimalSeparator = MSXAppInfoManager().decimalSeparator();

  return '0'.toDecimalString(
      minDigits: decimal, symbol: getFiatSymbol(fiat), isNeedSign: true) ??
      '+${getFiatSymbol(fiat)}0${decimal > 0 ? decimalSeparator : ''}${'0' * decimal}';
}

// 总资产折合字符串
String getTotalAssetConvertString(String? amount, {String? fiatSymbol}) {
  if (amount == null) {
    return zeroTotalAssetConvertString(fiatSymbol: fiatSymbol);
  }

  final cacheFiat = kGlobalRef.read(fiatConvertProvider);
  final fiat = fiatSymbol ?? cacheFiat;

  final result = MSXAssistPriceRepository()
      .calculateConvertPriceSting(coin: 'btc', amount: amount, fiat: fiat);

  return result != null
      ? '≈${getFiatSymbol(fiat)}$result'
      : zeroTotalAssetConvertString(fiatSymbol: fiat);
}

/// 0盈亏率字符串
String get profitLossZeroRateString {
  final decimalSeparator = MSXAppInfoManager().decimalSeparator();
  return '+0${decimalSeparator}00%';
}

/// 盈亏字符串
String getProfitLossAmountString(String? amount, {String? fiatSymbol}) {
  if (amount == null) {
    return profitLossZeroAmountString(fiatSymbol: fiatSymbol);
  }
  final cacheFiat = kGlobalRef.read(fiatConvertProvider);
  final fiat = fiatSymbol ?? cacheFiat;
  final decimal = MSXAssistPriceRepository().getFiatDecimal(coin: fiat);

  final result = MSXAssistPriceRepository()
      .calculateConvertPriceSting(coin: 'usdt', amount: amount, fiat: fiat);
  final convertAmount = result?.reverseFormat() ?? 0;

  final amountString = convertAmount.toDecimalString(
          minDigits: decimal,
          symbol: getFiatSymbol(fiat),
          isNeedSign: true,
          mode: MSXRoundingMode.floor) ??
      profitLossZeroAmountString(fiatSymbol: fiatSymbol);

  return amountString;
}

/// 0盈亏总字符串
String profitLossZeroString({String? fiatSymbol}) {
  return '${profitLossZeroAmountString(fiatSymbol: fiatSymbol)}($profitLossZeroRateString)';
}

/// 盈亏总字符串
String getProfitLossString(String? amountString,String? todayPnlRate,{String? fiatSymbol}) {
  final rateString = getProfitLossRateString(todayPnlRate);

  return '$amountString($rateString)';
}


/// 盈亏率字符串
String getProfitLossRateString(String? rate) {
  if (rate == null) {
    return profitLossZeroRateString;
  }
  final decimalSeparator = MSXAppInfoManager().decimalSeparator();

  // rate默认小数，转换百分比要 x100
  // 使用Decimal避免浮点数精度问题
  final rateDecimal = Decimal.tryParse(rate) ?? Decimal.zero;
  final percentageDecimal = rateDecimal * Decimal.fromInt(100);
  final percentageValue = percentageDecimal.toDouble();

  final rateString = percentageValue.toDecimalString(minDigits: 2, isNeedSign: true) ??
      '+0${decimalSeparator}00';

  return '$rateString%';
}
