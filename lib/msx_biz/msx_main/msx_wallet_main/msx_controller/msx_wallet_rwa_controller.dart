import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_balance_poller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// RWA 现货和 RWA 合约共用状态。现货走 rwa/balances，合约走开通查询和余额列表。
enum MSXWalletRwaAccountType {
  spot,
  contract;

  /// GetX 分实例标记，避免两个 Tab 共用同一份搜索状态。
  String get tag => name;

  bool get showWithdraw => this == MSXWalletRwaAccountType.spot;

  /// 合约页对齐现有合约账户的交易入口。RWA 交易页未接入，点击不跳转。
  bool get showTrade => this == MSXWalletRwaAccountType.contract;
}

class MSXWalletRwaController extends GetxController {
  MSXWalletRwaController(this.type, {MSXWalletRepository? repository})
      : repository = repository ?? MSXWalletRepository();

  final MSXWalletRwaAccountType type;
  final MSXWalletRepository repository;

  /// 与其他资产页共用眼睛显隐。
  final RxBool isShowAsset = true.obs;

  /// 勾选后隐藏余额为 0 的资产行。查询失败没有资产行。
  final RxBool hideZeroBalance = false.obs;

  /// 搜索关键字。展开和收起由搜索框自己处理。
  final RxString searchKeyword = ''.obs;

  /// 折 U 估值。失败或清空时为 null。
  final RxnString totalUsdtAmount = RxnString();

  /// 折 BTC 估值。服务端没给时为 null，只影响头部。
  final RxnString totalBtcAmount = RxnString();

  /// 接口返回的资产，未做隐藏 0 和搜索。
  final RxList<MSXAsset> assets = <MSXAsset>[].obs;

  /// RWA 币种配置。和现货币种缓存分开，失败时清空。
  final RxList<MSXCurrencyConfig> currencies = <MSXCurrencyConfig>[].obs;

  final Rx<MSXNewFundingBalanceKind> balanceKind =
      MSXNewFundingBalanceKind.cleared.obs;

  /// 现货首次加载是否结束。结束前页面不显示「暂无数据」，避免进入时先闪空态。
  final RxBool hasLoaded = false.obs;

  /// 进行中的现货请求。页面创建、生命周期回调和下拉会连续触发刷新，
  /// 进行中时复用同一次请求，下拉刷新也会等它真正结束。
  Future<void>? _spotLoading;

  /// 合约页状态。现货实例不使用。
  final Rx<MSXRwaContractViewKind> contractKind =
      MSXRwaContractViewKind.cleared.obs;

  /// 合约余额原列表，未做隐藏 0 和搜索。
  final RxList<MSXRwaContractBalance> contractBalances =
      <MSXRwaContractBalance>[].obs;

  /// 合约币种 logo，键是小写币种。来自现货币种配置，没有时页面用默认图标。
  final RxMap<String, String> contractLogos = <String, String>{}.obs;

  int _balanceRequestId = 0;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;

  /// 合约页可见期间的低频轮询。现货实例不创建。
  /// Timer 随页面可见性启停，Controller 关闭时兜底释放。
  MSXWalletBalancePoller? _contractPoller;

  /// 手动加载（进页、下拉、登录后加载）进行中的计数。进行中时静默轮询跳过，
  /// 避免静默结果和手动结果交错覆盖。
  int _contractLoadingCount = 0;

  /// 进行中的合约加载。进页时 Controller 创建、Tab 回调和生命周期会连续触发加载，
  /// 进行中时复用同一次请求，避免重复查询开通状态；下拉刷新用 force 重新发起。
  Future<void>? _contractLoading;

  /// 页面是否希望轮询（当前 Tab 可见且位于最上层）。真正的 Timer 还要求合约已开通并加载成功。
  bool _contractPollingWanted = false;
  Duration? _contractPollInterval;

  /// 轮询是否在运行，供页面和测试确认启停。
  bool get isPollingContract => _contractPoller?.isActive ?? false;

  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    // 现货和合约各自刷新自己的余额，退出登录时丢掉上一用户数据。
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 登录后在途请求可能属于上一个用户，合约强制重新加载。
        loadBalance(force: true);
      } else if (type == MSXWalletRwaAccountType.spot) {
        clearBalance();
      } else {
        clearContract();
      }
    });
    if (!MSXUserInfoManager().isLogin()) {
      if (type == MSXWalletRwaAccountType.spot) {
        clearBalance();
      } else {
        clearContract();
      }
      return;
    }
    loadBalance();
  }

  @override
  void onClose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    _contractPollingWanted = false;
    _contractPoller?.dispose();
    _contractPoller = null;
    super.onClose();
  }

  /// 合约页可见时登记轮询意图，重复调用不会建出第二个 Timer。现货实例不轮询。
  /// 只有合约已开通且加载成功时才真正创建 Timer；未开通、失败、未登录或已清空时不轮询，
  /// 之后加载成功会自动启动，不需要页面重新调用。
  void startContractPolling({Duration? interval}) {
    if (type != MSXWalletRwaAccountType.contract || isClosed) {
      return;
    }
    _contractPollingWanted = true;
    _contractPollInterval = interval ?? _contractPollInterval;
    _syncContractPolling();
  }

  /// 合约页离开、被弹窗盖住或页面销毁时停止轮询，并撤销轮询意图。
  void stopContractPolling() {
    _contractPollingWanted = false;
    _contractPoller?.stop();
  }

  /// 按「页面是否需要轮询」和「合约是否已加载成功」同步 Timer 启停。
  /// 每次加载结束和清空后调用，保证状态变化后轮询跟随。
  void _syncContractPolling() {
    final shouldPoll = _contractPollingWanted &&
        !isClosed &&
        type == MSXWalletRwaAccountType.contract &&
        contractKind.value == MSXRwaContractViewKind.success;
    if (!shouldPoll) {
      _contractPoller?.stop();
      return;
    }
    _contractPoller ??= MSXWalletBalancePoller(
      onTick: refreshContractSilently,
      interval: _contractPollInterval ?? MSXWalletBalancePoller.defaultInterval,
      debugName: 'rwaContract',
    );
    _contractPoller!.start();
  }

  /// 静默刷新合约余额，只在已有成功数据时执行。
  /// 与 [loadBalance] 的区别：
  /// - 不重新查开通状态，未开通、失败和已清空状态不轮询；
  /// - 失败时保留旧数据，不改 [contractKind]，页面不会闪成 --；
  /// - 只读取请求序号不递增，不会作废进行中的下拉刷新；
  ///   下拉刷新、清空或登录变化之后到达的静默结果会被丢弃。
  Future<void> refreshContractSilently() async {
    if (type != MSXWalletRwaAccountType.contract ||
        contractKind.value != MSXRwaContractViewKind.success ||
        _contractLoadingCount > 0) {
      return;
    }
    if (!MSXUserInfoManager().isLogin()) {
      clearContract();
      return;
    }
    final requestId = _balanceRequestId;
    try {
      final balances = await repository.getRwaContractBalances();
      if (isClosed || requestId != _balanceRequestId) {
        return;
      }
      if (!MSXUserInfoManager().isLogin()) {
        clearContract();
        return;
      }
      if (balances == null) {
        debugPrint('MSXWalletRwaController silent refresh returned empty data');
        return;
      }
      // 币种集合变化才重新补 logo，避免每轮都逐币请求币种配置。
      final coinsChanged = !_sameCoinSet(contractBalances, balances);
      contractBalances.assignAll(balances);
      if (coinsChanged) {
        unawaited(_loadContractLogos(balances, requestId));
      }
    } catch (error, stackTrace) {
      debugPrint(
        'MSXWalletRwaController silent refresh failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  /// 两份余额的币种集合是否一致，忽略顺序和大小写。
  bool _sameCoinSet(
    List<MSXRwaContractBalance> a,
    List<MSXRwaContractBalance> b,
  ) {
    final left = a.map((e) => e.coin.toLowerCase()).toSet();
    final right = b.map((e) => e.coin.toLowerCase()).toSet();
    return left.length == right.length && left.containsAll(right);
  }

  /// 读取资产金额显隐，供 Tab 切换时同步。
  void gettingStatus() {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      isShowAsset.value = value ?? true;
    });
  }

  /// 切换金额显隐并写回现有偏好。
  void changeAssetStatus() {
    final next = !isShowAsset.value;
    isShowAsset.value = next;
    MSXWalletPrefs.setAssetIsEyes(next);
  }

  void toggleHideZero() {
    hideZeroBalance.value = !hideZeroBalance.value;
  }

  void updateSearch(String value) {
    searchKeyword.value = value;
  }

  /// 清除按钮收起搜索框时同步清空关键字。
  void clearSearch(String value) {
    searchKeyword.value = value;
  }

  /// 退出登录或未登录时丢掉上一用户余额和币种配置，不用配置币冒充 0。
  /// 进行中的请求作废，登录后可立即重新请求；页面直接按已清空展示。
  void clearBalance() {
    _balanceRequestId++;
    _spotLoading = null;
    totalUsdtAmount.value = null;
    totalBtcAmount.value = null;
    assets.clear();
    currencies.clear();
    balanceKind.value = MSXNewFundingBalanceKind.cleared;
    hasLoaded.value = true;
  }

  /// 余额成功后才合并配置。失败或清空时返回空列表，页面保持原有空态。
  List<MSXRwaSpotAssetRow> get visibleAssets {
    if (balanceKind.value != MSXNewFundingBalanceKind.success) {
      return const <MSXRwaSpotAssetRow>[];
    }
    return MSXRwaSpotBalanceDisplay.visibleAssets(
      assets: assets.toList(),
      currencies: currencies.toList(),
      hideZeroBalance: hideZeroBalance.value,
      searchKeyword: searchKeyword.value,
    );
  }

  /// 现货拉余额和币种配置。合约先查是否开通，已开通再拉余额列表。
  /// 合约进行中时默认复用同一次加载；[force] 为 true 时作废进行中的请求并重新发起，
  /// 用于下拉刷新和登录状态变化。
  Future<void> loadBalance({bool force = false}) async {
    return await MSXSentryHomePerformance.observePageData(
        'assets_rwa_spot', () => _sentryLoadBalance(force: force),
        pages: {'/main/assets'});
  }

  Future<void> _sentryLoadBalance({bool force = false}) async {
    if (type != MSXWalletRwaAccountType.spot) {
      await _requestContract(force: force);
      return;
    }
    if (!MSXUserInfoManager().isLogin()) {
      clearBalance();
      return;
    }
    final inFlight = _spotLoading;
    if (inFlight != null) {
      return inFlight;
    }
    // 先登记再发请求，即使仓库同步抛错，finally 也能正确清掉登记。
    final done = Completer<void>();
    _spotLoading = done.future;
    final requestId = ++_balanceRequestId;
    // 余额和配置并发请求，都结束后一次性提交。刷新期间保留上一份数据，
    // 列表不会因为配置先清空或晚到而闪一下空态。切换用户由 clearBalance 清掉旧配置。
    final currenciesFuture = _loadCurrencies();
    try {
      final balances = await repository.getRwaSpotBalances();
      final configs = await currenciesFuture;
      if (isClosed || requestId != _balanceRequestId) {
        return;
      }
      if (!MSXUserInfoManager().isLogin()) {
        clearBalance();
        return;
      }
      // 折 U 缺失算失败。没有资产时列表为空，不把失败显示成 0。
      if (balances == null) {
        _markBalanceFailed();
        return;
      }
      totalUsdtAmount.value = balances.totalUsdtAmount;
      totalBtcAmount.value = balances.totalBtcAmount;
      assets.assignAll(
        (balances.assets ?? const <MSXAsset?>[]).whereType<MSXAsset>(),
      );
      // 配置失败只清 logo 和占位，不改余额状态。
      currencies.assignAll(configs ?? const <MSXCurrencyConfig>[]);
      balanceKind.value = MSXNewFundingBalanceKind.success;
    } catch (error, stackTrace) {
      if (isClosed || requestId != _balanceRequestId) {
        return;
      }
      _markBalanceFailed();
      debugPrint(
        'MSXWalletRwaController loadBalance failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      // 只收口仍对应当前刷新的请求。已被 clearBalance 作废的请求不改加载状态，
      // 但仍结束自己的 Future，避免等待它的下拉刷新一直不收起。
      if (!isClosed && requestId == _balanceRequestId) {
        _spotLoading = null;
        hasLoaded.value = true;
      }
      done.complete();
    }
  }

  /// 下拉刷新：等本次余额请求结束，返回是否成功，由页面决定刷新头显示完成还是失败。
  /// 未登录按清空处理，不算失败。
  Future<bool> refreshBalance() async {
    await loadBalance(force: true);
    if (type == MSXWalletRwaAccountType.spot) {
      return balanceKind.value != MSXNewFundingBalanceKind.failed;
    }
    return contractKind.value != MSXRwaContractViewKind.failed;
  }

  /// RWA 币种配置。失败返回 null，由调用方清掉 logo 和占位。
  Future<List<MSXCurrencyConfig>?> _loadCurrencies() async {
    try {
      return await repository.getRwaCurrencies();
    } catch (error, stackTrace) {
      debugPrint(
        'MSXWalletRwaController load currencies failed: ${error.runtimeType}\n$stackTrace',
      );
      return null;
    }
  }

  /// 未登录时丢掉合约余额，不用上一用户的开通状态。
  void clearContract() {
    _balanceRequestId++;
    // 进行中的加载已作废，清掉登记，下次加载重新发起而不是复用旧请求。
    _contractLoading = null;
    contractBalances.clear();
    contractLogos.clear();
    contractKind.value = MSXRwaContractViewKind.cleared;
    _syncContractPolling();
  }

  /// 合约加载入口。进页时 Controller 创建、Tab 切换回调和页面生命周期会在几百毫秒内
  /// 连续触发加载，进行中且未 [force] 时复用同一次请求，只查一次开通状态。
  Future<void> _requestContract({required bool force}) {
    final inFlight = _contractLoading;
    if (!force && inFlight != null) {
      return inFlight;
    }
    final future = _loadContract();
    _contractLoading = future;
    // _loadContract 内部已捕获异常，这里只负责收口登记；被新请求取代时不清掉新的登记。
    future.whenComplete(() {
      if (identical(_contractLoading, future)) {
        _contractLoading = null;
      }
    });
    return future;
  }

  /// 先确认账户已开通。未开通不请求余额，查询失败不用 0 代替。
  Future<void> _loadContract() async {
    return await MSXSentryHomePerformance.observePageData(
        'assets_rwa_futures', () => _sentryLoadContract(),
        pages: {'/main/assets'});
  }

  Future<void> _sentryLoadContract() async {
    if (!MSXUserInfoManager().isLogin()) {
      clearContract();
      return;
    }
    final requestId = ++_balanceRequestId;
    _contractLoadingCount++;
    try {
      final account = await repository.getRwaContractAccountInfo();
      if (isClosed || requestId != _balanceRequestId) {
        return;
      }
      if (!MSXUserInfoManager().isLogin()) {
        clearContract();
        return;
      }
      if (account == null || !account.open) {
        contractBalances.clear();
        contractKind.value = MSXRwaContractViewKind.notOpened;
        return;
      }
      final balances = await repository.getRwaContractBalances();
      if (isClosed || requestId != _balanceRequestId) {
        return;
      }
      if (!MSXUserInfoManager().isLogin()) {
        clearContract();
        return;
      }
      if (balances == null) {
        _markContractFailed();
        return;
      }
      contractBalances.assignAll(balances);
      contractKind.value = MSXRwaContractViewKind.success;
      unawaited(_loadContractLogos(balances, requestId));
    } catch (error, stackTrace) {
      if (isClosed || requestId != _balanceRequestId) {
        return;
      }
      _markContractFailed();
      debugPrint(
        'MSXWalletRwaController loadContract failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      // 无论成功、失败还是被作废，都要释放手动加载的占用，否则静默轮询会被永久跳过。
      _contractLoadingCount--;
      // 加载结束后按最新状态同步轮询：已开通且成功才运行，未开通、失败不轮询。
      _syncContractPolling();
    }
  }

  List<MSXRwaContractBalance> get visibleContractBalances {
    return MSXRwaContractBalanceDisplay.visibleBalances(
      kind: contractKind.value,
      balances: contractBalances.toList(),
      hideZeroBalance: hideZeroBalance.value,
      searchKeyword: searchKeyword.value,
    );
  }

  void _markContractFailed() {
    contractBalances.clear();
    contractLogos.clear();
    contractKind.value = MSXRwaContractViewKind.failed;
  }

  /// 用现货币种配置补 logo。配置没有或请求失败时留空，页面显示默认币图标。
  Future<void> _loadContractLogos(
    List<MSXRwaContractBalance> balances,
    int requestId,
  ) async {
    final logos = <String, String>{};
    for (final balance in balances) {
      try {
        final config = await MSXCurrencyConfigRepository()
            .getCurrencyConfigSync(currency: balance.coin);
        final logo = config?.logo?.trim() ?? '';
        if (logo.isNotEmpty) {
          logos[balance.coin.toLowerCase()] = logo;
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXWalletRwaController loadContractLogo failed: ${error.runtimeType}\n$stackTrace',
        );
      }
    }
    if (isClosed || requestId != _balanceRequestId) {
      return;
    }
    contractLogos.assignAll(logos);
  }

  void _markBalanceFailed() {
    totalUsdtAmount.value = null;
    totalBtcAmount.value = null;
    assets.clear();
    currencies.clear();
    balanceKind.value = MSXNewFundingBalanceKind.failed;
  }
}
