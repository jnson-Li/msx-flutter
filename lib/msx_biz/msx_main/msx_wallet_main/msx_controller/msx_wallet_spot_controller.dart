import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_spot_coin_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_widget/msx_dialog/msx_home_purchase_dialog.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_financial_product_data_service.dart';

class MSXWalletSpotController extends MSXBaseGetxController {
  late BuildContext context;
  RxList<MSXWalletSpotCoinModel?> _oldList =
      <MSXWalletSpotCoinModel?>[].obs;
  RxList<MSXWalletSpotCoinModel?> list = <MSXWalletSpotCoinModel?>[].obs;
  RxList<MSXAsset?> coinAmountList = <MSXAsset?>[].obs;
  RxList<MSXCurrencyConfig?> coinConfigList = <MSXCurrencyConfig?>[].obs;

  ///下架资产
  RxList<MSXAsset?> offLineAsset = <MSXAsset>[].obs;

  ///下架币种
  RxList<MSXCurrencyConfig?> offLineList = <MSXCurrencyConfig?>[].obs;

  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;

  //是不是子账户
  RxBool isSubAccount = false.obs;

  RxString imagePath = MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes.obs;

  //是否显示0资产
  RxBool isShowZeroAsset = true.obs;

  //搜索字符
  RxString searchStr = "".obs;

  Rx<MSXWalletBalanceModel> balanceModel = MSXWalletBalanceModel().obs;

  RefreshController refreshController =
      RefreshController(initialRefresh: false);
  final controller = ScrollController(keepScrollOffset: false);

  MSXWalletRepository _repository = MSXWalletRepository();


  void setContext(BuildContext ctx) {
    context = ctx;
  }

  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    _getVisibleSpotNoAsset();
    refreshController.loadNoData();
    _initFinancialProductData();
  }

  /// 初始化金融产品数据
  void _initFinancialProductData() {
    try {
      if (!Get.isRegistered<MSXFinancialProductDataService>()) {
        Get.put<MSXFinancialProductDataService>(MSXFinancialProductDataService(),
            permanent: true);
      }
      Get.find<MSXFinancialProductDataService>().getProductList();
    } catch (e) {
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

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    gettingStatus();
  }

  //获取折合汇率列表
  void getCoinConvertRateList() async {
    balanceModel.value.isShowAsset.value =
        (await MSXWalletPrefs.getAssetIsEyes())!;
    _getAllCoinData();

    refreshController.refreshCompleted();
  }


  //全部配置币种
  void _getAllCoinData() {
    var currencyList = MSXCurrencyConfigRepository().getAllCurrencyConfig();
    if (currencyList != null && currencyList.isNotEmpty) {
      coinConfigList.value = currencyList;
      //获取金额
      _getAmountData();
    }
  }

  /// 刷新
  void onRefresh() {
    getCoinConvertRateList();
  }

  /// 资产列表展示的币种：隐藏币（is_display=0）只在持有余额时展示
  static List<MSXCurrencyConfig> displayConfigsFor(
      Iterable<MSXCurrencyConfig?> configs, Iterable<MSXAsset?> assets) {
    final held =
        MSXCurrencyConfigRepository.currenciesWithPositiveAmount<MSXAsset>(
            assets,
            currency: (asset) => asset.currency,
            amount: (asset) => asset.totalAmount);
    return MSXCurrencyConfigRepository.filterDisplayable(
        configs.whereType<MSXCurrencyConfig>(),
        heldCurrencies: held);
  }

  void _getOflineAssets() {
    offLineList.value = List<MSXCurrencyConfig?>.of(
        displayConfigsFor(coinConfigList, coinAmountList)
            .where((element) => element.isListing == 0));
    offLineList.sort(((a, b) => (b?.weight ?? 0).compareTo((a?.weight ?? 0))));
    if (searchStr.value.isNotEmpty) {
      offLineList.value = offLineList
          .filter((element) =>
              element?.currency
                  ?.toLowerCase()
                  .contains(searchStr.toLowerCase()) ??
              false)
          .toList();
    }

    offLineAsset.value = [];

    for (var element in offLineList) {
      for (var balance in coinAmountList) {
        if (balance?.currencyId == element?.id) {
          offLineAsset.add(balance);
          break;
        }
      }
    }
  }

  /// 法币切换弹框
  void showCurrencyChose() {
    showJCModalBottomSheet(context, context.l10n().change_coin_perform_setting,
        const MSXWalletSelectFiatCurrency(), 620);
  }

  void _sortList() async {
    _oldList.clear();
    //设置币种列表
    for (MSXCurrencyConfig? element
        in displayConfigsFor(coinConfigList, coinAmountList)) {
      if (element?.isListing == 1) {
        late MSXWalletSpotCoinModel bean = MSXWalletSpotCoinModel();
        bean.coinId = element?.id?.toString() ?? "0";
        bean.coinLogo = element?.logo ?? "";
        bean.coinName = element?.currency ?? "";
        bean.coinFullName = element?.fullName ?? "";
        bean.coinAvailableQuota = "0";
        bean.coinFreezeQuota = "0";
        bean.coinConvertAmount = "0";
        bean.depositStatus = element?.depositStatus ?? 1;
        bean.withdrawStatus = element?.withdrawStatus ?? 1;
        bean.transferEnabled = element?.transferEnabled ?? 1;
        bean.convertEnabled = element?.convertEnabled ?? 1;
        bean.coinPrecision = element?.maxPrecision ?? 8;
        bean.coinWeight = element?.weight ?? 8;
        bean.coinTotalAmount = "0";
        bean.displayName = element?.displayName;
        bean.isListing = element?.isListing;
        _oldList.add(bean);
      }
    }
    //0资产列表
    late List<MSXWalletSpotCoinModel?> zeroList = [];
    late List<MSXWalletSpotCoinModel?> amountList = [];
    //设置列表金额
    if (coinAmountList.isNotEmpty) {
      for (var element in coinAmountList) {
        await doAsyncOperation(element);
      }
      zeroList.addAll(_oldList);
      zeroList.removeWhere((element) => element?.coinTotalAmount != "0");
      amountList = _oldList;
      amountList.removeWhere((element) => element?.coinTotalAmount == "0");
      //排序
      _oldList.value = spotAssetSortList(
          amountList.cast<MSXWalletSpotCoinModel>(),
          zeroList.cast<MSXWalletSpotCoinModel>());
      filtrationList();
    } else {
      zeroList = _oldList;
      _oldList.value =
          spotAssetSortList(null, zeroList.cast<MSXWalletSpotCoinModel>());
      filtrationList();
    }
    isWaitingLoad.value = false;
  }

  /// 资金币种列表
  void _getAmountData() async {
    _repository.getSpotAssetData(convert: '', currencies: '').then((value) {
      // _isWaitingLoad = false;
      if (value != null) {
        String convertAmount = "0.00";
        convertAmount = _repository.calculatePricingCurrency(
                "btc", value.totalBtcAmount ?? '0') ??
            "0.00";
        balanceModel.value.totalAssetsConvertAmount.value = convertAmount;
        if (balanceModel.value.coinCovert.toLowerCase() == 'btc') {
          balanceModel.value.totalAssetsAmount.value =
              (value.totalBtcAmount ?? "0").toTotalAssetDecimalString() ??
                  getBtcZeroAssetText();
        } else {
          balanceModel.value.totalAssetsAmount.value =
              (value.totalUsdtAmount ?? "0").toTotalAssetDecimalString() ??
                  getUSDTZeroAssetText();
        }

        balanceModel.value.totalAssetsConvertAmount.value = convertAmount;
        refreshController.refreshCompleted();
        if (value.assets != null && value.assets!.isNotEmpty) {
          coinAmountList.value = value.assets!;
        } else {
          coinAmountList.value = [];
        }
        //处理币种排序
        _sortList();
        _getOflineAssets();
        update();
      }
    }).onError((error, stackTrace) {
      refreshController.refreshFailed();
      isWaitingLoad.value = false;
      update();
    });
  }

  Future<void> doAsyncOperation(MSXAsset? element) async {
    MSXWalletSpotCoinModel? indexBean = _oldList.firstWhereOrNull(
      (item) =>
          item?.coinName?.toLowerCase() == element?.currency?.toLowerCase(),
    );
    if (indexBean != null) {
      indexBean.coinAvailableQuota = element?.availableAmount;
      indexBean.coinFreezeQuota = element?.frozenAmount;
      indexBean.coinTotalAmount = element?.totalAmount;
      indexBean.coinConvertAmount = _repository.calculatePricingCurrency(
          "usdt", element?.convertUsdtAmount ?? '');
    }
  }

  static List<MSXWalletSpotCoinModel> spotAssetSortList(
      List<MSXWalletSpotCoinModel>? amount,
      List<MSXWalletSpotCoinModel> noAmount) {
    //返回排序好的集合
    late List<MSXWalletSpotCoinModel> list = [];
    //有资产排序
    if (amount != null && amount.isNotEmpty) {
      amount.sort((a, b) =>
          b.coinCoverAmountDouble().compareTo(a.coinCoverAmountDouble()));
      amount = amount.fold([], (previousValue, element) {
        if (!previousValue.any((item) => item.coinName == element.coinName)) {
          previousValue.add(element);
        }
        return previousValue;
      });
      list.addAll(amount);
    }
    //无资产按权重从大到小，权重相同按币种名，保证顺序稳定
    final listByWeight = [...noAmount]..sort((a, b) {
        final byWeight = (b.coinWeight ?? 0).compareTo(a.coinWeight ?? 0);
        if (byWeight != 0) {
          return byWeight;
        }
        return (a.coinName ?? "1").compareTo(b.coinName ?? "1");
      });

    //前 10 个保持权重顺序，10 个以后按照 ASC 码顺序
    list.addAll(listByWeight.take(10));
    if (listByWeight.length > 10) {
      final listByName = listByWeight.sublist(10)
        ..sort((a, b) => (a.coinName ?? "1").compareTo(b.coinName ?? "1"));
      list.addAll(listByName);
    }
    return list;
  }

  //获取金额显示状态
  void _getVisibleSpotNoAsset() async {
    MSXWalletPrefs.getVisibleSpotNoAsset().then((value) {
      if (value == null) {
        isShowZeroAsset.value = true;
        setVisibleSpotNoAsset(balanceModel.value.isShowAsset.value);
      } else {
        isShowZeroAsset.value = value;
      }
      filtrationList();
    });
  }

  //设置金额显示状态
  void setVisibleSpotNoAsset(bool isShowAsset) async {
    MSXWalletPrefs.setVisibleSpotNoAsset(isShowAsset);
    _getVisibleSpotNoAsset();
  }

  // 清空搜索
  clearCoin(value) {
    searchStr.value = "";
    filtrationList();
    update();
  }

  void _searchSelectCoin(String searchContent) {
    searchStr.value = searchContent;
    filtrationList();
    _getOflineAssets();
    update();
  }

  //过滤数据
  void filtrationList() {
    late List<MSXWalletSpotCoinModel?> listTotal = [];
    listTotal.addAll(_oldList);
    if (!isShowZeroAsset.value) {
      listTotal.removeWhere((element) {
        Decimal coinTotal = Decimal.fromJson(element?.coinTotalAmount ?? '0');
        return coinTotal <= Decimal.zero;
      });
    }

    // 查询数据
    if (searchStr.value.isNotNullOrBlank) {
      listTotal.removeWhere((element) => !(element?.coinName
              ?.toLowerCase()
              .contains(searchStr.toLowerCase()) ??
          true));
    }
    //设置显示数据
    list.value = listTotal.toSet().toList();
    update();
    if (list.isEmpty) {
      refreshController.loadNoData();
    } else {
      refreshController.loadComplete();
    }
  }

  // 查询数据
  searchCoin(value) {
    _searchSelectCoin(value);
  }

  void bugCoinMakeThirdParty() async {
    MSXLoading.show();
    _repository.getIfMakeThirdPartyPayments().then((value) {
      MSXLoading.dismiss();
      _bugCoinPopup(context, !(value?.limit ?? false));
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  //买币弹框
  void _bugCoinPopup(BuildContext context, bool ifShowThird) {
    showMSXPurchaseDialog(context, enableThirdParty: false);
  }
}
