import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_bill_list_total.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_mxc_wallet_bill_type.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_wallet/msx_models/msx_maxapy_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXWalletSpotBillController extends GetxController
    with GetTickerProviderStateMixin {
  //是不是子账户
  RxBool isSubAccount = false.obs;
  final balance = Rxn<MSXWalletSpotViewModel>(MSXWalletSpotViewModel());

  RxList<MSXSpotTicker24h> tickers = <MSXSpotTicker24h>[].obs;

  RxString convertAmount = ''.obs;
  // 缓存未收录新币或接口返回空数据时允许置空；不能把非空 .obs 赋给可空 Rx。
  final currency = Rxn<MSXCurrencyConfig>(MSXCurrencyConfig());
  RxBool isLoadBalance = true.obs;

  Rx<MSXWalletsBillType> selectType = MSXWalletsBillType.all.obs;
  RxList<MSXWalletsBillType> allTyps = <MSXWalletsBillType>[
    MSXWalletsBillType.all,
    MSXWalletsBillType.deposit,
    MSXWalletsBillType.withdraw,
    // MSXWalletsBillType.transfer,
    // MSXWalletsBillType.otc,
    // MSXWalletsBillType.nft,
    MSXWalletsBillType.system,
    // MSXWalletsBillType.finance,
    MSXWalletsBillType.launchpad,
    // MSXWalletsBillType.borrowing,
  ].obs;
  final total = Rxn<MSXWalletBillListTotal>(MSXWalletBillListTotal());

  RxString nextID = ''.obs;
  RxInt mTabSelect = 0.obs;

  RxBool firstLoad = true.obs;
  RxString currencyStr = ''.obs;

  ///是否显示资金
  RxBool isShowAsset = true.obs;
  final RefreshController refreshController =
      RefreshController(initialRefresh: false);
  RxList<MSXWalletBillListItem> billList = <MSXWalletBillListItem>[].obs;

  //
  Rx<MSXJCAppMaxApyModel?> appMaxApyModel = MSXJCAppMaxApyModel.fromJson({}).obs;
  // 标签数量取实际启用的账单类型，避免功能裁剪后与 TabBar 长度不一致。
  late final TabController tabController =
      TabController(length: allTyps.length, vsync: this);
  late TabController tabTickerController;

  //
  final _repository = MSXFinanceRepository();

  final Rxn<SafetyWalletInfo?> safetyWalletInfo = Rxn<SafetyWalletInfo?>();

  ///是否支持保险库资产
  RxBool isSpotSafetyWalletAsset = false.obs;

  RxBool isLoadingSafetyWalletAssets = true.obs;
  RxString safetyWalletAssets = "--".obs;

  void setCurrencyStr(String mCurrencyStr) {
    currencyStr.value = mCurrencyStr;
  }

  void init() {
    currency.value = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currencyStr.value);
    _gettingStatus();
    tabController.addListener(() {
      mTabSelect.value = tabController.index;
      selectType.value = allTyps[mTabSelect.value];
      nextID.value = '';
      onRefresh();
      update();
    });
  }

  @override
  void onClose() {
    tabController.dispose();
  }

  void _gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        isShowAsset.value = true;
        changeAssetStatus(isShowAsset.value);
        update();
      } else {
        isShowAsset.value = value;
        update();
      }
    });
  }

  //设置金额显示状态
  void settingStatus() {
    MSXWalletPrefs.setAssetIsEyes(!isShowAsset.value);
    isShowAsset.value = !isShowAsset.value;
    update();
  }

  Future<void> getCurrencyMarket(String currency) async {
    MSXWalletRepository().getSpotCoinMarketConfig(currency).then((value) {
      tabTickerController = TabController(length: value.length, vsync: this);
      tickers.value = value;
      update();
    });
  }

  Future<void> getProductAppMaxApyList() async {
    _repository
        .getProductAppMaxApyList(currencyId: currency.value?.id)
        .then((value) {
      if (value != null) {
        appMaxApyModel.value = value;
        update();
      }
    });
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    this.isShowAsset.value = isShowAsset;
    update();
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        isShowAsset.value = true;
        changeAssetStatus(isShowAsset.value);
        update();
      } else {
        isShowAsset.value = value;
        update();
      }
    });
  }

  onRefresh() async {
    getSpotBill();
    getProductAppMaxApyList();
    if (nextID.value.isNullOrEmpty) {
      fetchUserBalance();
    }
    getSafetyWalletInfoAndCurrency(
        infoForceRefresh: true, currencyForceRefresh: false);
  }

  void getSafetyWalletInfoAndCurrency(
      {bool infoForceRefresh = true, bool currencyForceRefresh = true}) {
    MSXSafetyWalletManger.instance
        .getSafetyWalletInfoAndCurrency(
            infoForceRefresh: infoForceRefresh,
            currencyForceRefresh: currencyForceRefresh)
        .then((value) async {
      bool isDisplay = await MSXSafetyWalletManger.instance
              .isSafetyWalletSpotOpen(currency.value?.id ?? 0) ??
          false;
      isSpotSafetyWalletAsset.value = isDisplay;
      safetyWalletInfo.value = value.info;
      isLoadingSafetyWalletAssets.value = true;
      if (isDisplay) {
        var walletCurrency = await MSXSafetyWalletManger.instance
            .getSafetyWalletSupportCoinInfo(currency.value?.id ?? 0);
        String contract = walletCurrency?.contract ?? "";
        if (walletCurrency != null) {


          MSXSafetyWalletManger.instance
              .getSafeWalletAssets(
                  walletAddress: safetyWalletInfo.value?.address ?? "",
                  contract: contract)
              .then((value) {
            safetyWalletAssets.value = value;
            isLoadingSafetyWalletAssets.value = false;
          });
        }
      }
    });
  }

  _finishLoad() {
    if (refreshController.isLoading) {
      refreshController.loadComplete();
    }
    if (refreshController.isRefresh) {
      refreshController.refreshCompleted();
    }
  }

  Future<void> getSpotBill() async {
    MSXWalletRepository()
        .getSpotBills(currencyStr.value, selectType.value.types, nextID.value)
        .then((value) {
      List<MSXWalletBillListItem> list = value?.items ?? [];
      if (list.isEmpty) {
        _finishLoad();
      } else {
        _finishLoad();
      }
      firstLoad.value = false;
      if (nextID.value.isNullOrEmpty) {
        billList.value = list;
      } else {
        billList.addAll(list);
      }
      total.value = value;
      nextID.value = list.lastOrNull?.id ?? '';
      update();
    }, onError: (error) {
      firstLoad.value = false;
      update();
      refreshController.refreshFailed();
    });
  }

  Future<void> fetchUserBalance() async {
    try {
      final convertCoin = MSXConvertRepository().currency;
      final userBalance = await MSXWalletRepository().getSpotAssetData(
          convert: convertCoin, currencies: currencyStr.value);
      balance.value = userBalance;
      convertAmount.value = MSXWalletRepository().calculatePricingCurrency(
              'usdt',
              balance.value?.assets?.firstOrNull?.convertUsdtAmount ?? '') ??
          '';
      isLoadBalance.value = false;
      update();
    } catch (e) {
      balance.value = MSXWalletSpotViewModel();
      convertAmount.value = "0.00";
      update();
    }
  }
}
