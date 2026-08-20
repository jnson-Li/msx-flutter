import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_profit_loss_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_analysis_profit_loss/msx_utils/msx_analysis_data_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_analysis_profit_loss_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXWalletContractController extends MSXBaseGetxController {
  late BuildContext context;
  RxList<MSXWalletContractCoinModel?> oldList = <MSXWalletContractCoinModel?>[].obs;
  RxList<MSXWalletContractCoinModel?> list = <MSXWalletContractCoinModel?>[].obs;
  RxList<MSXWalletContractModel?>? coinAmountList = <MSXWalletContractModel?>[].obs;
  RxList<MSXCurrencyConfig?> coinConfig = <MSXCurrencyConfig?>[].obs;

  //是不是子账户
  RxBool isSubAccount = false.obs;

  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;

  // 合约类型
  RxString type = MSXWalletContractType.FUTURES_U.value.obs;

  // 合约基地址
  RxString apiUrl = MSXWalletContractApiType.FUTURES_U_API.value.obs;

  //搜索字符
  RxString searchStr = "".obs;

  //小额资产
  RxString limitAmount = "0.0001".obs;

  //是否显示0资产
  RxBool isShowZeroAsset = true.obs;

  RxString todayFutureCProfitLossAmount = profitLossZeroString(fiatSymbol: 'usd').obs;
  RxString todayFutureUProfitLossAmount = profitLossZeroString(fiatSymbol: 'usd').obs;

  RxString get todayProfitLossAmount {
    if (type == MSXWalletContractType.FUTURES_U.value) {
      return todayFutureUProfitLossAmount;
    } else {
      return todayFutureCProfitLossAmount;
    }
  }

  final RxBool _ifOpenContract = false.obs;

  RefreshController refreshController = RefreshController(initialRefresh: false);

  MSXWalletRepository repository = MSXWalletRepository();

  final MSXWalletsProfitLossRepository _profitLossFutureCRepository =
      MSXWalletsProfitLossRepository(MSXAnalysisAccountType.futureC);

  final MSXWalletsProfitLossRepository _profitLossFutureURepository =
      MSXWalletsProfitLossRepository(MSXAnalysisAccountType.futureU);

  final Rx<MSXProfitLossStats?> _futureUProfitStats = MSXProfitLossStats().obs;

  Rx<MSXWalletBalanceModel> balanceModel = MSXWalletBalanceModel().obs;

  @override
  void onInit() {
    super.onInit();
    eventBus.onSticky<MSXFinanceContractSelectEvent>().listen((event) {
      _changeType(event.tabName ?? MSXWalletContractType.FUTURES_U.value);
      update();
    });
    gettingStatus();
    _getVisibleContractNoAsset();
    _getLimitAmountConfig();
    refreshController.loadNoData();
  }

  void setContext(BuildContext ctx) {
    context = ctx;
  }

  //更换合约类型
  void _changeType(String typeStr) {
    type.value = typeStr;
    gettingStatus();
    _getVisibleContractNoAsset();
    _getLimitAmountConfig();
    onRefresh();
  }

  //设置金额显示状态
  void setVisibleContractNoAsset(bool isShowAsset) async {
    if (type == MSXWalletContractType.FUTURES_U.value) {
      await MSXWalletPrefs.setVisibleFuturesUNoAsset(isShowAsset);
    } else {
      await MSXWalletPrefs.setVisibleFuturesBNoAsset(isShowAsset);
    }
    _getVisibleContractNoAsset();
  }

  //获取金额显示状态
  void _getVisibleContractNoAsset() {
    if (type == MSXWalletContractType.FUTURES_U.value) {
      MSXWalletPrefs.getVisibleFuturesUNoAsset().then((value) {
        if (value == null) {
          isShowZeroAsset.value = true;
          setVisibleContractNoAsset(balanceModel.value.isShowAsset.value);
          update();
        } else {
          isShowZeroAsset.value = value;
          update();
        }
        filtrationList();
      });
    } else {
      MSXWalletPrefs.getVisibleFuturesBNoAsset().then((value) {
        if (value == null) {
          isShowZeroAsset.value = true;
          setVisibleContractNoAsset(balanceModel.value.isShowAsset.value);
          update();
        } else {
          isShowZeroAsset.value = value;
          update();
        }
        filtrationList();
      });
    }
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        balanceModel.value.isShowAsset.value = true;
        changeAssetStatus(balanceModel.value.isShowAsset.value);
      } else {
        balanceModel.value.isShowAsset.value = value;
      }
      update();
    });
  }

  //获取小额资产配置
  void _getLimitAmountConfig() {
    repository.getLimitAmountConfig().then((value) {
      if (value != null) {
        limitAmount.value = value.limitAmount ?? "0.0001";
      }
    });
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    gettingStatus();
  }

  //是否开通合约
  void _getContractState() async {
    balanceModel.value.isShowAsset.value = (await MSXWalletPrefs.getAssetIsEyes())!;
    final infoBean = await MSXFuturesPublicRepository().getContractState(futuresTypeApi: apiUrl.value);

    if (infoBean == null) {
      balanceModel.value.totalAssetsAmount.value = "0.00";
      balanceModel.value.totalAssetsConvertAmount.value = "0.00";
      _ifOpenContract.value = false;
      refreshController.loadNoData();
      refreshController.refreshCompleted();
      isWaitingLoad.value = false;
      list.clear();
      oldList.clear;
      coinAmountList?.clear;
      // 弹窗开通合约
      if (MSXKlineMarketType.uType.isRefuseOpenFuture != true) {
        showOpenFuturesAlert(context, coinType: MSXKlineMarketType.uType);
      }
    } else {
      _ifOpenContract.value = true;
      getCoinConvertRateList();
    }
    update();
  }

  /// 刷新
  void onRefresh() {
    if (type == MSXWalletContractType.FUTURES_U.value) {
      apiUrl.value = MSXWalletContractApiType.FUTURES_U_API.value;
    } else {
      apiUrl.value = MSXWalletContractApiType.FUTURES_C_API.value;
    }

    _getContractState();
  }

  //获取折合汇率列表
  void getCoinConvertRateList() async {
    if (_ifOpenContract != true) {
      refreshController.refreshCompleted();
      return;
    }
    //获取当前折合币种
    _getSpotCoinList();
    refreshController.refreshCompleted();
  }

  void _getContractList() async {
    if (type == MSXWalletContractType.FUTURES_U.value) {
      List<String> value = ['USDT'];
      oldList.clear();
      for (var element in value) {
        final bean = coinConfig
            .firstWhereOrNull((item) => (item?.currency?.toLowerCase() == element.toLowerCase()));
        late MSXWalletContractCoinModel data = MSXWalletContractCoinModel();
        data.futuresLogo = bean?.logo;
        data.futuresName = element;
        data.sort = bean?.weight;
        data.balanceAmount = "0";
        data.unrealizedProfitLossAmount = "0";
        data.accountEquityAmount = "0";
        data.freeMarginAmount = "0";
        data.bonus = "0";
        data.coupon = "0";
        data.precision = bean?.maxPrecision;
        oldList.add(data);
      }
      //开通合约，请求资产列表
      if (_ifOpenContract.value) {
       _getAssetData();
      }
    } else {
      repository.getFuturesUOrBSupportCoinList(urlStr: apiUrl.value).then((value) {
        oldList.clear();
        if (value != null && value.isNotEmpty) {
          for (var element in value) {
            final bean = coinConfig.firstWhereOrNull(
                (item) => (item?.currency?.toLowerCase() == element?.toLowerCase()));
            late MSXWalletContractCoinModel data = MSXWalletContractCoinModel();
            data.futuresLogo = bean?.logo;
            data.futuresName = element;
            data.sort = bean?.weight;
            data.balanceAmount = "0";
            data.unrealizedProfitLossAmount = "0";
            data.accountEquityAmount = "0";
            data.freeMarginAmount = "0";
            data.bonus = "0";
            data.coupon = "0";
            data.precision = bean?.maxPrecision;
            oldList.add(data);
          }
          //开通合约，请求资产列表
          if (_ifOpenContract.value) {
            // _getAmountList();
            _getAssetData();
          }
        } else {
          _setTotalAmount([]);
          filtrationList();
        }
      });
    }
    //获取合约币种列表
  }

  void _getSpotCoinList() async {
    oldList.clear();
    //获取现货币种列表
    repository.getSpotCoinList(null).then((value) {
      if (value != null && value.isNotEmpty) {
        coinConfig.value = value;
        _getContractList();
      }
    });
  }

  void _getAmountList(double coupon) async {
    try {
      List<MSXWalletContractModel?>? list =
          await repository.getFuturesUOrBHaveAmountCoinList(urlStr: apiUrl.value);
      if (list != null) {
        for (MSXWalletContractModel? item in list){
          if (item != null){
            if (item.coin != null && item.coin!.toLowerCase() == "usdt"){
              item.coupon =  coupon.toString();
            }
          }
        }
        coinAmountList?.value = list;
      }
      isWaitingLoad.value = false;
      refreshController.refreshCompleted();
      update();
      //设置列表金额
      if (coinAmountList != null && coinAmountList?.isNotEmpty == true) {
        _setTotalAmount(coinAmountList ?? []);
        //0资产列表
        late List<MSXWalletContractCoinModel?> zeroList = [];
        late List<MSXWalletContractCoinModel?> amountList = [];
        for (var element in coinAmountList ?? []) {
          await doAsyncOperation(element);
        }
        zeroList.addAll(oldList);
        zeroList.removeWhere((element) => element?.balanceAmount != "0");
        amountList = oldList;
        amountList.removeWhere((element) => element?.balanceAmount == "0");
        //排序
        oldList.value = assetSortList(amountList.cast<MSXWalletContractCoinModel>(),
            zeroList.cast<MSXWalletContractCoinModel>());
        filtrationList();
      } else {
        _setTotalAmount([]);
        filtrationList();
      }
    } catch (e) {
      isWaitingLoad.value = false;
      refreshController.refreshFailed();
      update();
    }
  }

  void _setTotalAmount(List<MSXWalletContractModel?> list) {
    if (balanceModel.value.coinCovert.toLowerCase() == 'btc') {
      Decimal decimalAssets = Decimal.zero;
      for (var element in list) {
        decimalAssets = decimalAssets +
            (element?.convertBtcAmount?.decimal ?? Decimal.zero) +
            (element?.copyTradingBalanceConvertBtcAmount?.decimal ?? Decimal.zero);
      }
      balanceModel.value.totalAssetsAmount.value =
          decimalAssets.toString().toTotalAssetDecimalString() ?? '';
      balanceModel.value.totalAssetsConvertAmount.value =
          repository.calculatePricingCurrency("btc", decimalAssets.toString()) ?? "0.00";
    } else {
      Decimal decimalAssets = Decimal.zero;
      for (var element in list) {
        decimalAssets = decimalAssets +
            (element?.convertUsdtAmount?.decimal ?? Decimal.zero) +
            (element?.copyTradingBalanceConvertUsdtAmount?.decimal ?? Decimal.zero);
      }
      balanceModel.value.totalAssetsAmount.value =
          decimalAssets.toString().toTotalAssetDecimalString() ?? '';
      balanceModel.value.totalAssetsConvertAmount.value =
          repository.calculatePricingCurrency("usdt", decimalAssets.toString()) ?? "0.00";
    }
  }

  List<MSXWalletContractCoinModel> assetSortList(
      List<MSXWalletContractCoinModel>? amount, List<MSXWalletContractCoinModel> noAmount) {
    //返回排序好的集合
    late List<MSXWalletContractCoinModel> list = [];
    //有资产排序
    if (amount != null && amount.isNotEmpty) {
      amount.sort((a, b) => (a.balanceAmount ?? "0").compareTo((b.balanceAmount ?? "0")));
      list.addAll(amount);
    }
    //无资产排序
    list.addAll(noAmount);
    return list;
  }

  Future<void> doAsyncOperation(MSXWalletContractModel? element) async {
    MSXWalletContractCoinModel? indexBean = oldList.firstWhereOrNull(
      (item) => item?.futuresName?.toLowerCase() == element?.coin?.toLowerCase(),
    );
    if (indexBean != null) {
      indexBean.balanceAmount = element?.walletBalance;
      indexBean.unrealizedProfitLossAmount = element?.notProfit;
      indexBean.totalAmount = element?.totalAmount ?? element?.walletBalance;
      indexBean.amount = element?.amount;
      indexBean.bonus = element?.bonus;
      indexBean.coupon = element?.coupon;
      indexBean.freeMarginAmount = element?.openOrderMarginFrozen;
      indexBean.copyTradingBalance = element?.copyTradingBalance;
      if (element?.walletBalance?.isNotNullOrBlank == true) {
        final amount = repository.calculatePricingCurrency("btc", element?.walletBalance ?? '0');
        indexBean.convertBtcAmount = amount;
      } else {
        indexBean.convertBtcAmount = "0";
      }
    }
  }

  void _searchSelectCoin(String searchContent) {
    searchStr.value = searchContent;
    filtrationList();
  }

  // 查询数据
  searchCoin(value) {
    _searchSelectCoin(value);
  }

  // 清空搜索
  clearCoin(value) {
    searchStr = "".obs;
    filtrationList();
    update();
  }

  //过滤数据
  void filtrationList() {
    late List<MSXWalletContractCoinModel?> listTotal = [];
    listTotal.addAll(oldList);
    if (!isShowZeroAsset.value) {
      listTotal.removeWhere((element) =>
          (element?.convertBtcAmount?.reverseFormat() ?? 0) <= limitAmount.value.toDouble());
    }

    // 查询数据
    if (searchStr.value.isNotNullOrBlank) {
      listTotal.removeWhere((element) =>
          !(element?.futuresName?.toLowerCase().contains(searchStr.toLowerCase()) ?? true));
    }
    //设置显示数据
    list.value = listTotal;
    update();
    if (list.isEmpty) {
      refreshController.loadNoData();
    } else {
      refreshController.loadComplete();
    }
  }
  Future<void> _getAssetData() async {
    double couponAmount = 0;
    try {
      couponAmount = await repository.fetchCouponBalance();
    } catch (e) {
      couponAmount = 0;
    }
    _getAmountList(couponAmount);
  }
}
