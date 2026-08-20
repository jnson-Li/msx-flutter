import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_mixin/msx_stocks_symbol_listener_mixin.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';

class MSXWalletStockController extends MSXBaseGetxController
    with MSXStocksSymbolListenerMixin, MSXAppInfoEventObserver {
  String totalSeeAmount = "0.00";
  String totalSeeConvertAmount = "0.00";

  RxString usAvailableAmountLabel = "0.00".obs;
  RxString usFrozenAmountLabel = "0.00".obs;
  RxString usConvertAmountLabel = "0.00".obs;
  String usAvailableAmount = "0.00";
  String usFrozenAmount = "0.00";
  String usConvertAmount = "0.00";

  RxString hkAvailableAmountLabel = "0.00".obs;
  RxString hkFrozenAmountLabel = "0.00".obs;
  RxString hkConvertAmountLabel = "0.00".obs;
  String hkAvailableAmount = "0.00";
  String hkFrozenAmount = "0.00";
  String hkConvertAmount = "0.00";

  MSXStockAllProperty? properties = null;
  RxString downloadTip = "".obs;
  String downloadUrl = "";

  RxString imagePath = MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes.obs;

  RxList<MSXFinanceCoinItem> positionCurrency = <MSXFinanceCoinItem>[].obs;

  // 港股持仓
  RxList<MSXStockHoldingItemViewData> hkHoldingObs =
      <MSXStockHoldingItemViewData>[].obs;

  // 美股持仓
  RxList<MSXStockHoldingItemViewData> usHoldingObs =
      <MSXStockHoldingItemViewData>[].obs;

  // 港股持仓原始数据
  List<MSXStockHoldingItemViewData> hkHoldingList = <MSXStockHoldingItemViewData>[];

  // 美股持仓原始数据
  List<MSXStockHoldingItemViewData> usHoldingList = <MSXStockHoldingItemViewData>[];

  //搜索字符
  RxString searchContent = "".obs;

  //小额资产
  RxString limitAmount = "0.0001".obs;

  final RxBool _isLoading = true.obs;

  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;

  /// 顶部提示状态 默认0：什么也不显示，1：快速开始；2：合作方下载链接
  RxInt topTopState = 0.obs;

  //搜索字符
  RxString searchStr = "".obs;

  RxInt tabIndex = 0.obs;

  Rx<MSXWalletBalanceModel> blanceModel = MSXWalletBalanceModel().obs;

  MSXHostAppRepository hostAppRepository = MSXHostAppRepository();

  final RefreshController refreshController =
      RefreshController(initialRefresh: false);

  final financeRepository = MSXFinanceRepository();
  final MSXSpotApiRepository spotApiRepository = MSXSpotApiRepository();

  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    onRefresh();
  }

  /// 股票信息列表变化时，更新持仓列表
  onStockSymbolListChanged() {
    _getStockBalance();
  }

  /// app语言变化时，更新文案显示
  @override
  void appInfoChanged(MSXAppInfo appInfo) {
    // 主题模式发生变化时，刷新所有卡片的 icon
    if (topTopState.value == 2 && properties != null) {
      langFilter(appInfo.lang, properties!);
    }
  }

  /// 获取金额显示状态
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
      // _showOtherAsset();
    });
  }

  /// 设置金额显示状态
  void settingStatus() {
    MSXWalletPrefs.setAssetIsEyes(!blanceModel.value.isShowAsset.value);
    blanceModel.value.isShowAsset.value = !blanceModel.value.isShowAsset.value;
    showAssetByStatus();
  }

  /// 根据状态显示资金字段
  showAssetByStatus() {
    gettingStatus();
    if (blanceModel.value.isShowAsset.value) {
      blanceModel.value.totalAssetsAmount.value = totalSeeAmount;
      blanceModel.value.totalAssetsConvertAmount.value = totalSeeConvertAmount;
      usAvailableAmountLabel.value = usAvailableAmount;
      usFrozenAmountLabel.value = usFrozenAmount;
      usConvertAmountLabel.value = usConvertAmount;
      hkAvailableAmountLabel.value = hkAvailableAmount;
      hkFrozenAmountLabel.value = hkFrozenAmount;
      hkConvertAmountLabel.value = hkConvertAmount;
    } else {
      blanceModel.value.totalAssetsAmount.value = getHideAssetText();
      blanceModel.value.totalAssetsConvertAmount.value =
          "≈${getFiatSymbol(blanceModel.value.fiatConvert.value)}${getHideAssetText()}";
      usAvailableAmountLabel.value = getHideAssetText();
      usFrozenAmountLabel.value = getHideAssetText();
      usConvertAmountLabel.value = getHideAssetText();
      hkAvailableAmountLabel.value = getHideAssetText();
      hkFrozenAmountLabel.value = getHideAssetText();
      hkConvertAmountLabel.value = getHideAssetText();
    }
    // _showOtherAsset();
  }

  final _walletRepository = MSXWalletRepository();

  void clearData() async {
    _isLoading.value = false;
    totalSeeAmount = "0.00";
    totalSeeConvertAmount = "0.00";
    usAvailableAmount = "0.00";
    usFrozenAmount = "0.00";
    usConvertAmount = "0.00";
    hkAvailableAmount = "0.00";
    hkFrozenAmount = "0.00";
    hkConvertAmount = "0.00";
    hkHoldingObs.value = [];
    usHoldingObs.value = [];
    showAssetByStatus();
  }

  void onRefresh() async {
    //获取币种资产
    blanceModel.value.isShowAsset.value =
        (await MSXWalletPrefs.getAssetIsEyes())!;
    _getStockBalance();
    _getStockProperties();
    // update();
  }

  // 获取股票资产
  Future<void> _getStockBalance() async {
    var balanceRaw = await _walletRepository.getStockBalance();
    hkHoldingList.clear();
    usHoldingList.clear();
    hkHoldingObs.value = [];
    usHoldingObs.value = [];
    // 将未加工数据拆为三份：1.顶部概览数据；2.港股数据；3.美股数据
    // 1.计算顶部概览数据
    totalSeeAmount = balanceRaw.totalUsdtAmount;
    totalSeeConvertAmount = MSXWalletRepository()
            .calculatePricingCurrency("usdt", balanceRaw.totalUsdtAmount) ??
        "0";
    balanceRaw.assets.forEach((item) {
      if (item.isQuote == 1) {
        // 顶部USDT数据
        if (item.market == "US") {
          usAvailableAmount = item.availableAmount;
          usFrozenAmount = item.frozenAmount;
          usConvertAmount = item.transferAmount;
          return;
        }
        // 顶部HKDJ数据
        if (item.market == "HK") {
          hkAvailableAmount = item.availableAmount;
          hkFrozenAmount = item.frozenAmount;
          hkConvertAmount = item.transferAmount;
          return;
        }
      }
      var symbolRaw =
          "${item.currency}_${item.market.toUpperCase() == "HK" ? "hkdj" : "usdt"}";
      var config = stocksDataController.stockSymbolList.firstWhereOrNull((e) {
        return e.baseCurrency == item.currency;
      });
      var displayName = config?.displayName?.split("/")[0] ?? "--";
      if (item.isQuote == 0) {
        // 2.筛选港股数据
        if (item.market == MSXStockMarketType.hk.value) {
          hkHoldingList.add(MSXStockHoldingItemViewData(
              displayName,
              item.isStake == 1,
              "${config?.baseCurrency ?? "--"}.${config?.market ?? "--"}",
              item.totalAmount,
              item.marketValue,
              "HKDJ",
              item.availableAmount,
              item.stakeFrozenNum,
              item.frozenAmount,
              symbolRaw));
          return;
        }
        // 3.筛选美股数据
        if (item.market == MSXStockMarketType.us.value) {
          usHoldingList.add(MSXStockHoldingItemViewData(
              displayName,
              item.isStake == 1,
              "${config?.baseCurrency?.toUpperCase() ?? "--"}.${config?.market ?? "--"}",
              item.totalAmount,
              item.marketValue,
              "USDT",
              item.availableAmount,
              item.stakeFrozenNum,
              item.frozenAmount,
              symbolRaw));
          return;
        }
      }
    });
    hkHoldingObs.value = hkHoldingList;
    usHoldingObs.value = usHoldingList;
    isWaitingLoad.value = false;
    refreshController.refreshCompleted();
    showAssetByStatus();
  }

  /// 查询数据
  searchCoin(value) {
    hkHoldingObs.value = hkHoldingList.filter((item) {
      return item.name.contains(value) || item.symbol.contains(value);
    }).toList();
    usHoldingObs.value = usHoldingList.filter((item) {
      return item.name.contains(value) || item.symbol.contains(value);
    }).toList();
    // update();
  }

  /// 清空搜索
  clearCoin(value) {
    searchStr.value = "";
    hkHoldingObs.value = hkHoldingList;
    usHoldingObs.value = usHoldingList;
    // update();
  }

  /// 获取股票配置以显示顶部UI
  /// 通过地址认证并获取到有效字段则显示合作方下载UI
  /// 否则显示快速开始教程UI
  Future<void> _getStockProperties() async {
    var authInfo = await MSXStocksApi.getAuthInfo();
    var properties = await MSXStocksApi.getStockAllProperties();
    if (authInfo != null &&
        authInfo.addressAuth == 2 &&
        properties != null &&
        properties.copywritingAsset != null) {
      final lang = await MSXLocalizationUtils().getCurrentLan();
      if (langFilter(lang, properties)) {
        // 地址认证通过并且获取到有效信息
        topTopState.value = 2;
      } else {
        // 字段无效则
        topTopState.value = 1;
      }
      return;
    }
    topTopState.value = 1;
  }

  /// 根据语言提取对应提示文案,如果匹配到有效字段，返回true，否则返回false
  bool langFilter(String? lang, MSXStockAllProperty properties) {
    var cn = properties.copywritingAsset?.zhCN ?? '';
    var hk = properties.copywritingAsset?.zhHK ?? '';
    var en = properties.copywritingAsset?.en ?? '';
    if (lang == 'zh_CN' && cn.isNotEmpty) {
      // 匹配到简体并且字段有效
      downloadTip.value = cn;
      downloadUrl = properties.securitiesDownload?.zhCN ?? '';
      return true;
    }
    if (lang == 'zh_TW' && hk.isNotEmpty) {
      // 匹配到繁体并且字段有效
      downloadTip.value = hk;
      downloadUrl = properties.securitiesDownload?.zhHK ?? '';
      return true;
    }
    if (en.isNotEmpty) {
      // 其他语言只要字段有效则显示
      downloadTip.value = en;
      downloadUrl = properties.securitiesDownload?.en ?? '';
      return true;
    }
    return false;
  }
}

class MSXStockHoldingItemViewData {
  String name; // 股票名
  bool pledgable; // 是否可质押
  String symbol; // 股票代码
  String position; // 持仓
  String value; // 价值
  String currency; // 货币
  String available; // 可用
  String pledged; // 已质押
  String frozen; // 已冻结
  String symbolRow; // 数据模型中的原始股票代码

  MSXStockHoldingItemViewData(
      this.name,
      this.pledgable,
      this.symbol,
      this.position,
      this.value,
      this.currency,
      this.available,
      this.pledged,
      this.frozen,
      this.symbolRow);
}
