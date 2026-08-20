import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/webview/dapp_webview_page.dart';
import 'package:msx/msx_web3_wallet/webview/js_bridge/dapp_bridge_impl.dart'
    hide SolMethodName;
import 'package:msx/msx_web3_wallet/webview/js_bridge/ethereum_bridge.js.dart';
import 'package:msx/msx_web3_wallet/webview/js_bridge/jc_bridge_impl.dart';
import 'package:msx/msx_web3_wallet/webview/js_bridge/tron_dapp_bridge_impl.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/state_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:wallet_core/onchain/solana/onchain_solana.dart';

import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_dapp_banner_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_dapp_has_collect_model.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_dapp_type_select.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_limited_list.dart';
import 'package:msx/msx_web3_wallet/webview/js_bridge/solana_dapp_bridge_impl.dart';

part 'dapp_inject.dart';

part 'dapp_navigate.dart';

class DappController extends MSXBaseController with _DappInject, _DappNavigate {
  DappController() {}

  @override
  InAppWebViewController? webViewController;

  bool get isWebViewOpened => webViewController != null;

  Rx<DappModel?> dAppData = Rx(null);

  Rx<int> loadProgress = 0.obs;
  Rx<int> refreshWebViewNav = 0.obs;

  /// 即将加载的uri， 也可能不加载(黑名单)
  Rx<WebUri?> preProcessUri = Rx(null);

  /// 当前加载的uri，
  Rx<WebUri?> currentProcessUri = Rx(null);
  Rx<WebUri?> currentVisibleUri = Rx(null);
  Rx<WebResourceError?> currentProcessUriRespError = Rx(null);
  final RxList<DappModel> dappListInfo = <DappModel>[].obs;

  final RxList<MSXDappTypeSelect> dappSelectList = <MSXDappTypeSelect>[].obs;

  final Rx<MSXLoadState> loadState = MSXLoadState.loading.obs;
  final Rx<MSXLoadState> recommendLoadState = MSXLoadState.loading.obs;
  RefreshController refreshController = RefreshController();
  RefreshController levelOneRefreshController = RefreshController();

  final Rx<DappTypeModelData?> selectDappType = Rx<DappTypeModelData?>(null);

  final RxList<DappTypleListModel> dappTypeList = <DappTypleListModel>[].obs;

  final RxBool isTypeEmpty = false.obs;
  final RxBool isTypeError = false.obs;

  final RxBool is60DayEmpty = false.obs;

  final RxList<String> images = <String>[].obs;

  //////////////////////////////////////////////////////---新逻辑---//////////////////////////////////////////////////////////////
  ///新

  final RefreshController levelOneRefreshControllerNew = RefreshController();

  //推荐有数据的列表
  final List<RefreshController> recommendListRefreshController = [];

  final List<RefreshController> listRefreshController = [];

  final RxList<DappTypeModelData> dappTabListNew =
      <DappTypeModelData>[].obs; //tab的数据源

  RxInt currentTabIndex = 0.obs;

  final RxList<DappTypleListModel> dappListNew =
      <DappTypleListModel>[].obs; //tab对应的列表（接口返回的数据）
  final RxList<MSXDappHasCollectModel> dappListHasCollect =
      <MSXDappHasCollectModel>[].obs; //推荐位带收藏功能的列表（需要显示的）

  final RxBool isTypeEmptyNew = false.obs; //是否显示空
  final RxBool isTypeErrorNew = false.obs; //是否接口报错

  final RxList<Web3Banner> dappBannerList = <Web3Banner>[].obs;

  final RxInt mainTabIndex = 0.obs;
  final RxInt mySubTabIndex = 0.obs;

  final RxList<DappTypleListModel> dappHotListNew =
      <DappTypleListModel>[].obs; //热门的接口数据
  final RxList<MSXDappHasCollectModel> dappHotListHasCollect =
      <MSXDappHasCollectModel>[].obs; //热门的显示数据

  final RxList<String> myTabList = <String>[].obs; //我的tab下面的
  final RxList<DappTypleListModel> recentDapps =
      <DappTypleListModel>[].obs; //我的最近使用
  final RxList<MSXDappHasCollectModel> collectDapps =
      <MSXDappHasCollectModel>[].obs; //我的收藏的

  // final RefreshController dappRefreshController = RefreshController();
  final RefreshController hotRefreshController = RefreshController();
  final RefreshController hotEmptyRefreshController = RefreshController();

  //用于热门
  int _lastRequestItemCount = 0;
  final RxBool _isRequestActive = false.obs; // 请求锁
  final RxBool loading = false.obs;
  final RxBool hotHasMore = true.obs;
  final RxInt hotLastId = 0.obs;
  RxBool isHotPullRefresh = false.obs;
  final Rx<MSXLoadState2> hotLoadState = MSXLoadState2.loading.obs;

  // 本次是否隐藏AppBar上的链图标，页面离开后还原为false
  RxBool currentProcessHideAppBarChainIcon = false.obs;

  // 初始化我的页面数据
  Future<void> initMyTabData() async {
    await loadRecentDapps();
    await loadCollectDapps();
  }

  Future<void> loadRecentDapps() async {
    // 加载最近使用的DApp
    await _getLocalList();
  }

  //加载所有搜藏
  Future<void> loadCollectDapps() async {
    collectDapps.value = await MSXWeb3AccountService.ins.getConnectDappModel();
  }

  //取消收藏
  Future<bool> unCollectDapp(MSXDappHasCollectModel model) async {
    var deleteResult = await MSXWeb3AccountService.ins.deleteCollectData(model);

    if (deleteResult) {
      for (var item in dappListHasCollect) {
        if (item.id == model.id) {
          item.hasCollect.value = false;
        }
      }
    }
    return deleteResult;
  }

  //收藏
  Future<bool> collectDapp(MSXDappHasCollectModel model) async {
    return await MSXWeb3AccountService.ins.saveConnectDappModel(model);
  }

  ///入库
  Future saveDappDBNew(BuildContext context,
      {required DappTypleListModel model, bool needResetView = true}) async {
    var curModel = model;
    var result = await MSXWeb3AccountService.ins.getLast60DayInventDappModel();
    String jsonString = "";
    if (result != null && result.length > 0) {
      var i = -1;
      i = result.indexWhere((item) => item.id == curModel.id);
      if (i > -1) {
        result.remove(i);
      }
      result.add(curModel);
      jsonString = result.toJsonString();
    } else {
      MSXLimitedList<DappTypleListModel> mList = MSXLimitedList();
      mList.add(curModel);
      jsonString = mList.toJsonString();
    }

    MSXWeb3AccountService.ins.saveLast60DayInventDappModel(jsonString);

    MSXWeb3AccountService.ins.set60Time(DateTime.now().millisecondsSinceEpoch);

    if (needResetView) {
      await _getLocalList();
    }
  }

  ///初始化加载最近tab
  void _addRecentTab(BuildContext context) {
    listRefreshController.clear();

    listRefreshController.add(RefreshController());
  }

  //获取热门的列表
  Future getHotListData({
    bool showLoading = false,
    int? lastId,
    bool isLoadMore = false,
    bool isRefresh = false,
  }) async {
    try {
      if (_isRequestActive.value || (isLoadMore && !hotHasMore.value)) return;
      _isRequestActive.value = true;

      if (showLoading) {
        MSXLoading.show();
        loading.value = true;
      } else if (isLoadMore) {
        loading.value = true;
      } else if (isRefresh) {
        hotLastId.value = 0;
      }

      hotLoadState.value = showLoading
          ? MSXLoadState2.loading
          : isRefresh
              ? MSXLoadState2.refresh
              : MSXLoadState2.loadingMore;

      var params = {"latestId": hotLastId.value};
      var result = await MSXWeb3WalletRepository().getDAppHotList(params);

      _lastRequestItemCount = (result.isNotEmpty) ? result.length : 0;

      if (!isLoadMore) {
        dappHotListNew.value = result;
      } else {
        dappHotListNew.addAll(result);
      }
      if (dappHotListNew.isNotEmpty) {
        hotLastId.value = dappHotListNew.last.id ?? 0;
      }

      await setHasCollectListItem(dappHotListNew,
          viewList: dappHotListHasCollect);

      hotHasMore.value = _lastRequestItemCount > 0; // 只要本次有数据就认为还有更多
      _updateLoadState();
    } catch (e) {
      if (showLoading) {
        hotLoadState.value = MSXLoadState2.error;
      } else if (isRefresh) {
        hotLoadState.value = MSXLoadState2.error;
      } else if (isLoadMore) {
        hotLoadState.value = MSXLoadState2.loadFail;
      } else {
        hotLoadState.value = MSXLoadState2.error;
      }
    } finally {
      _isRequestActive.value = false;
      loading.value = false;
      isHotPullRefresh.value = false;
      if (showLoading) {
        MSXLoading.dismiss();
      }
      if (isRefresh) {
        hotRefreshController.refreshCompleted();
        hotEmptyRefreshController.refreshCompleted();
      }
    }
  }

  bool get _shouldStopLoading {
    return _lastRequestItemCount == 0 && dappHotListNew.isNotEmpty;
  }

  void _updateLoadState() {
    if (dappHotListNew.isEmpty) {
      hotLoadState.value =
          hotHasMore.value ? MSXLoadState2.loading : MSXLoadState2.empty;
    } else if (_shouldStopLoading) {
      hotHasMore.value = false;
      hotLoadState.value = MSXLoadState2.success;
    } else {
      hotLoadState.value = MSXLoadState2.success;
    }
  }

  ///获取所有tab,包括数据库和接口，值返回接口的数据
  Future<List<DappTypeModelData>> getAllTabData(BuildContext context,
      {bool needLoading = false}) async {
    try {
      if (needLoading) {
        MSXLoading.show();
      }

      //获取banner
      try {
        await getBannerList();
      } catch (e) {}

      var result = await MSXWeb3WalletRepository().getDAppRecommendType();
      isTypeEmptyNew.value = false;
      isTypeErrorNew.value = false;

      if (result.isEmpty) {
        isTypeEmptyNew.value = true;
        isTypeErrorNew.value = false;
        return [];
      } else {
        isTypeEmptyNew.value = false;
        isTypeErrorNew.value = false;

        for (var item in result) {
          dappTabListNew.add(item);
          listRefreshController.add(RefreshController());
          recommendListRefreshController.add(RefreshController());
        }
        return result;
      }
    } catch (e) {
      if (needLoading) {
        MSXLoading.dismiss();
      }
      isTypeEmptyNew.value = false;
      isTypeErrorNew.value = true;
      return [];
    } finally {
      levelOneRefreshControllerNew.refreshCompleted();
    }
  }

  ///取库
  Future _getLocalList({bool isPullRefresh = false}) async {
    try {
      is60DayEmpty.value = true;

      var result = await MSXWeb3AccountService.ins.getLast60DayInventDappModel();

      if (result != null && result.length > 0) {
        recentDapps.clear();
        result.forEachIndexed((index, item) {
          recentDapps.add(DappTypleListModel(
              id: item.id,
              chainId: item.chainId,
              name: item.name,
              url: item.url,
              logo: item.logo,
              intro: item.intro));
        });
        loadState.value = MSXLoadState.success;
      } else {
        loadState.value = MSXLoadState.empty;
      }
    } catch (e) {
    } finally {
      if (isPullRefresh) {}
    }
  }

  ///初始化拿数据
  Future<void> getEachListItem(BuildContext context,
      {required int selectTabIndex,
      required List<DappTypeModelData> netResponse, //这个是tab的集合
      bool needLoading = false,
      bool isPullRefresh = false}) async {
    try {
      if (needLoading) {
        MSXLoading.show();
      }
      await _getNetList(selectTabIndex, netResponse[selectTabIndex],
          needLoading: needLoading, isPullRefresh: isPullRefresh);
    } catch (e) {
    } finally {
      if (isPullRefresh) {
        listRefreshController[selectTabIndex].refreshCompleted();
        recommendListRefreshController[selectTabIndex].refreshCompleted();
      }
      if (needLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  ///获取接口的列表
  Future _getNetList(
    int tabIndex,
    DappTypeModelData? model, {
    bool isPullRefresh = false,
    bool needLoading = false,
    num? lastId,
  }) async {
    try {
      is60DayEmpty.value = false;
      if (needLoading) {
        MSXLoading.show();
      }
      recommendLoadState.value = MSXLoadState.loading;
      dappListNew.clear();
      if (model == null) {
        return [];
      }
      var params = {"tagValue": model.value, "latestId": lastId ?? 0};
      var result =
          await MSXWeb3WalletRepository().getDAppRecommendTypeList(params);
      dappListNew.addAll(result);

      //设置新数据源
      await setHasCollectListItem(dappListNew, viewList: dappListHasCollect);

      if (dappListNew.isEmpty) {
        recommendLoadState.value = MSXLoadState.empty;
      } else {
        recommendLoadState.value = MSXLoadState.success;
      }
    } catch (e) {
      recommendLoadState.value = MSXLoadState.error;
    } finally {
      if (isPullRefresh) {
        listRefreshController[tabIndex].refreshCompleted();
        recommendListRefreshController[tabIndex].refreshCompleted();
      }
      if (needLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  Future getBannerList() async {
    var result = await MSXWeb3WalletRepository().getDAppBannerList();
    var bannerList = <Web3Banner>[];
    for (var item in result) {
      if (item.endTime != null &&
          item.endTime! >= DateTime.now().millisecondsSinceEpoch) {
        bannerList.add(item);
      }
    }

    dappBannerList.value = bannerList;
  }

  ///设置带收藏功能的数据源 viewList要显示的数据源
  Future setHasCollectListItem(List<DappTypleListModel> list,
      {required List<MSXDappHasCollectModel> viewList}) async {
    await loadCollectDapps();
    viewList.clear();
    for (var item in list) {
      var model = MSXDappHasCollectModel(
          id: item.id,
          chainId: item.chainId,
          name: item.name,
          url: item.url,
          logo: item.logo,
          intro: item.intro,
          hasCollect: false);
      viewList.add(model);
    }

    if (collectDapps.isNotEmpty) {
      for (var i in collectDapps) {
        for (var j in viewList) {
          if (i.id == j.id) {
            j.hasCollect.value = true;
          }
        }
      }
    }
  }

//////////////////////////////////////////////////////---新逻辑---//////////////////////////////////////////////////////////////

  @override
  onInit() {
    super.onInit();
    compareTimesToClear();
    fetchDappInfo(needShowLoading: false);
  }

  Future<void> onRefreshDAppData() async {
    await fetchDappInfo();
  }

  Future<String?> getCurrentUrl() async {
    return webViewController?.getUrl().then((webUri) => webUri?.toString());
  }

  void typeClickEvent(BuildContext context, int selectIndex) {
    if (selectIndex < 0 || selectIndex >= dappSelectList.length) return;
    dappSelectList.forEach((item) => item.isSelect.value = false);
    dappSelectList[selectIndex].isSelect.value = true;
    selectDappType.value = dappSelectList[selectIndex].dappModel;

    if (selectIndex > 0) {
      getRecommendTypeList(dappSelectList[selectIndex].dappModel,
          needLoading: true);
    } else {
      getRecentModel(context);
    }
  }

  Future compareTimesToClear() async {
    var result = await MSXWeb3AccountService.ins.get60Time();
    if (result == 0) {
      return;
    }
    if (MSXCommonUtils.isTimeDifferenceExceededDays(
        result, DateTime.now().millisecondsSinceEpoch)) {
      MSXWeb3AccountService.ins.remove60DaySelectDappModel();
    }
  }

  //入库
  Future saveDappDB({required DappTypleListModel model}) async {
    var curModel = model;
    var result = await MSXWeb3AccountService.ins.getLast60DayInventDappModel();
    String jsonString = "";
    if (result != null && result.length > 0) {
      var i = -1;
      i = result.indexWhere((item) => item.id == curModel.id);
      if (i > -1) {
        result.remove(i);
      }
      result.add(curModel);
      jsonString = result.toJsonString();
    } else {
      MSXLimitedList<DappTypleListModel> mList = MSXLimitedList();
      mList.add(curModel);
      jsonString = mList.toJsonString();
    }

    MSXWeb3AccountService.ins.saveLast60DayInventDappModel(jsonString);

    MSXWeb3AccountService.ins.set60Time(DateTime.now().millisecondsSinceEpoch);
  }

  //取库
  Future getRecentModel(BuildContext context,
      {bool isPullRefresh = false}) async {
    try {
      is60DayEmpty.value = true;
      bool containsNegativeOne =
          dappSelectList.any((element) => element.dappModel.value == -1);
      if (!containsNegativeOne) {
        dappSelectList.add(MSXDappTypeSelect(
            dappModel:
                DappTypeModelData(name: context.l10n().recent_txt, value: -1),
            isSelect: false));
      }

      var result = await MSXWeb3AccountService.ins.getLast60DayInventDappModel();

      if (result != null && result.length > 0) {
        dappTypeList.clear();
        result.forEachIndexed((index, item) {
          dappTypeList.add(DappTypleListModel(
              id: item.id,
              chainId: item.chainId,
              name: item.name,
              url: item.url,
              logo: item.logo,
              intro: item.intro));
        });
        loadState.value = MSXLoadState.success;
      } else {
        loadState.value = MSXLoadState.empty;
      }
    } catch (e) {
    } finally {
      if (isPullRefresh) {
        refreshController.refreshCompleted();
      }
    }
  }

  Future<void> getRecommendTypeListInit(BuildContext context,
      {bool needLoading = false, bool isPullRefresh = false}) async {
    try {
      //先拿数据库
      await getRecentModel(context);
      //再拿接口
      var netResponse = await _getRecommendType(needLoading: needLoading);
      if (netResponse.isNotEmpty) {
        for (var item in netResponse) {
          if (item.value == 0) {
            selectDappType.value = item;
            dappSelectList
                .add(MSXDappTypeSelect(dappModel: item, isSelect: true));
          } else {
            dappSelectList
                .add(MSXDappTypeSelect(dappModel: item, isSelect: false));
          }
        }
        getRecommendTypeList(selectDappType.value);
      } else {
        if (dappSelectList.isNotEmpty) {
          dappSelectList.first.isSelect.value = true;
          await getRecentModel(context);
        }
      }
    } catch (e) {
    } finally {
      if (isPullRefresh) {
        levelOneRefreshController.refreshCompleted();
      }
      MSXLoading.dismiss();
    }
  }

  Future<List<DappTypeModelData>> _getRecommendType(
      {bool needLoading = false}) async {
    try {
      if (needLoading) {
        MSXLoading.show();
      }
      var result = await MSXWeb3WalletRepository().getDAppRecommendType();
      isTypeEmpty.value = result.isEmpty;
      isTypeError.value = false;

      if (dappSelectList.isEmpty) {
        isTypeEmpty.value = true;
        isTypeError.value = true;
        return [];
      } else {
        isTypeEmpty.value = false;
        isTypeError.value = false;
        return result;
      }
    } catch (e) {
      MSXLoading.dismiss();
      isTypeEmpty.value = true;
      isTypeError.value = true;
      refreshController.refreshFailed();
      return [];
    }
  }

  Future getRecommendTypeList(DappTypeModelData? model,
      {num? lastId, bool needLoading = false}) async {
    try {
      is60DayEmpty.value = false;
      if (needLoading) {
        MSXLoading.show();
      }
      loadState.value = MSXLoadState.loading;
      if (model == null) {
        return [];
      }
      dappTypeList.clear();
      var params = {"tagValue": model.value, "latestId": lastId ?? 0};
      var result =
          await MSXWeb3WalletRepository().getDAppRecommendTypeList(params);

      await setHasCollectListItem(result, viewList: dappListHasCollect);

      dappTypeList.addAll(result);
      refreshController.refreshCompleted();
      if (dappTypeList.isEmpty) {
        loadState.value = MSXLoadState.empty;
      } else {
        loadState.value = MSXLoadState.success;
      }
    } catch (e) {
      loadState.value = MSXLoadState.error;
      refreshController.refreshFailed();
    } finally {
      MSXLoading.dismiss();
    }
  }

  Future fetchDappInfo({bool needShowLoading = true}) async {
    if (needShowLoading) {
      MSXLoading.show();
    }
    try {
      var result = await MSXWeb3WalletRepository().getDappInfo();
      dappListInfo.clear();
      for (var item in result) {
        dappListInfo.add(DappModel(
          url: item.url ?? '',
          name: item.name,
          icon: item.logo,
        ));
      }
    } catch (e) {
    } finally {
      if (needShowLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  Future<String?> getCurrentTitle() async {
    Uri? initURi = Uri.tryParse(dAppData.value?.url ?? '');
    var curUri = await webViewController?.getUrl();
    String? title;

    /// 优先使用配置的title
    if (initURi?.host == curUri?.host) {
      title = dAppData.value?.name;
      if (title != null) return title;
    }
    return await webViewController?.getTitle();
  }

  bool isBadWebUrl() {
    var error = currentProcessUriRespError.value;
    if (error == null) return false;
    var type = error.type;
    if (Platform.isAndroid &&
        (type == WebResourceErrorType.BAD_URL ||
            type == WebResourceErrorType.CANNOT_CONNECT_TO_HOST ||
            type == WebResourceErrorType.FAILED_SSL_HANDSHAKE ||
            type == WebResourceErrorType.TIMEOUT ||
            type == WebResourceErrorType.FILE_NOT_FOUND ||
            type == WebResourceErrorType.HOST_LOOKUP ||
            type == WebResourceErrorType.TOO_MANY_REDIRECTS ||
            type == WebResourceErrorType.UNSUPPORTED_SCHEME ||
            type == WebResourceErrorType.UNSUPPORTED_AUTH_SCHEME ||
            type == WebResourceErrorType.IO)) {
      return true;
    }
    if (Platform.isIOS &&
        (type == WebResourceErrorType.BAD_URL || // -1000
            type == WebResourceErrorType.TIMEOUT || // -1001
            type == WebResourceErrorType.UNSUPPORTED_SCHEME || // -1002
            type == WebResourceErrorType.HOST_LOOKUP || // -1003
            type == WebResourceErrorType.CANNOT_CONNECT_TO_HOST || // -1004
            type == WebResourceErrorType.NETWORK_CONNECTION_LOST || // -1005
            type == WebResourceErrorType.TOO_MANY_REDIRECTS || // -1007
            type == WebResourceErrorType.RESOURCE_UNAVAILABLE || // -1008
            type == WebResourceErrorType.NOT_CONNECTED_TO_INTERNET || // -1009
            type ==
                WebResourceErrorType.USER_CANCELLED_AUTHENTICATION || //-1012
            type == WebResourceErrorType.SECURE_CONNECTION_FAILED //-1200
        )) {
      return true;
    }
    return false;
  }

  void loadUrl(WebUri? uri, {bool ignoreBlack = false}) {
    preProcessUri.value = uri;
    if (_allowWebUri(uri, ignoreBlack: ignoreBlack)) {
      currentProcessUri.value = uri;
      webViewController?.loadUrl(urlRequest: URLRequest(url: uri));
    }
  }

  /// uri是否允许访问
  bool _allowWebUri(WebUri? uri, {bool ignoreBlack = false}) {
    return true;
  }

  Future initJsBridge(BuildContext context, InAppWebViewController controller,
      {OnWebViewSetAppBar? onWebViewSetAppBar,
      OnWebViewSetSkeleton? onWebViewSetSkeleton}) async {
    _initDappBridge(context, controller);
    _initJcBridge(context, controller);
    await _initDynamicWalletInfoBridge(context, controller);
  }

  void initWebView(BuildContext context, InAppWebViewController controller,
      WebUri? uri) async {
    webViewController = controller;
    await initJsBridge(context, controller);
    loadUrl(uri);
  }

  void dispose() {
    disposeWebView();
    super.dispose();
  }

  void disposeWebView() {
    webViewController?.dispose(isKeepAlive: true);
    webViewController = null;
    preProcessUri.value = null;
    currentProcessUri.value = null;
    currentVisibleUri.value = null;
    currentProcessUriRespError.value = null;
    loadProgress.value = 0;
    currentProcessHideAppBarChainIcon.value = false;
  }

  /// 遮盖webview中显示的错误页面
  void overrideErrorUI() {
    webViewController?.evaluateJavascript(source: """
      function _overrideBody() {
        if (document.body == null || document.body.append == null) {
            setTimeout(_showErrorUI, 5);
            return;
        }

        function overrideFloatContainer() {
            let mask = document.createElement('div')
            mask.style.width = window.innerWidth + 'px'
            mask.style.height = window.innerHeight + 'px'
            mask.style.position = 'fixed'
            mask.style.left = '0'
            mask.style.top = '0'
            return mask;
        }

        document.body.append(overrideFloatContainer())
    }
    _overrideBody();      
      """);
  }
}
