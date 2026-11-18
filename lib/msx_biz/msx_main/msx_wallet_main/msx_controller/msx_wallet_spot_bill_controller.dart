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
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXWalletSpotBillController extends GetxController
    with GetTickerProviderStateMixin {
  /// [repository] 仅用于测试注入，默认使用真实资产仓库。
  MSXWalletSpotBillController({MSXWalletRepository? repository})
      : _walletRepository = repository ?? MSXWalletRepository();

  final MSXWalletRepository _walletRepository;

  /// 账单请求序号：切换 Tab、下拉刷新或页面关闭后，旧请求的结果必须被丢弃，
  /// 避免旧 Tab 的账单晚返回时覆盖当前 Tab 的列表。
  int _billRequestId = 0;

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
    // 先让在途账单请求失效，避免页面销毁后回调再操作已释放的刷新控制器。
    _billRequestId++;
    tabController.dispose();
    refreshController.dispose();
    super.onClose();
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
    _walletRepository.getSpotCoinMarketConfig(currency).then((value) {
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
  }



  _finishLoad() {
    if (refreshController.isLoading) {
      refreshController.loadComplete();
    }
    if (refreshController.isRefresh) {
      refreshController.refreshCompleted();
    }
  }

  /// 请求失败时按当前刷新状态复位：上拉加载失败必须 loadFailed，
  /// 否则底部加载状态会一直停留在「加载中」。
  void _failLoad() {
    if (refreshController.isLoading) {
      refreshController.loadFailed();
    } else {
      refreshController.refreshFailed();
    }
  }

  Future<void> getSpotBill() async {
    // 请求参数与「首页/追加」判断都在发起时固化，不在响应时再读 nextID，
    // 否则期间 nextID 被其他请求改写会导致列表被错误替换或重复追加。
    final requestId = ++_billRequestId;
    final fromId = nextID.value;
    final isFirstPage = fromId.isNullOrEmpty;
    return _walletRepository
        .getSpotBills(currencyStr.value, selectType.value.types, fromId)
        .then((value) {
      // 已有更新的请求（如切换了 Tab）或页面已关闭，丢弃旧结果。
      if (requestId != _billRequestId) return;
      List<MSXWalletBillListItem> list = value?.items ?? [];
      _finishLoad();
      firstLoad.value = false;
      if (isFirstPage) {
        billList.value = list;
      } else {
        billList.addAll(list);
      }
      total.value = value;
      nextID.value = list.lastOrNull?.id ?? '';
      update();
    }, onError: (error) {
      if (requestId != _billRequestId) return;
      firstLoad.value = false;
      update();
      _failLoad();
    });
  }

  Future<void> fetchUserBalance() async {
    try {
      final convertCoin = MSXConvertRepository().currency;
      final userBalance = await _walletRepository.getSpotAssetData(
          convert: convertCoin, currencies: currencyStr.value);
      balance.value = userBalance;
      convertAmount.value = _walletRepository.calculatePricingCurrency(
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
