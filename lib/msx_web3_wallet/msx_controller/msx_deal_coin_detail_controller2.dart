import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_chose_token_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_select_token_info_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';

class MSXDealCoinDetailController2 extends MSXBaseController {
  RefreshController refreshController = RefreshController();
  RefreshController emptyRefreshController = RefreshController();

  Rx<Web3DealRecordDataList?> dealRecordData = Rx(null);

  final Rx<MSXLoadState2> loadState = MSXLoadState2.loading.obs;

  RxList<Map<String, dynamic>> allData = <Map<String, dynamic>>[].obs;

  RxBool showEmptyView = true.obs;

  RxString lastCursor = "".obs;

  final RxBool _isRequestActive = false.obs; // 请求锁
  RxBool hasMore = true.obs;
  RxBool loading = false.obs;
  RxBool isPullRefresh = false.obs;

  int _lastRequestItemCount = 0;

  RxString chainType = "".obs;

  RxBool isSupportSwap = false.obs;
  late MSXWeb3SwapChoseTokenController swapChoseTokenVc;

  Rx<SwapTokenModel?> swapFromToken = Rx(null);

  Rx<SwapTokenModel?> swapToToken = Rx(null);

  @override
  void onInit() {
    super.onInit();
    swapChoseTokenVc = Get.put(MSXWeb3SwapChoseTokenController());
    chainType = Get.find<MSXWalletHomeTabWalletController>().chainType;
  }

  Future getSingleTokenData({
    required BuildContext context,
    required String chainId,
    required String address,
    String? cursor,
    required String contractAddress,
    bool isShowLoading = false,
    bool isRefresh = false,
    bool isLoadMore = false,
  }) async {
    try {
      if (_isRequestActive.value || (isLoadMore && !hasMore.value)) return;
      _isRequestActive.value = true;

      if (isShowLoading) {
        MSXLoading.show();
        lastCursor.value = "";
        loading.value = true;
      } else if (isLoadMore) {
        loading.value = true;
      } else if (isRefresh) {
        lastCursor.value = "";
        isPullRefresh.value = true;
      }

      loadState.value = isShowLoading
          ? MSXLoadState2.loading
          : isRefresh
              ? MSXLoadState2.refresh
              : MSXLoadState2.loadingMore;

      var netOtherList = await MSXWeb3WalletRepository().getSingleCoinDealRecord(
          chainId: chainId,
          address: address,
          cursor: lastCursor.value,
          contractAddress: contractAddress);

      if (netOtherList != null &&
          netOtherList.list != null &&
          netOtherList.list!.isNotEmpty) {
        lastCursor.value = netOtherList.cursor ?? "";
      }

      _lastRequestItemCount = lastCursor.value.isEmpty
          ? 0
          : (netOtherList != null &&
                  netOtherList.list != null &&
                  netOtherList.list!.isNotEmpty)
              ? netOtherList.list!.length
              : 0;

      if (isLoadMore) {
        if (netOtherList != null &&
            netOtherList.list != null &&
            netOtherList.list!.isNotEmpty) {
          // allData.addAll(sortHistoryList(context, netOtherList.list!));
          // 对新数据进行分组
          List<Map<String, dynamic>> newData =
              sortHistoryList(context, netOtherList.list!);

          // 合并新数据和旧数据
          mergeNewData(context, newData);
        }
      } else {
        allData.clear();
        if (netOtherList != null && netOtherList.list != null) {
          allData.addAll(sortHistoryList(context, netOtherList.list!));
        }
      }

      hasMore.value = _lastRequestItemCount > 0; // 只要本次有数据就认为还有更多
      _updateLoadState();
    } catch (e) {
      if (isShowLoading) {
        loadState.value = MSXLoadState2.error;
      } else if (isRefresh) {
        loadState.value = MSXLoadState2.error;
      } else if (isLoadMore) {
        loadState.value = MSXLoadState2.loadFail;
      }
    } finally {
      _isRequestActive.value = false;
      loading.value = false;
      isPullRefresh.value = false;
      if (isShowLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  checkSupportSwap(MSXSelectTokenInfo model) {
    ChainInfo chainInfo = MSXWeb3AccountService.ins.getCurrentChain();
    if (!chainInfo.swapOn) {
      isSupportSwap.value = false;
      return;
    }
    if (!chainInfo.isJuChain) {
      swapFromToken.value = SwapTokenModel(
        decimals: model.tokenModel.tokenDecimal?.toString() ?? '18',
        contractAddress: model.tokenModel.contractAddress,
        name: model.tokenModel.name,
        price: model.tokenModel.usdtPrice,
        symbol: model.tokenModel.symbol,
        balance: model.tokenModel.amount,
        logoUrl: model.tokenModel.icon,
      );
      isSupportSwap.value = true;
      return;
    }

    swapChoseTokenVc.requestJucoinTokenPairs(chainInfo.chainId).then((_) {
      final toTokenArr = swapChoseTokenVc.findTokenArrayFromJuCoinTokenPairMap(
          chainInfo.chainId,
          SwapTokenModel(
            contractAddress: model.tokenModel.contractAddress,
          ));
      if (toTokenArr.isEmpty) {
        isSupportSwap.value = false;
      } else {
        isSupportSwap.value = true;
        swapFromToken.value = SwapTokenModel(
          decimals: model.tokenModel.tokenDecimal?.toString() ?? '18',
          contractAddress: model.tokenModel.contractAddress,
          name: model.tokenModel.name,
          price: model.tokenModel.usdtPrice,
          symbol: model.tokenModel.symbol,
          balance: model.tokenModel.amount,
          logoUrl: model.tokenModel.icon,
        );
        swapToToken.value = toTokenArr.first;
      }
    });
  }

  pushSwapPage({
    required BuildContext context,
  }) {
    context.pop();
    ChainInfo chainInfo = MSXWeb3AccountService.ins.getCurrentChain();
    final swapController = Get.find<MSXWeb3SwapHomeController>();
    swapController.setChainIdFromTokenOrToToken(
        chainInfo.chainId, swapFromToken.value, swapToToken.value);
    Get.find<MSXWalletController>().changeTab(1);
  }

  bool get _shouldStopLoading {
    return _lastRequestItemCount == 0 && allData.isNotEmpty;
  }

  void _updateLoadState() {
    if (allData.isEmpty) {
      loadState.value = hasMore.value ? MSXLoadState2.loading : MSXLoadState2.empty;
    } else if (_shouldStopLoading) {
      hasMore.value = false;
      loadState.value = MSXLoadState2.success;
    } else {
      loadState.value = MSXLoadState2.success;
    }
  }

  // 合并新数据和现有数据
  void mergeNewData(BuildContext context, List<Map<String, dynamic>> newData) {
    for (var newGroup in newData) {
      String dateKey = newGroup["type"];
      List<Web3DealRecordDataList> newItems = newGroup["items"];

      // 查找现有数据中是否已有相同日期的组
      int existingIndex =
          allData.indexWhere((group) => group["type"] == dateKey);

      if (existingIndex >= 0) {
        // 如果找到相同日期的组，合并items
        List<Web3DealRecordDataList> existingItems =
            allData[existingIndex]["items"];

        existingItems.addAll(newItems);
        existingItems.sort((a, b) {
          // 处理txTime为null的情况
          if (a.txTime == null) return 1;
          if (b.txTime == null) return -1;
          return b.txTime!.compareTo(a.txTime!);
        });

        // 更新合并后的
        allData[existingIndex] = {
          "type": dateKey,
          "items": existingItems,
        };
      } else {
        // 如果没有找到相同日期的组，直接添加新组
        allData.add(newGroup);
      }
    }

    //重排序
    allData.sort((a, b) {
      if (a["type"] == "---") return 1;
      if (b["type"] == "---") return -1;

      if (a["type"] == context.l10n().today) return -1;
      if (b["type"] == context.l10n().today) return 1;

      try {
        DateTime dateA = DateFormat('yyyy/MM/dd').parse(a["type"]);
        DateTime dateB = DateFormat('yyyy/MM/dd').parse(b["type"]);
        return dateB.compareTo(dateA);
      } catch (e) {
        return 0;
      }
    });
  }

  List<Map<String, dynamic>> sortHistoryList(
      BuildContext context, List<Web3DealRecordDataList> records) {
    if (records.isEmpty) {
      return [];
    }
    final validRecords = records.where((r) => r.txTime != null).toList();

    validRecords.sort((a, b) => b.txTime!.compareTo(a.txTime!));

    final Map<String, List<Web3DealRecordDataList>> groupedRecords = {};

    for (var record in validRecords) {
      final date = DateTime.fromMillisecondsSinceEpoch(record.txTime!);
      final today = DateTime.now();
      String dateKey;
      if (date.year == today.year &&
          date.month == today.month &&
          date.day == today.day) {
        dateKey = context.l10n().today;
      } else {
        dateKey = DateFormat('yyyy/MM/dd').format(date);
      }

      if (!groupedRecords.containsKey(dateKey)) {
        groupedRecords[dateKey] = [];
      }
      groupedRecords[dateKey]!.add(record);
    }

    //txTime 为 null 的情况
    final nullTimeRecords = records.where((r) => r.txTime == null).toList();
    if (nullTimeRecords.isNotEmpty) {
      groupedRecords["---"] = nullTimeRecords;
    }
    return groupedRecords.entries.map((entry) {
      return {"type": entry.key, "items": entry.value};
    }).toList();
  }

  @override
  void onClose() {
    super.onClose();
    refreshController.dispose();
    emptyRefreshController.dispose();
  }
}
