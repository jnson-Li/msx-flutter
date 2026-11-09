import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rwa_contract_balance_refresh_event.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_apis/msx_transfer/msx_margin_symbol_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_lever_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';

class MSXTransferRepository {
  /// 查询用合约U本位币种列表
  String get _usdtList =>
      "/ex/${MSXWalletContractApiType.FUTURES_U_API.value}/user/public/compat/coins";

  ///  查询用合约币本位币种列表
  String get _coinList =>
      "/ex/${MSXWalletContractApiType.FUTURES_C_API.value}/user/public/compat/coins";

  /// 查询CedeFI币种列表
  String get _cedefiList => "/ex/spot/fund/ce-defi/compat/coins";

  /// 查询杠杆市场列表
  String get _marginSymbolList => '/ex/spot/market/public/lever/symbol';

  /// 查询现货资产
  String get _spotBalance => "/ex/spot/balance/balances";

  /// 查询杠杆资产
  String get _marginBalance => "/ex/spot/balance/lever/balances";

  /// 查询U本位资产
  String get _usdtBalance =>
      "/ex/${MSXWalletContractApiType.FUTURES_U_API.value}/user/compat/balance/list";

  /// 查询币本位资产
  String get _coinBalance =>
      "/ex/${MSXWalletContractApiType.FUTURES_C_API.value}/user/compat/balance/list";
  /// 查询JuPay资产
  String get _msxPayBalance =>
      "/ex/${MSXWalletContractApiType.JU_PAY.value}/user/compat/balance/list";

  ///juPay支持币种
  String get _msxPayCoins => '/ex/spot/fund/juPay/compat/coins';

  String get _stockCoins => '/ex/spot/fund/equity/compat/coins';

  /// 请求划转
  String get _doTransfer => "/ex/spot/fund/balance/transfer";

  /// 合约U本位币种列表
  Future<List<String?>?> getFuturesUsdtSupportCoinList() async {
    final result = await MSXRequest().get(
      path: _usdtList,
    );
    Map<String, dynamic> jsonResult = {"coinList": result};
    MSXWalletContractAllCoinModel parsedList =
        MSXWalletContractAllCoinModel.fromJson(jsonResult);
    return result == null ? null : parsedList.coinList;
  }

  /// 合约币本位币种列表
  Future<List<String?>?> getFuturesCoinSupportCoinList() async {
    final result = await MSXRequest().get(
      path: _coinList,
    );
    Map<String, dynamic> jsonResult = {"coinList": result};
    MSXWalletContractAllCoinModel parsedList =
        MSXWalletContractAllCoinModel.fromJson(jsonResult);
    return result == null ? null : parsedList.coinList;
  }

  /// jupay
  Future<List<String?>?> getMSXPayCoinSupportCoinList() async {
    final result = await MSXRequest().get(
      path: _msxPayCoins,
    );
    Map<String, dynamic> jsonResult = {"coinList": result};
    MSXWalletContractAllCoinModel parsedList =
        MSXWalletContractAllCoinModel.fromJson(jsonResult);
    return result == null ? null : parsedList.coinList;
  }

  /// stock
  Future<List<String?>?> getStockCoinSupportCoinList() async {
    final result = await MSXRequest().get(
      path: _stockCoins,
    );
    Map<String, dynamic> jsonResult = {"coinList": result};
    MSXWalletContractAllCoinModel parsedList =
        MSXWalletContractAllCoinModel.fromJson(jsonResult);
    return result == null ? null : parsedList.coinList;
  }

  /// onChain币本位币种列表
  Future<List<String?>?> getCeDefiCoinSupportCoinList() async {
    final result = await MSXRequest().get(
      path: _cedefiList,
    );
    Map<String, dynamic> jsonResult = {"coinList": result};
    MSXWalletContractAllCoinModel parsedList =
        MSXWalletContractAllCoinModel.fromJson(jsonResult);
    return result == null ? null : parsedList.coinList;
  }

  /// 杠杆市场列表
  Future<List<MSXMarginSymbolModel>?> getMarginSymbolList() async {
    // final result = await MSXRequest().get(path: _marginSymbolList);
    // if (result is List) {
    //   return result.map((e) => MSXMarginSymbolModel.fromJson(e)).toList();
    // } else {
    //   return null;
    // }
    return null;
  }

  /// 获取现货资产列表
  Future<MSXWalletSpotViewModel?> getSpotAssetDataList() async {
    final convert = MSXConvertRepository().currency;
    final result = await MSXRequest().get(
        path: _spotBalance,
        queryParameters: {'convert': convert, 'currencies': ""});
    return result == null ? null : MSXWalletSpotViewModel.fromJson(result);
  }

  /// 获取杠杆资产列表，需要延迟1000毫秒，接口杠杆资金更新不及时
  Future<MSXWalletLeverViewModel?> getMarginAssetDataList(
      {bool? ifDelayed = false}) async {
    // 延迟执行1000毫秒
    if (ifDelayed != null && ifDelayed) {
      await Future.delayed(const Duration(milliseconds: 1000));
    }
    final convert = MSXConvertRepository().currency;
    final result = await MSXRequest()
        .get(path: _marginBalance, queryParameters: {'convert': convert});
    return result == null ? null : MSXWalletLeverViewModel.fromJson(result);
  }

  /// 获取合约U本位资产列表
  Future<List<MSXWalletContractModel?>?> getUSDTFuturesAssetDataList() async {
    final result = await MSXRequest().get(
      path: _usdtBalance,
    );
    if (result is List) {
      return result.map((e) => MSXWalletContractModel.fromJson(e)).toList();
    }
    return null;
  }

  /// 获取合约币本位资产列表
  Future<List<MSXWalletContractModel?>?> getCoinFuturesAssetDataList() async {
    final result = await MSXRequest().get(
      path: _coinBalance,
    );
    if (result is List) {
      return result.map((e) => MSXWalletContractModel.fromJson(e)).toList();
    }
    return null;
  }

  /// 获取JuPAy
  Future<List<MSXWalletContractModel?>?> getMSXPayCoinAssetDataList() async {
    final result = await MSXRequest().get(
      path: _msxPayBalance,
    );
    if (result is List) {
      return result.map((e) => MSXWalletContractModel.fromJson(e)).toList();
    }
    return null;
  }


  /// 获取现货单个币种资产
  Future<MSXWalletSpotViewModel?> getSpotSingleAmount(
      String? currency) async {
    final convert = MSXConvertRepository().currency;
    final resultJson = await MSXRequest().get(
        path: _spotBalance,
        queryParameters: {
          "currencies": currency,
          "convert": convert.toLowerCase()
        });
    return resultJson == null
        ? null
        : MSXWalletSpotViewModel.fromJson(resultJson);
  }

  ///请求划转
  Future<int?> doTransfer(MSXTransferReq bean) async {
    // 划转完成时只通知原登录会话；请求期间退出或切账号不能刷新另一账号。
    final userManager = MSXUserInfoManager();
    final session = userManager.isLogin() ? userManager.getUserInfo()?.token : null;
    final involvesRwa = bean.from == MSXFundingTransferRule.rwaContractAccount ||
        bean.to == MSXFundingTransferRule.rwaContractAccount;
    var params = {
      "bizId": bean.bizId,
      "from": bean.from,
      "to": bean.to,
      "currency": bean.currency,
      "symbol": bean.symbol,
      "amount": bean.amount
    };
    final result = await MSXRequest().post(
      path: _doTransfer,
      data: params,
    );
    if (involvesRwa && session != null && userManager.isLogin() &&
        userManager.getUserInfo()?.token == session) {
      eventBus.fire(const MSXRwaContractBalanceRefreshEvent());
    }
    return result;
  }

  /// 根据账号获取币种
  Future<List<String?>?> getAccountList(String? account) async {
    switch (account) {
      case "SPOT":
        return await getSpotTransferCurrencyList();
      case "LEVER":
        var list = await MSXTransferRepository().getMarginSymbolList();
        return await changeMarginList(list);
      case "FUTURES_U":
        return await getFuturesUsdtSupportCoinList();
      case "FUTURES_C":
        return await getFuturesCoinSupportCoinList();
      case "CE_DEFI":
        return await getCeDefiCoinSupportCoinList();
      case "JU_PAY":
        return await getMSXPayCoinSupportCoinList();
      case 'EQUITY':
        if (Global.channelConfigModel?.appConfig?.hideStock == false){
          return await getStockCoinSupportCoinList();
        }
        return null;
      case 'FUND':
      case 'RWA_SPOT':
      case 'FUTURES_RWA_U':
        return <String?>['usdt'];
    }
    return null;
  }

  /// 现货可划转币种：展示中的币，加上持有可用余额的隐藏币（is_display=0）。
  /// 配置里没有隐藏币时不查余额；余额查询失败时只返回展示中的币。
  Future<List<String?>> getSpotTransferCurrencyList() async {
    final configs = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    var held = <String>{};
    if (configs.any((config) => !config.isDisplayed)) {
      try {
        final balances = await getSpotAssetDataList();
        held = MSXCurrencyConfigRepository.currenciesWithPositiveAmount(
            balances?.assets,
            currency: (asset) => asset.currency,
            amount: (asset) => asset.availableAmount);
      } catch (e) {
        logger.e('Spot transfer balances load failed: ${e.runtimeType}');
      }
    }
    return MSXCurrencyConfigRepository.filterDisplayable(configs,
            heldCurrencies: held)
        .map((config) => config.currency)
        .toList();
  }

  /// 整理现货数据为页面展示需要的格式
  Future<List<String?>?> changeSpotList(List<MSXCurrencyConfig>? list) async {
    List<String?>? spotCurrencyList = [];
    if (list != null && list.isNotEmpty) {
      for (var element in list) {
        spotCurrencyList.add(element.currency);
      }
    }
    return spotCurrencyList;
  }

  /// 整理杠杆数据为页面展示需要的格式
  Future<List<String?>?> changeMarginList(List<MSXMarginSymbolModel>? list) async {
    List<String?>? marginCurrencyList = [];
    list?.forEach((element) {
      marginCurrencyList?.add(element.sellCurrency);
      marginCurrencyList?.add(element.buyCurrency);
    });
    //去重
    Set<String?>? uniqueSet = marginCurrencyList.toSet();
    marginCurrencyList = uniqueSet.toList();
    return marginCurrencyList;
  }

  /// 获取包含可划转币种的杠杆市场，并进行排序
  Future<List<MSXMarginSymbolModel>?> getMarginAccountMarketList(
      List<MSXMarginSymbolModel>? marketList, List<String?>? currencyList) async {
    List<MSXMarginSymbolModel> list = [];
    marketList?.forEach((element) {
      if (currencyList?.contains(element.sellCurrency) == true ||
          currencyList?.contains(element.buyCurrency) == true) {
        list.add(element);
      }
    });
    list = list.sortedWith(sortBy);
    return list;
  }

  int sortBy(MSXMarginSymbolModel a, MSXMarginSymbolModel b) {
    return (a.symbol ?? "").compareTo(b.symbol ?? "");
  }

  //币种金额转化折合价 同步计算
  String? getCoinConvertAmountRightNow(String coinName, String coinAmount) {
    return MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: coinName, amount: coinAmount, fiat: MSXConvertRepository().currency);
  }
}
