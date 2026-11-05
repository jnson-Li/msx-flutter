import 'dart:async';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_deal_history_type.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3DealRecordController2 extends MSXBaseController {

  RxBool isRotated = false.obs;
  RxBool showEmptyView = true.obs;
  RxString selectType = "".obs;
  RxList<MSXDealHistoryType> selectTypeList = <MSXDealHistoryType>[].obs;
  final Rx<MSXLoadState2> loadState = MSXLoadState2.loading.obs;

  final RxList<TxEntity?> txPendingList = <TxEntity?>[].obs;

  //选中的item
  Rx<MSXDealHistoryType?> selectTypeItem = Rx(null);

  Rx<ChainInfo?> selectChain = Rx(null);

  var selectWallet = MSXWeb3AccountService.ins.selectWallet;

  RxList<Map<String, dynamic>> allData = <Map<String, dynamic>>[].obs;

  RxString lastCursor = "".obs;

  final RxBool _isRequestActive = false.obs; // 请求锁
  RxBool hasMore = true.obs;
  RxBool loading = false.obs;
  RxBool isPullRefresh = false.obs;

  int _lastRequestItemCount = 0;

  RxBool canChangeChain = true.obs;


  void setDealHistoryBean(BuildContext context) {
    var b0 =
        MSXDealHistoryType(name: context.l10n().all_type, type: 0, isSelect: true);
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
    MSXWeb3AccountService.ins.setSelectChainId(chainId.toString());
    selectChain.value = MSXWeb3AccountService.ins.getCurrentChain();
    getInitAllData(context, showLoading: true,isInit: true);
    Get.find<MSXWalletHomeTabWalletController>().getInitData(context);
  }

  void getCurrentChain() {
    selectChain.value = MSXWeb3AccountService.ins.getCurrentChain();
  }

  Future getInitAllData(BuildContext context,
      {bool showLoading = false,
      bool isRefresh = false,
        bool isInit = false,
      bool isLoadMore = false}) async {
    selectWallet = MSXWeb3AccountService.ins.selectWallet;
    canChangeChain.value = false;

    if(isInit){
      getCurrentChain();
    }

    if (selectChain.value != null && selectWallet != null) {
      ChainInfo chainInfo = selectChain.value!;
      String address;
      switch (chainInfo.chainType) {
        case MSXChainType.evm:
          address = selectWallet!.address;
          break;
        case MSXChainType.sol:
          address = selectWallet!.solAddress;
          break;
        case MSXChainType.tron:
          address = selectWallet!.tronAddress;
          break;
      }

      await getDealRecordData(context,
          chainId: selectChain.value!.chainId.toString(),
          addresses: address,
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
      if (_isRequestActive.value || (isLoadMore && !hasMore.value)) return;
      _isRequestActive.value = true;

      if (needShowLoading) {
        MSXLoading.show();
        lastCursor.value = "";
        loading.value = true;
      }

      else if(isLoadMore){
        loading.value = true;
      }

      else if(needPullRefresh){
        lastCursor.value = "";
        isPullRefresh.value = true;
      }

      loadState.value =  needShowLoading ? MSXLoadState2.loading : needPullRefresh ? MSXLoadState2.refresh : MSXLoadState2.loadingMore;

      List<Web3DealRecordDataList> orginPendingList = [];
      try{
        var netPendingList = await getHistoryList();

        txPendingList.value = netPendingList;

        for (var entity in netPendingList) {
          var data = Web3DealRecordDataList(
              txTime: int.tryParse(entity.txTime) ?? 0,
              chainId: int.tryParse(entity.chainId) ?? 21000,
              txType: 1,
              txFee: entity.txFee,
              txHash: entity.txHash,
              fromAddress: entity.senderAddress,
              toAddress: entity.toAddress,
              amount: entity.amount,
              tokenSymbol: entity.symbol,
              status: "1");
          orginPendingList.add(data);
        }
      }catch(e){
      }

      var netOtherList = await MSXWeb3WalletRepository().getHistoryDealRecord(
          chainId: chainId, addresses: addresses, cursor: lastCursor.value);


      if (netOtherList != null && netOtherList.list!=null && netOtherList.list!.isNotEmpty) {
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

        if(netOtherList!=null && netOtherList.list!=null && netOtherList.list!.isNotEmpty){

          // 对新数据进行分组
          List<Map<String, dynamic>> newData = sortHistoryList(context, netOtherList.list!);

          // 合并新数据和旧数据
          mergeNewData(context,newData);
        }
      } else {
        allData.clear();
        allData.addAll(getPendingList(context, orginPendingList));
        if(netOtherList!=null&&netOtherList.list!=null){

          allData.addAll(sortHistoryList(context, netOtherList.list!));
        }
      }

      hasMore.value = _lastRequestItemCount > 0; // 只要本次有数据就认为还有更多
      _updateLoadState();

    } catch (e) {
      if(needShowLoading){
        loadState.value = MSXLoadState2.error;
      }else if(needPullRefresh){
        loadState.value = MSXLoadState2.error;
      } else if (isLoadMore) {
        loadState.value = MSXLoadState2.loadFail;
      }
    } finally {
      _isRequestActive.value = false;
      loading.value = false;
      isPullRefresh.value = false;
      if (needShowLoading) {
        MSXLoading.dismiss();
      }
      canChangeChain.value = true;
    }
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

  //获取pending的状态
  Future<List<TxEntity>> getHistoryList() async {
    var chainInfo = MSXWeb3AccountService.ins.getCurrentChain();

    List<TxEntity> txEntity =
        await MSXWeb3AccountService.ins.getTransferRecord(chainInfo.chain,account: selectWallet?.account ?? 0);

    if (txEntity.isEmpty) {
      return [];
    }

    var txList = txEntity.map((e) => e.txHash).toList();
    Map<String, dynamic> statusMap = await MSXWeb3WalletRepository()
        .getTxStatus(txList: txList, chainId: chainInfo.chainId.toString());

    List<TxEntity> tmpList = List.from(txEntity)
      ..removeWhere((t) {
        int status = statusMap[t.txHash] ?? 0;
        if (status == 2 || status == 3) {
          MSXWeb3AccountService.ins.delTxByNonce(t.chain, t.nonce);
          return true;
        }
        return false;
      });
    //测试的
    // return txEntity;
    // 真实的
    return tmpList;
  }

  //整理pending集合
  List<Map<String, dynamic>> getPendingList(
      BuildContext context, List<Web3DealRecordDataList> records) {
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



  void mergeNewData(BuildContext context,List<Map<String, dynamic>> newData) {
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
  void onClose(){
    super.onClose();
  }
}
