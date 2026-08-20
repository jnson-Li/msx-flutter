import 'dart:async';

import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_order_list_modal.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXWalletFinancialController extends MSXBaseGetxController {
  RxString cumulativeAmount = "0".obs;
  RxString yesterdayAmount = "0.00".obs;
  RxString cumulativeConvertAmount = "0".obs;
  RxString yesterdayConvertAmount = "0".obs;
  RxString totalSeeAmount = "0".obs;
  RxString cumulativeSeeAmount = "0".obs;
  RxString totalSeeConvertAmount = "0".obs;
  RxString yesterdaySeeAmount = "0.00".obs;
  RxString cumulativeSeeConvertAmount = "0".obs;
  RxString yesterdaySeeConvertAmount = "0".obs;
  RxString imagePath = MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes.obs;

  RxList<MSXFinanceCoinItem> positionCurrency = <MSXFinanceCoinItem>[].obs;
  RxList<MSXFinanceProductItem> positionProduct =
      <MSXFinanceProductItem>[].obs;

  // 持有产品
  Rx<MSXWalletFinancialProductViewModel?> holdProducts =
      MSXWalletFinancialProductViewModel().obs;

  RxList<MSXCurrencyConfig?>? coinConfig = <MSXCurrencyConfig>[].obs;

  //搜索字符
  RxString searchContent = "".obs;

  //是否显示0资产
  RxBool isShowZeroAsset = false.obs;

  //小额资产
  RxString limitAmount = "0.0001".obs;

  final RxBool _isLoading = true.obs;

  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;
  //搜索字符
  RxString searchStr = "".obs;

  RxInt tabIndex = 0.obs;

  Rx<MSXWalletBalanceModel> blanceModel = MSXWalletBalanceModel().obs;

  final RefreshController refreshController =
      RefreshController(initialRefresh: false);

  final financeRepository = MSXFinanceRepository();
  final MSXSpotApiRepository spotApiRepository = MSXSpotApiRepository();

  RxBool? oneClickEnable;
  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    _getVisibleFinancialNoAsset();
    _getLimitAmountConfig();
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      coinConfig?.value = value ?? [];
      update();
    }).onError(
      (error, stackTrace) {},
    );
    _onRefresh();
  }

  void _onRefresh() async {
    getCoinConvertRateList();
    getOneClickFinance(toRefresh: false);
  }

  //获取小额资产配置
  void _getLimitAmountConfig() {
    MSXWalletRepository().getLimitAmountConfig().then((value) {
      if (value != null) {
        limitAmount.value = value.limitAmount ?? "0.0001";
      }
    });
  }

  void getOneClickFinance({bool toRefresh = false}) {
    financeRepository.getOneClick().then((value) {
      oneClickEnable?.value = value;
      update();
      if (toRefresh) {
        _getFinancePositions();
      }
    });
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        blanceModel.value.isShowAsset.value = true;
        imagePath.value = blanceModel.value.isShowAsset.value
            ? MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes
            : MsximageAsset.assetSvgMsxIconsWalletIconHideEyes;

        settingStatus();
      } else {
        blanceModel.value.isShowAsset.value = value;
        imagePath.value = blanceModel.value.isShowAsset.value
            ? MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes
            : MsximageAsset.assetSvgMsxIconsWalletIconHideEyes;
      }
      update();

      _showOtherAsset();
    });
  }

  //设置金额显示状态
  void settingStatus() {
    MSXWalletPrefs.setAssetIsEyes(!blanceModel.value.isShowAsset.value);
    blanceModel.value.isShowAsset.value = !blanceModel.value.isShowAsset.value;
    gettingStatus();
    if (blanceModel.value.isShowAsset.value) {
      blanceModel.value.totalAssetsAmount.value = totalSeeAmount.value;
      blanceModel.value.totalAssetsConvertAmount.value =
          totalSeeConvertAmount.value;
      cumulativeAmount.value = cumulativeSeeAmount.value;
      cumulativeConvertAmount.value = cumulativeSeeConvertAmount.value;
      yesterdayAmount.value = yesterdaySeeAmount.value;
      yesterdayConvertAmount.value = yesterdaySeeConvertAmount.value;
    } else {
      blanceModel.value.totalAssetsAmount.value = getHideAssetText();
      blanceModel.value.totalAssetsConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      cumulativeAmount.value = getHideAssetText();
      cumulativeConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      yesterdayAmount.value = getHideAssetText();
      yesterdayConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
    }
  }

  //获取折合汇率列表
  void getCoinConvertRateList() async {
    //获取币种资产
    blanceModel.value.isShowAsset.value =
        (await MSXWalletPrefs.getAssetIsEyes())!;
    _getOtherAsset();
    _getFinancePositions();
    refreshController.refreshCompleted();
  }

  final _walletRepository = MSXWalletRepository();

  /// 计算持有产品的利息
  void _computeProductListApy() async {
    int index = 0;
    while (index < positionProduct.length) {
      final element = positionProduct[index];
      if (element.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
        int i = 0;
        if (element.products != null) {
          while (i < element.products!.length) {
            final child = element.products![i];
            final currencyPrice = _walletRepository.calculatePricingCurrency(
                child.currency.toLowerCase(), "1");
            final interestCurrencyPrice =
                _walletRepository.calculatePricingCurrency(
                    child.interestCurrency.toLowerCase(), "1");

            child.referenceAnnualIncome =
                "${MSXApy.apyListToStringLaunchPool((interestCurrencyPrice ?? "0").reverseFormat() ?? 0, (currencyPrice ?? "0").reverseFormat() ?? 0, child.subscribed, child.poolReward, child.duration).toDecimalString(scale: 2)}%";
            update();
            i++;
          }
        }
      }
      index++;
    }
  }

  /// 计算持有产品的利息
  void _computeCurrencyListApy() async {
    int index = 0;
    while (index < positionCurrency.length) {
      final element = positionCurrency[index];
      int i = 0;
      if (element.products != null) {
        while (i < element.products!.length) {
          final child = element.products![i];
          if (child.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
            final currencyPrice = _walletRepository.calculatePricingCurrency(
                element.currency?.toLowerCase() ?? "usdt", "1");
            final interestCurrencyPrice =
                _walletRepository.calculatePricingCurrency(
                    child.interestCurrency?.toLowerCase() ?? "usdt", "1");
            child.referenceAnnualIncome =
                "${(MSXApy.apyListToStringLaunchPool((interestCurrencyPrice ?? "0").reverseFormat() ?? 0, (currencyPrice ?? "0").reverseFormat() ?? 0, child.subscribed ?? 0, child.poolReward ?? 0, child.duration ?? 0)).toDecimalString(scale: 2)}%";
            update();
          }
          i++;
        }
      }
      index++;
    }
  }

  //获取累计、昨日资产
  void _getOtherAsset() async {
    holdProducts.value =
        await MSXWalletRepository().getFinancialProductData(convert: '');
    setTotalAssets(holdProducts.value?.totalAssets ?? "0",
        holdProducts.value?.totalAssetsBtc);
    _showOtherAsset();
  }

  void _showOtherAsset() async {
    if (blanceModel.value.isShowAsset.value) {
      if (holdProducts.value != null) {
        String? convertCumulativeAmount = "0.00";
        String? convertYesterdayAmount = "0.00";
        if (holdProducts.value!.totalInterestAmount != null &&
            holdProducts.value!.totalInterestAmount!.isNotEmpty) {
          convertCumulativeAmount = MSXWalletRepository()
              .calculatePricingCurrency(
                  "usdt", holdProducts.value?.totalInterestAmount ?? '0');
        }
        if (holdProducts.value?.lastInterestAmount != null &&
            holdProducts.value!.lastInterestAmount!.isNotEmpty) {
          convertYesterdayAmount = MSXWalletRepository()
              .calculatePricingCurrency(
                  "usdt", holdProducts.value?.lastInterestAmount ?? '0');
        }

        cumulativeAmount.value = holdProducts.value?.totalInterestAmount
                ?.toTotalAssetDecimalString() ??
            getUSDTZeroAssetText();
        if (blanceModel.value.coinCovert.toLowerCase() == 'btc') {
          cumulativeAmount.value = holdProducts.value?.totalInterestAmountBtc
                  ?.toTotalAssetDecimalString() ??
              getUSDTZeroAssetText();
        }
        cumulativeConvertAmount.value =
            "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}$convertCumulativeAmount";
        yesterdayAmount.value = holdProducts.value?.lastInterestAmount
                ?.toTotalAssetDecimalString() ??
            getUSDTZeroAssetText();
        if (blanceModel.value.coinCovert.toLowerCase() == 'btc') {
          yesterdayAmount.value = holdProducts.value?.lastInterestAmountBtc
                  ?.toTotalAssetDecimalString() ??
              getUSDTZeroAssetText();
        }
        yesterdayConvertAmount.value =
            "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}$convertYesterdayAmount";
        _changeSeeData();
      } else {
        String? convertAmount =
            MSXWalletRepository().calculatePricingCurrency("usdt", '0.00');

        cumulativeAmount.value = getUSDTZeroAssetText();
        cumulativeConvertAmount.value =
            "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}$convertAmount";
        yesterdayAmount.value = getUSDTZeroAssetText();
        yesterdayConvertAmount.value =
            "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}$convertAmount";
        _changeSeeData();
      }
    } else {
      cumulativeAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      cumulativeConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      yesterdayAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      yesterdayConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      _changeSeeData();
    }
    update();
  }

  void setTotalAssets(String? totalAssets, String? tototalAssetsBtc) async {
    _isLoading.value = false;
    if (totalAssets != null) {
      String? convertAmount =
          MSXWalletRepository().calculatePricingCurrency("usdt", totalAssets);

      blanceModel.value.totalAssetsConvertAmount.value = "$convertAmount";
      if (blanceModel.value.coinCovert.value.toLowerCase() == 'btc') {
        blanceModel.value.totalAssetsAmount.value =
            tototalAssetsBtc?.toTotalAssetDecimalString() ??
                getBtcZeroAssetText();
        totalSeeAmount.value = blanceModel.value.totalAssetsAmount.value;
      } else {
        blanceModel.value.totalAssetsAmount.value =
            totalAssets.toTotalAssetDecimalString() ?? getUSDTZeroAssetText();
        totalSeeAmount.value = blanceModel.value.totalAssetsAmount.value;
      }
      totalSeeConvertAmount.value =
          blanceModel.value.totalAssetsConvertAmount.value;
      update();
    } else {
      blanceModel.value.totalAssetsConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getUSDTZeroAssetText()}";
      blanceModel.value.totalAssetsAmount.value = getUSDTZeroAssetText();
      totalSeeAmount.value = blanceModel.value.totalAssetsAmount.value;
      totalSeeConvertAmount.value =
          blanceModel.value.totalAssetsConvertAmount.value;
      update();
    }
    if (!blanceModel.value.isShowAsset.value) {
      blanceModel.value.totalAssetsAmount.value = getHideAssetText();
      blanceModel.value.totalAssetsConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
    }
  }

  //显示改变金额
  void _changeSeeData() {
    cumulativeSeeAmount.value = cumulativeAmount.value;
    cumulativeSeeConvertAmount.value = cumulativeConvertAmount.value;
    yesterdaySeeAmount.value = yesterdayAmount.value;
    yesterdaySeeConvertAmount.value = yesterdayConvertAmount.value;
  }

  //获取金额显示状态
  void _getVisibleFinancialNoAsset() async {
    MSXWalletPrefs.getVisibleFinancialNoAsset().then((value) {
      isShowZeroAsset.value = value ?? true;
      update();
    });
  }

  void onRefresh() async {
    _getCoinConvertRateList();
    getOneClickFinance(toRefresh: false);
  }

  //获取折合汇率列表
  void _getCoinConvertRateList() async {
    //获取币种资产
    blanceModel.value.isShowAsset.value =
        (await MSXWalletPrefs.getAssetIsEyes())!;
    _getOtherAsset();
    _getFinancePositions();

    refreshController.refreshCompleted();
  }

  void _getFinancePositions() {
    financeRepository.getPositionCurrency().then((value) {
      positionCurrency.value =
          value.map((e) => MSXFinanceCoinItem.fromResp(e)).toList();
      update();
      isWaitingLoad.value = false;
      MSXFinanceCoinItem.getAmountCover(
              getFiatSymbol(blanceModel.value.fiatConvert.value),
              positionCurrency,
              spotApiRepository)
          .then((value) {
        _computeCurrencyListApy();
      });
    }).onError((error, stackTrace) {});

    financeRepository.getPositionProduct().then((value) {
      positionProduct.value =
          value.map((e) => MSXFinanceProductItem.fromResp(e)).toList();
      update();
      MSXFinanceProductItem.getAmountCover(
              getFiatSymbol(blanceModel.value.fiatConvert.value),
              positionProduct,
              spotApiRepository)
          .then((value) {
        _computeProductListApy();
        update();
      });
    }).onError((error, stackTrace) {});
  }
}
