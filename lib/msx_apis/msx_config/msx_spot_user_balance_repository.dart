import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';


class MSXSpotUserBalanceRepositor {
  MSXSpotUserBalanceRepositor._internal();

  static final MSXSpotUserBalanceRepositor _singleton =
      MSXSpotUserBalanceRepositor._internal();

  factory MSXSpotUserBalanceRepositor() => _singleton;

  ///获取邮箱，谷歌验证器，手机，通行密钥的启用状态
  Future<bool> getIfShowFortyFiveDaysEscort() async {
    // final resultJson =
    //     await MSXRequest().get(path: '/ex/spot/wallet/withdraw/escort/config');
    // print("45天护航接口返回${resultJson}");
    // final model = XCMCexWalletsEscortModel.fromJson(resultJson);
    // if ((model.enable != null && model.enable == true) &&
    //     (model.whiteEnable != null && model.whiteEnable == false)) {
    //   return true;
    // }
    // if ((model.enable != null && model.enable == true) &&
    //     (model.whiteEnable != null && model.whiteEnable == true) &&
    //     (model.white != null && model.white == true)) {
    //   return true;
    // }
    return false;
  }

  Future<num> getIfShowFortyFiveDaysEscortFee() async {
    // final resultJson =
    //     await MSXRequest().get(path: '/ex/spot/wallet/withdraw/escort/config');
    // final model = XCMCexWalletsEscortModel.fromJson(resultJson);
    // return model.fee ?? 2;
    return 2;
  }

  Future<List<MSXWalletUserBalanceModel>> getSpotBalance(
      {MSXSpotProduct product = MSXSpotProduct.spot}) async {
    MSXWalletSpotViewModel? userBanalce =
        await MSXWalletRepository()
            .getSpotAssetData(convert: '', currencies: '', product: product);

    List<MSXAsset> balances =
        (userBanalce?.assets ?? []).filterNotNull().toList();

    List<MSXWalletUserBalanceModel> balanceList = [];

    for (var item in balances) {
      String currency = item.currency ?? '';
      String unit = MSXConvertRepository().getLegalTenderUnit();
      MSXCurrencyConfig? config =
          MSXCurrencyConfigRepository().getCurrencyConfig(currency: currency);

      String convertUsdtAmount = item.convertUsdtAmount ?? '0';

      String? coinConvertAmount = MSXAssistPriceRepository()
          .calculateConvertPriceSting(
              coin: 'usdt',
              amount: item.convertUsdtAmount ?? '0',
              fiat: MSXConvertRepository().currency);

      if (convertUsdtAmount == '0') {
        coinConvertAmount = '0';
      }

      String? coinAvailableConvertAmount = MSXAssistPriceRepository()
          .calculateConvertPriceSting(
              coin: item.currency ?? '',
              amount: item.availableAmount ?? '0',
              fiat: MSXConvertRepository().currency);

      MSXWalletUserBalanceModel model = MSXWalletUserBalanceModel(
          costPrice: item.costPrice,
          profit: item.profit,
          coinName: item.currency ?? '',
          coinLogo: config?.logo,
          coinFullName: config?.fullName,
          coinId: config?.id?.toString(),
          coinPrecision: config?.maxPrecision,
          coinConvert: unit,
          coinAvailableAmount: item.availableAmount ?? '0',
          coinTotal: item.totalAmount ?? '0',
          freeze: item.freeze ?? '0',
          frozenAmount: item.frozenAmount ?? '0',
          coinConvertAmount:
              (coinConvertAmount?.reverseFormat() ?? 0).toString());
      model.isOffLine = config?.isListing == 0;
      model.coinAvailableConvertAmount =
          (coinAvailableConvertAmount?.reverseFormat() ?? 0).toString();
      balanceList.add(model);
    }
    // balanceList = balanceList.sortedByDescending(
    //     (element) => element.coinConvertAmount?.toDouble() ?? 0);
    return balanceList;
  }
}
