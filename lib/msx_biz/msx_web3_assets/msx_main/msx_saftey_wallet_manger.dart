import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_web3_repository.dart';

class MSXSafetyWalletCombined {
  final SafetyWalletInfo? info;
  final List<SafetyWalletCurrency>? currencies;

  const MSXSafetyWalletCombined({
    required this.info,
    required this.currencies,
  });
}

class MSXSafetyWalletManger {
  MSXSafetyWalletManger._();
  static final MSXSafetyWalletManger instance = MSXSafetyWalletManger._();

  final MSXSafetyWalletSpotRepository _repo = MSXSafetyWalletSpotRepository();
  SafetyWalletInfo? _cachedInfo;
  List<SafetyWalletCurrency>? _cachedCurrencies;

  //获取保险库钱包信息/状态
  Future<SafetyWalletInfo?> getSafetyWalletInfo(
      {bool forceRefresh = true}) async {
    if (!forceRefresh && _cachedInfo != null) {
      return _cachedInfo;
    }
    final info = await _repo.getSafetyWalletInfo();
    if (info != null) {
      _cachedInfo = info;
    }
    return info ?? _cachedInfo;
  }

  //获取保险库钱包币种
  Future<List<SafetyWalletCurrency>?> getSafetyWalletCurrency(
      {bool forceRefresh = true}) async {
    if (!forceRefresh && _cachedCurrencies != null) {
      return _cachedCurrencies;
    }
    final currencies = await _repo.getSafetyWalletCurrency();
    if (currencies != null) {
      _cachedCurrencies = currencies;
    }
    return currencies ?? _cachedCurrencies;
  }

  ///判断[currencyId]是否支持保险库钱包
  Future<bool?> isSafetyWalletSpotOpen(int currencyId) async {
    final currencies = await getSafetyWalletCurrency(forceRefresh: false);
    if (currencies != null) {
      return currencies.any((element) =>
          element.currencyId == currencyId && element.displayEnabled == 1);
    }
    return false;
  }

    ///判断[currencyId]是否支持保险库钱包
  Future<SafetyWalletCurrency?> getSafetyWalletSupportCoinInfo(int currencyId) async {
    final currencies = await getSafetyWalletCurrency(forceRefresh: false) ?? [];
    return currencies.firstWhereOrNull((element) =>
        element.currencyId == currencyId && element.displayEnabled == 1);
  }

  // 同时获取保险库钱包信息与币种列表
  Future<MSXSafetyWalletCombined> getSafetyWalletInfoAndCurrency(
      {bool infoForceRefresh = true, bool currencyForceRefresh = true}) async {
    final infoFuture = getSafetyWalletInfo(forceRefresh: infoForceRefresh);
    final currencyFuture =
        getSafetyWalletCurrency(forceRefresh: currencyForceRefresh);
    final info = await infoFuture;
    final currencies = await currencyFuture;
    return MSXSafetyWalletCombined(info: info, currencies: currencies);
  }

  //@params contract 合约地址，
  Future<String> getSafeWalletAssets({
    required String walletAddress,
    required String contract,
  }) async {
    // await Future.delayed(const Duration(milliseconds: 5000));

    if(walletAddress.isEmpty || contract.isEmpty){
      return "--";
    }
    var params = {
      "address" : walletAddress,
    };
    var result = await MSXWeb3VaultWalletRepository().getVaultTotalAsset(params: params,contract:contract);

    return result;
  }

  void clear() {
    _cachedInfo = null;
    _cachedCurrencies = null;
  }

  ///判断 交易所 中 [coinId] 是否支持充值
  ///保险库 提币 需要判断 交易所 是否可以充值
  Future<bool?> checkSpotDepositOpen(String coinId) async {
    try {
      final list = await getSafetyWalletCurrency(forceRefresh: false) ?? [];
      var data = list.firstWhereOrNull((element) {
        return element.currencyId.toString() == coinId;
      });
      if (data != null) {
        return data.canDeposit();
      }
      return false;
    } catch (e, s) {
      return null;
    }
  }


  ///判断 交易所 中 [coinId] 是否支持提币
  ///保险库 充值 需要判断 交易所 是否可以提币
  Future<bool?> checkSpotWithdrawOpen(String coinId) async {
    try {
      final list = await getSafetyWalletCurrency(forceRefresh: false) ?? [];
      var data = list.firstWhereOrNull((element) {
        return element.currencyId.toString() == coinId;
      });
      if (data != null) {
        return data.canWithdraw();
      }
      return false;
    } catch (e, s) {
      return null;
    }
  }

  ///获取交易所 充值地址
  ///return 交易所 充值地址 or null 表示不能充值
  Future<String?> getSpotDepositAddress(String currencyId) async {
    try {
      final list = await getSafetyWalletCurrency(forceRefresh: false) ?? [];
      var data = list.firstWhereOrNull((element) {
        return element.currencyId.toString() == currencyId;
      });
      if (data == null) {
        return null;
      }
      if (data.canDeposit()) {
        final model = await MSXWalletsReposity()
            .getAddress(data.id.toString(), false);
        return model.address;
      }
      return null;
    } catch (e, s) {
      return null;
    }
  }
}
