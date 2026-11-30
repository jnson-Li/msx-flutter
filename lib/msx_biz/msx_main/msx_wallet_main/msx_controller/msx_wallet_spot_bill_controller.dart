import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_bill_list_total.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_mxc_wallet_bill_type.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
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

  /// 币种配置解析序号：避免旧的 RWA 回退结果覆盖新币种。
  int _currencyResolveId = 0;

  //是不是子账户
  RxBool isSubAccount = false.obs;
  final balance = Rxn<MSXWalletSpotViewModel>(MSXWalletSpotViewModel());

  RxList<MSXSpotTicker24h> tickers = <MSXSpotTicker24h>[].obs;

  RxString convertAmount = ''.obs;
  // 缓存未收录新币或接口返回空数据时允许置空；不能把非空 .obs 赋给可空 Rx。
  final currency = Rxn<MSXCurrencyConfig>(MSXCurrencyConfig());

  /// 标题/行情产品身份：现货缓存命中为 spot；仅 RWA 配置命中为 rwa。
  final product = MSXSpotProduct.spot.obs;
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
    MSXWalletsBillType.launchpad,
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
  // 标签数量取实际启用的账单类型，避免功能裁剪后与 TabBar 长度不一致。
  late final TabController tabController =
      TabController(length: allTyps.length, vsync: this);
  late TabController tabTickerController;

  //

  void setCurrencyStr(String mCurrencyStr) {
    currencyStr.value = mCurrencyStr;
  }

  void init() {
    // 先同步读现货缓存；缺失时再异步回退 RWA，保持币币详情页 UI。
    resolveCurrencyConfig();
    _gettingStatus();
    tabController.addListener(() {
      mTabSelect.value = tabController.index;
      selectType.value = allTyps[mTabSelect.value];
      nextID.value = '';
      onRefresh();
      update();
    });
  }

  /// 现货缓存优先；查不到再读 RWA 配置填 logo/名称，并标记 product=rwa。
  Future<void> resolveCurrencyConfig() async {
    final requestId = ++_currencyResolveId;
    final key = currencyStr.value;
    final spot = MSXCurrencyConfigRepository().getCurrencyConfig(currency: key);
    if (spot != null) {
      currency.value = spot;
      product.value = MSXSpotProduct.spot;
      update();
      return;
    }
    try {
      final rwaConfigs = await _walletRepository.getRwaCurrencies();
      if (requestId != _currencyResolveId) return;
      final match = matchCurrencyConfig(key, rwaConfigs);
      currency.value = match;
      product.value =
          match != null ? MSXSpotProduct.rwa : MSXSpotProduct.spot;
      update();
      // RWA 行情目录与币币隔离，配置回落后补刷「去交易」列表。
      if (match != null) {
        await getCurrencyMarket(key);
      }
    } catch (error, stackTrace) {
      if (requestId != _currencyResolveId) return;
      debugPrint(
          'Spot bill RWA currency resolve failed: ${error.runtimeType}\n$stackTrace');
      currency.value = null;
      product.value = MSXSpotProduct.spot;
      update();
    }
  }

  /// 在配置列表中按币种符号（忽略大小写）匹配。
  @visibleForTesting
  static MSXCurrencyConfig? matchCurrencyConfig(
      String currency, Iterable<MSXCurrencyConfig> configs) {
    final key = currency.trim().toLowerCase();
    if (key.isEmpty) return null;
    return configs.firstOrNullWhere(
        (item) => item.currency?.trim().toLowerCase() == key);
  }

  @override
  void onClose() {
    // 先让在途账单请求失效，避免页面销毁后回调再操作已释放的刷新控制器。
    _billRequestId++;
    _currencyResolveId++;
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
    final value = await _walletRepository.getSpotCoinMarketConfig(
      currency,
      product: product.value,
    );
    tabTickerController = TabController(length: value.length, vsync: this);
    tickers.value = value;
    update();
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
