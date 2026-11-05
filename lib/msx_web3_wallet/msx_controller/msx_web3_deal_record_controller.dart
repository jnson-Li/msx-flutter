import 'dart:async';

import 'package:dio/dio.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_deal_history_type.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';

class MSXWeb3DealRecordController extends MSXBaseController {
  RefreshController refreshController = RefreshController();

  RefreshController emptyRefreshController = RefreshController();

  RxBool isRotated = false.obs;
  RxBool showEmptyView = true.obs;
  RxString selectType = "".obs;
  RxList<MSXDealHistoryType> selectTypeList = <MSXDealHistoryType>[].obs;
  final Rx<MSXLoadState> loadState = MSXLoadState.loading.obs;

  final RxList<TxEntity?> txPendingList = <TxEntity?>[].obs;

  //选中的item
  Rx<MSXDealHistoryType?> selectTypeItem = Rx(null);

  Rx<ChainInfo?> selectChain = Rx(null);

  var selectWallet = MSXWeb3AccountService.ins.selectWallet;

  //包含全链
  // RxList<ChainInfo> allMyChainList = <ChainInfo>[].obs;

  //不包含全链
  RxList<ChainInfo> chainInfoList = MSXChainService.ins.allChainInfo.obs;

  RxList<Map<String, dynamic>> allData = <Map<String, dynamic>>[].obs;

  RxString lastCursor = "".obs;

  void setDealHistoryBean(BuildContext context) {
    var b0 = MSXDealHistoryType(name: context.l10n().all_type, type: 0, isSelect: true);
    var b1 = MSXDealHistoryType(name: context.l10n().receive, type: 1);
    var b2 = MSXDealHistoryType(name: context.l10n().send, type: 2);
    var b3 = MSXDealHistoryType(name: context.l10n().msx_pay_transaction, type: 3);
    var b4 = MSXDealHistoryType(name: context.l10n().contract_request, type: 4);
    var b5 = MSXDealHistoryType(name: context.l10n().deal_fail, type: 5);
    selectTypeItem.value = b0;
    selectTypeList.clear();
    selectTypeList.add(b0);
    selectTypeList.add(b1);
    selectTypeList.add(b2);
    selectTypeList.add(b3);
    selectTypeList.add(b4);
    selectTypeList.add(b5);
  }

  //切链
  void changeDiffChain(BuildContext context, int chainId) async {
    // asset.value = "--";
    // MSXWeb3AccountService.ins.setSelectChainId(chainId.toString());
    // fetchChainList(needShowLoading: true);

    MSXWeb3AccountService.ins.setSelectChainId(chainId.toString());
    selectChain.value = MSXWeb3AccountService.ins.getCurrentChain();
    getInitAllData(context, showLoading: true);
    Get.find<MSXWalletHomeTabWalletController>().getInitData(context);
  }

  Future getChainList(BuildContext context, {bool needShowLoading = true}) async {
    if (needShowLoading) {
      MSXLoading.show();
    }
    try {
      var list = await MSXWeb3WalletRepository().getChainList();
      MSXChainService.ins.updateChainsByChainData(list);
      chainInfoList.value = MSXChainService.ins.allChainInfo;
    } catch (e) {
      if (e is DioException) {
        if (e.type == DioExceptionType.badResponse || e.type == DioExceptionType.connectionError) {
          XCMToast.error(context.l10n().network_error_and_retry);
        }
      }
    } finally {
      if (needShowLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  void getCurrentChain() {
    selectChain.value = MSXWeb3AccountService.ins.getCurrentChain();
  }

  Future getInitAllData(BuildContext context,
      {bool showLoading = false, bool isRefresh = false, bool isLoadMore = false}) async {
    if (!isLoadMore) {
      getCurrentChain();
      getChainList(context, needShowLoading: showLoading);
    }
    if (selectChain.value != null && selectWallet != null) {
      await getDealRecordData(context,
          chainId: selectChain.value!.chainId.toString(),
          addresses: selectWallet!.address,
          txType: 0,
          needShowLoading: showLoading,
          needPullRefresh: isRefresh,
          isLoadMore: isLoadMore);
    }
  }

  Future getDealRecordData(
    BuildContext context, {
    required String chainId,
    required String addresses,
    required int txType,
    bool needShowLoading = false,
    bool needPullRefresh = false,
    bool isLoadMore = false,
  }) async {
    try {
      if (needShowLoading) {
        MSXLoading.show();
        loadState.value = MSXLoadState.loading;
        lastCursor.value = "";
      }
      if (needPullRefresh) {
        lastCursor.value = "";
      }

      if (isLoadMore && lastCursor.value.isEmpty) {
        refreshController.loadNoData();
        return;
      }
      var netPendingList = await getHistoryList();

      txPendingList.value = netPendingList;

      List<Web3DealRecordDataList> orginPendingList = [];
      for (var entity in netPendingList) {
        var data = Web3DealRecordDataList(
            txTime: int.tryParse(entity.txTime) ?? 0,
            chainId: int.tryParse(entity.chainId) ?? 21000,
            txType: 0,
            txFee: entity.txFee,
            txHash: entity.txHash,
            fromAddress: entity.senderAddress,
            toAddress: entity.toAddress,
            amount: entity.amount,
            tokenSymbol: entity.symbol,
            status: "0");
        orginPendingList.add(data);
      }

      var netOtherList = await MSXWeb3WalletRepository()
          .getHistoryDealRecord(chainId: chainId, addresses: addresses, cursor: lastCursor.value);

      if (!isLoadMore) {
        allData.clear();
        allData.addAll(getPendingList(context, orginPendingList));
        if (netOtherList != null && netOtherList.list != null) {
          lastCursor.value = netOtherList.cursor ?? "";
          allData.addAll(sortHistoryList(context, netOtherList.list!));
        }
        showEmptyView.value = allData.isEmpty;
      } else {
        if (netOtherList != null && netOtherList.list != null && netOtherList.list!.isNotEmpty) {
          lastCursor.value = netOtherList.cursor ?? "";
          // allData.addAll(sortHistoryList(context, netOtherList.list!));
          // 对新数据进行分组
          List<Map<String, dynamic>> newData = sortHistoryList(context, netOtherList.list!);

          // 合并新数据和旧数据
          mergeNewData(context, newData);
        } else {
          lastCursor.value = "";
        }
      }
    } catch (e) {
      if (needPullRefresh) {
        refreshController.refreshFailed();
      }
      if (isLoadMore) {
        refreshController.loadFailed();
      }
    } finally {
      loadState.value = MSXLoadState.success;
      if (needShowLoading) {
        MSXLoading.dismiss();
      }

      if (needPullRefresh) {
        refreshController.refreshCompleted();
        refreshController.loadComplete();
      }
      // if (isLoadMore) {
      //   if (lastCursor.value.isEmpty) {
      //     refreshController.loadNoData();
      //   } else {
      //     refreshController.loadComplete();
      //   }
      // }
    }
  }

  //获取pending的状态
  Future<List<TxEntity>> getHistoryList() async {
    var chainInfo = MSXWeb3AccountService.ins.getCurrentChain();

    List<TxEntity> txEntity = await MSXWeb3AccountService.ins.getTransferRecord(chainInfo.chain);

    if (txEntity.isEmpty) {
      return [];
    }

    var txList = txEntity.map((e) => e.txHash).toList();
    Map<String, dynamic> statusMap =
        await MSXWeb3WalletRepository().getTxStatus(txList: txList, chainId: chainInfo.chainId.toString());

    List<TxEntity> tmpList = [];
    for (var t in txEntity) {
      int status = statusMap[t.txHash] ?? 0;
      if (status == 2 || status == 3) {
        MSXWeb3AccountService.ins.delTxByNonce(t.chain, t.nonce);
      } else {
        tmpList.add(t);
      }
    }
    return tmpList;
  }

  //整理pending集合
  List<Map<String, dynamic>> getPendingList(BuildContext context, List<Web3DealRecordDataList> records) {
    if (records.isEmpty) {
      return [];
    }
    final validRecords = records.where((r) => r.txTime != null).toList();
    validRecords.sort((a, b) => b.txTime!.compareTo(a.txTime!));
    final Map<String, List<Web3DealRecordDataList>> groupedRecords = {};
    groupedRecords[context.l10n().web3_home_tab_pending] = validRecords;

    final nullTimeRecords = records.where((r) => r.txTime == null).toList();
    if (nullTimeRecords.isNotEmpty) {
      groupedRecords[context.l10n().web3_home_tab_pending] = nullTimeRecords;
    }
    return groupedRecords.entries.map((entry) {
      return {"type": entry.key, "items": entry.value};
    }).toList();
  }

  void mergeNewData(BuildContext context, List<Map<String, dynamic>> newData) {
    for (var newGroup in newData) {
      String dateKey = newGroup["type"];
      List<Web3DealRecordDataList> newItems = newGroup["items"];

      int existingIndex = allData.indexWhere((group) => group["type"] == dateKey);

      if (existingIndex >= 0) {
        List<Web3DealRecordDataList> existingItems = allData[existingIndex]["items"];

        existingItems.addAll(newItems);
        existingItems.sort((a, b) {
          if (a.txTime == null) return 1; // null值排最后
          if (b.txTime == null) return -1; // null值排最后
          return b.txTime!.compareTo(a.txTime!);
        });

        allData[existingIndex] = {
          "type": dateKey,
          "items": existingItems,
        };
      } else {
        allData.add(newGroup);
      }
    }

    // 确保所有组按日期排序（
    allData.sort((a, b) {
      // 无时间数据
      if (a["type"] == "---") return 1;
      if (b["type"] == "---") return -1;

      // 今天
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

  //整理除了pending以外其他的
  List<Map<String, dynamic>> sortHistoryList(BuildContext context, List<Web3DealRecordDataList> records) {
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
      if (date.year == today.year && date.month == today.month && date.day == today.day) {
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
