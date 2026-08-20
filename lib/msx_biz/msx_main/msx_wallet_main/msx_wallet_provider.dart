import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';

const localSelectCoinKey = "WALLET_SELECT_CURRENCY_KEY";

const Map<String, String> walletAssistDic = {
  "CNY": "￥",
  "JPY": "￥",
  "USD": "\$",
  "IDR": "Rp",
  "INR": "₹",
  "KRW": "₩",
  "HKD": "HK\$",
  "EUR": "€",
  "THB": "฿",
  "VND": "₫",
  "TRY": "₺",
  "MYR": "RM",
};

int getFiatDecimal(String fiat) {
  switch (fiat.toUpperCase()) {
    case 'KRW':
      return 0;
    default:
      return 2;
  }
}

String getFiatSymbol(String fiat) {
  return walletAssistDic[fiat.toUpperCase()] ?? '\$';
}

StateProvider<String> fiatConvertProvider = StateProvider<String>((ref) {
  return DEFUALTFIAT;
});

/// 币种选择
StateProvider<String> coinCovertDataProvider = StateProvider<String>((ref) {
  return DEFUALTCRYPTOY;
});

class MSXWalletProvide {
  static void initWalletProvide() async {
    final fiat = MSXConvertRepository().currency;
    // final coin = await LocalDataStore().getString(localSelectCoinKey);
    final coin = MSXMMKVUtil.getString(localSelectCoinKey);

    fiatConvertProvider = StateProvider<String>((ref) {
      return fiat;
    });

    coinCovertDataProvider = StateProvider<String>((ref) {
      return coin ?? DEFUALTCRYPTOY;
    });
  }
}
