import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_future_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/all_address_chain_asset_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_hide_asset_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_asset_chart_widget.dart';
import 'package:msx/msx_web3_wallet/msx_constant_enum/msx_date_enum.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_entity.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_chart_date_select_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_date_time_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';

class MSXWalletHomeTabWalletController extends MSXBaseController {
  //是否展示折线图
  final showChart = true;

  final walletAddress = "".obs; //钱包地址
  RxString uni = "USDT".obs;
  RxList<String> tabItemsTitle = <String>[].obs;
  RxList<String> settingList = <String>[].obs;
  // RxBool hideSmallAsset = false.obs;
  // RxBool hideDangerToken = false.obs;
  Rx<Web3NewHomeHideAssetEntity> hideAsset = Web3NewHomeHideAssetEntity().obs;
  RxBool hideAssetLoading = false.obs;
  Rx<WalletEntity?> walletEntity = Rx(null);
  RxString chainType = "".obs;
  RxBool isBackUps = false.obs;
  RxString chainImg = "".obs;
  RxInt selectChainId = 0.obs;
  Rx<ChainInfo?> selectChainInfo = Rx(null);
  final Rx<MSXLoadState> loadState = MSXLoadState.loading.obs;

  //去除所有网络的（去除自己夹的一个假的Chain）
  RxList<ChainInfo> chainInfoList = MSXChainService.ins.chainInfoList;

  final RxString walletName = "--".obs;

  final RxList<MSXChartDateSelectEntity> chartTimeList =
      <MSXChartDateSelectEntity>[].obs;

  RefreshController refreshController = RefreshController();

  final RxInt selectDateIndex = 0.obs;

  final RxString selectDataType = "d1".obs;
  RxList<Web3NewHomeDataAssets> newHomeTokenList =
      <Web3NewHomeDataAssets>[].obs;
  RxList<TokenModel> newTokenList = <TokenModel>[].obs; //用于发送那个逻辑
  RxList<WalletEntity> walletList = <WalletEntity>[].obs;
  RxString newTotalAsset = "".obs; //新的账户总额
  RxString newCurrentAccountAssets = "".obs; //新的当前的选的账户的资产
  RxMap<dynamic, dynamic> newEachWalletAssetMap =
      <dynamic, dynamic>{}.obs; //每个钱包的资产
  RxString newAmount = "".obs;
  RxString newRatePercent = "".obs;
  late CancelToken _cancelToken;

  RxList<MSXChartPoint> newSpots = <MSXChartPoint>[].obs;

  RxBool visBigAssetChartLine = false.obs;
  RxBool isConnectedDappPage = true.obs;


  @override
  void onInit() {
    super.onInit();
    _cancelToken = CancelToken();
  }

  void setChartListData(BuildContext context) {
    chartTimeList.clear();
    chartTimeList.add(MSXChartDateSelectEntity(
        dateType: MSXDateType.oneDay,
        dateTxt: context.l10n().one_day,
        isSelect: true));
    chartTimeList.add(MSXChartDateSelectEntity(
        dateType: MSXDateType.oneWeek,
        dateTxt: context.l10n().one_week,
        isSelect: false));
    chartTimeList.add(MSXChartDateSelectEntity(
        dateType: MSXDateType.oneMonth,
        dateTxt: context.l10n().one_month,
        isSelect: false));
    chartTimeList.add(MSXChartDateSelectEntity(
        dateType: MSXDateType.threeMoth,
        dateTxt: context.l10n().three_month,
        isSelect: false));
    chartTimeList.add(MSXChartDateSelectEntity(
        dateType: MSXDateType.oneYear,
        dateTxt: context.l10n().one_year,
        isSelect: false));
  }

  void getInitData(BuildContext context, {bool needShowLoading = false}) async {
    // MSXLoading.show();
    try {
      // await getNewAllChainList(context);

      getWalletName(context);
      await getChainList(context, needShowLoading: needShowLoading);
      await getWalletInfo();
      await getAllChainList(needShowLoading: needShowLoading);
      refreshController.refreshCompleted();
    } catch (e) {
      refreshController.refreshFailed();
    } finally {
      // MSXLoading.dismiss();
    }
  }

  void getWalletName(BuildContext context) async {
    if (MSXWeb3AccountService.ins.selectWallet != null) {
      walletName.value =
          MSXWeb3AccountService.ins.selectWallet?.displayName(context) ?? "--";
    } else {
      var result = await MSXWeb3AccountService.ins.getWallet();
      walletName.value = result.displayName(context);
    }
  }

  Future fixChainInfoList() async {
    var wallet = await MSXWeb3AccountService.ins.getWallet();
    List<ChainInfo> list = List.from(MSXChainService.ins.allChainInfo);
    List<ChainInfo> unAddChainInfoList = [];
    if (wallet.source == "importByPriKey") {
      list.removeWhere((e) => e.isEvm && wallet.address.isEmpty);
      list.removeWhere((e) => e.isSol && wallet.solAddress.isEmpty);
      list.removeWhere((e) => e.isTron && wallet.tronAddress.isEmpty);
    } else {
      if (wallet.solAddress.isEmpty && wallet.tronAddress.isEmpty) {
        for (var chain in MSXChainService.ins.allChainInfo) {
          if (chain.isSol || chain.isTron) {
            list.removeWhere((e) => e.chainId == chain.chainId);
            unAddChainInfoList.add(chain);
          }
        }
      }
    }
    MSXChainService.ins.chainInfoList.value = list;
    MSXChainService.ins.unAddChainInfoList.value = unAddChainInfoList;
    if (!list.contains(selectChainInfo.value)) {
      changeDiffChain(list.first.chainId);
    }
  }

  Future getChainList(BuildContext context,
      {bool needShowLoading = true}) async {
    //性能优化，没有数据时才去请求
    if (MSXChainService().chainInfoList.isNotEmpty) {
      return;
    }
    if (needShowLoading) {
      MSXLoading.show();
    }
    try {
      var list = await MSXWeb3WalletRepository().getChainList();
      MSXChainService.ins.updateChainsByChainData(list);
      await fixChainInfoList();

      //新的全链
      // await getNewAllChainList(context);
    } catch (e) {
      if (e is DioException) {
        if (e.type == DioExceptionType.badResponse ||
            e.type == DioExceptionType.connectionError) {
          XCMToast.error(context.l10n().network_error_and_retry);
        }
      }
    } finally {
      if (needShowLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  void getChainId() async {
    var chain = MSXWeb3AccountService.ins.getCurrentChain();
    selectChainInfo.value = chain;
    selectChainId.value = chain.chainId;
    chainImg.value = chain.icon;
    // uni.value = chain.symbol;
  }

  //切链
  Future changeDiffChain(int chainId) async {
    newTokenList.clear();
    newCurrentAccountAssets.value = "--";
    newAmount.value = "--";
    newRatePercent.value = "--";
    MSXWeb3AccountService.ins.setSelectChainId(chainId.toString());
    await getWalletInfo();
    fetchChainList();
  }

  ///新首页数据接口 类型(d1 - 一天, w1 - 一周, m1 - 一月, m3 - 三月, y1 - 一年), 默认: d1
  Future getHomeData(String dataType, {bool needLoading = false}) async {
    if (needLoading) {
      MSXLoading.show();
    }
    try {
      if (!_cancelToken.isCancelled) {
        _cancelToken.cancel();
      }
      _cancelToken = CancelToken(); // 创建新的CancelToken
      // spots.clear();
      newSpots.clear();
      newHomeTokenList.clear();
      loadState.value = MSXLoadState.loading;

      var homeData = await MSXWeb3WalletRepository()
          .getNewHomepageData(
            type: dataType,
            endTime: MSXTimeUtils.getCurrentMinuteStartTimestamp(),
            address: walletAddress.value,
            chainId: selectChainId.toString(),
            cancelToken: _cancelToken,
          )
          .atomicScope<Web3NewHomeData?>(
              flag: () => Future.value(walletAddress.value));

      loadState.value = MSXLoadState.success;

      if (homeData != null) {
        if (homeData.priceChange != null) {
          newAmount.value = homeData.priceChange!.amount ?? "--";
          newRatePercent.value = homeData.priceChange!.ratePercent ?? "--";
        } else {
          newAmount.value = "--";
          newRatePercent.value = "--";
        }

        if (showChart && homeData.points != null) {
          newSpots.clear();
          // List<FlSpot> netSpots = [];
          for (var point in homeData.points!) {
            // var flspot = FlSpot(point.timestamp?.toDouble() ?? 0, point.usdtAmount?.toDouble() ?? 0);
            // netSpots.add(flspot);
            var cp = MSXChartPoint(
                DateTime.fromMillisecondsSinceEpoch(
                    point.timestamp?.toInt() ?? 0),
                point.usdtAmount?.toDouble() ?? 0,
                "\$${MSXNumberUtils.formatPriceAmount(point.usdtAmount)}",
                "${MSXDateTimeUtils.formatTimestamp(timestamp: point.timestamp?.toInt() ?? 0, type: selectDateIndex.value)}"
                    " \$${MSXNumberUtils.formatPriceAmount(point.usdtAmount)}",
                "");
            newSpots.add(cp);
          }

          // if (netSpots.length == 1) {
          //   var flspot = FlSpot(netSpots[0].x + 3600, netSpots[0].y);
          //   netSpots.add(flspot);
          // }

          if (newSpots.length == 1) {
            var cp = MSXChartPoint(
                DateTime.fromMillisecondsSinceEpoch(
                    homeData.points![0].timestamp!.toInt() + 1000),
                homeData.points![0].usdtAmount?.toDouble() ?? 0,
                "\$${MSXNumberUtils.commonFormatNumber(input: homeData.points![0].usdtAmount, decimalDigits: 2)}",
                "${MSXDateTimeUtils.formatTimestamp(timestamp: homeData.points![0].timestamp?.toInt() ?? 0, type: selectDateIndex.value)}"
                    "\$${MSXNumberUtils.commonFormatNumber(input: homeData.points![0].usdtAmount, decimalDigits: 2)}",
                "");
            newSpots.add(cp);
          }

          // spots.addAll(netSpots);
        }

        if (homeData.assets != null) {
          newHomeTokenList.addAll(homeData.assets!);
          newTokenList.clear();
          for (var i in newHomeTokenList) {
            if (MSXCommonUtils.isNumberThan0(i.amount)) {
              var model = TokenModel(
                  tokenAddress: i.contractAddress ?? "",
                  symbol: i.symbol ?? "",
                  tokenName: i.name ?? "",
                  tokenBalance: i.amount ?? "",
                  tokenOriginBalance: i.amount ?? "",
                  tokenDecimal: i.tokenDecimal ?? 18,
                  icon: i.icon);
              newTokenList.add(model);
            }
          }
        }
      }
    } catch (e) {
    } finally {
      if (needLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  ///新的获取多链总资产的接口
  Future _getNewTotalAssets() async {
    try {
      List<String> chainIdList = [];

      // var list = await MSXWeb3AccountService.ins.getWalletList();
      // walletList.clear();
      // walletList.addAll(list);

      // for (var ids in chainInfoList) {
      //   chainIdList.add(ids.chainId.toString());
      // }

      //请求单链单币种
      var currentWallet = await MSXWeb3AccountService.ins.selectWallet;
      if (currentWallet == null) {
        return;
      }
      walletList.clear();
      walletList.add(currentWallet);
      chainIdList.add(selectChainId.toString());

      var result = await MSXWeb3WalletRepository()
          .getAssetTotalNewMap(chainId: chainIdList, addresses: walletList)
          .atomicScope<List<AllAddressChainAssetResult>?>(
              flag: () => Future.value(walletAddress.value));
      if (result != null && result.isNotEmpty) {
        double allTotal = 0.0;
        for (var totalItem in result) {
          final address = totalItem.address ?? "";

          if (address.isNotEmpty) {
            if (totalItem.asset != null && totalItem.asset!.isNotEmpty) {
              double currentWalletTotal = 0.0;
              double eachWalletTotal = 0.0;
              for (var assetItem in totalItem.asset!) {
                if (assetItem.usdtAmount != null) {
                  eachWalletTotal +=
                      double.tryParse(assetItem.usdtAmount!) ?? 0.0;

                  allTotal += double.tryParse(assetItem.usdtAmount!) ?? 0.0;

                  //获取每个钱包的地址和资产的map
                  newEachWalletAssetMap[address] = eachWalletTotal.toString();

                  //当前账户下的资产
                  if (address == walletAddress.value &&
                      assetItem.chainId == selectChainId.value) {
                    currentWalletTotal +=
                        double.tryParse(assetItem.usdtAmount!) ?? 0.0;
                    newCurrentAccountAssets.value =
                        currentWalletTotal.toString();
                  }
                }
              }
            }
          }
        }
        newTotalAsset.value = allTotal.toString();
      }
    } catch (e) {}
  }
  // 设置 隐藏代币 switch 
  setTokenSetting(String type, bool value) async {
    try {
      Web3NewHomeHideAssetEntity data = hideAsset.value;
      if (type == "lowValueHide") {
        data.lowValueHide = value;
      } else if (type == "highRiskHide") {
        data.highRiskHide = value;
      }
      await MSXWeb3WalletRepository().setTokenSetting(data);
      await getHideAssetInfo();
    } finally {
      hideAssetLoading.value = false;
    }
    
  }
  // 获取隐藏资产配置
  getHideAssetInfo() async {
    try {
      hideAssetLoading.value = true;
      final info = await MSXWeb3WalletRepository().getTokenSettingInfo(
        chainId: selectChainId.value,
        address: walletAddress.value
      );
      if(info != null) {
        hideAsset.value = info;
      }
    } finally {
      hideAssetLoading.value = false;
    }
  }

  //获取所有资产列表
  Future getAllChainList({bool needShowLoading = true}) async {
    if (needShowLoading) {
      MSXLoading.show();
    }
    try {
      getChainId();
      await Future.wait([
        getHomeData(selectDataType.value, needLoading: needShowLoading),
        _getNewTotalAssets()
      ]);
      if (needShowLoading) {
        MSXLoading.dismiss();
      }
    } catch (e) {
      XCMToast.error(e.toString());
    }
  }

  //获取钱包内容
  Future<void> getWalletInfo() async {
    try {
      walletEntity.value = await MSXWeb3AccountService.ins.getWallet();
      walletAddress.value = await MSXWeb3AccountService.ins.getAddress();
      chainType.value = walletEntity.value!.source;
    } catch (e) {
      XCMToast.error("${e.toString()}");
    }
  }

  Future<void> getBackUp() async {
    MSXLoading.show();
    try {
      var result = await MSXWeb3AccountService.ins.isBackUp();
      isBackUps.value = result;
    } catch (e) {}

    MSXLoading.dismiss();
  }

  void setSettingList(List<String> listTitle) {
    settingList.clear();
    settingList.addAll(listTitle);
  }

  Future<void> fetchChainList(
      {bool isChangeChain = true, bool needShowLoading = true}) async {
    // isFinishRefresh.value = false;
    if (isChangeChain) {
      newTokenList.clear();
    }
    await getAllChainList(needShowLoading: needShowLoading);
    // isFinishRefresh.value = true;
    // return isFinishRefresh.value;
  }

  void switchAccount(BuildContext context) async {
    newTokenList.clear();
    newCurrentAccountAssets.value = "--";
    newAmount.value = "--";
    newRatePercent.value = "--";
    try {
      await getWalletInfo();
      getWalletName(context);
      Get.find<MSXWeb3SwapHomeController>().switchWallet();
      await fixChainInfoList();
      await getAllChainList(needShowLoading: false);
    } catch (e) {
    } finally {

    }
  }

  setIsConnectedDappPageRoute({bool value = false}){
    isConnectedDappPage.value = value;
  }

  @override
  void onClose() {
    super.onClose();
    settingList.clear();
    _cancelToken.cancel();
  }
}
