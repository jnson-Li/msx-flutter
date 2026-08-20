import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_swap_detail_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';

class MSXWeb3SwapHistoryController extends MSXBaseController{

  RxList<Web3SwapDetailEntity> allData = <Web3SwapDetailEntity>[].obs;

  final Rx<MSXLoadState2> loadState = MSXLoadState2.loading.obs;
  final RxBool _isRequesting = false.obs; // 请求锁
  RxBool hasMore = true.obs;

  int? _innerSelectedChainId;
  int _page = 1;
  List<ChainInfo> _chainList = [];
  final int _AllChainID = -10000000;

  Future requestData(BuildContext context,
      {bool showLoading = false,
      bool isRefresh = false}) async {
    try {
      if (_isRequesting.value) {
        return;
      }

      _isRequesting.value = true;
      if (showLoading) {
        MSXLoading.show();
      }

      int requestPage = _page;

      if (isRefresh) {
        requestPage = 1;
      }

      loadState.value = showLoading
          ? MSXLoadState2.loading
          : (isRefresh ? MSXLoadState2.refresh : MSXLoadState2.loadingMore);
      
      String chainId = _innerSelectedChainId == null ? '' : _innerSelectedChainId.toString();
      String addresses = "";
      if (MSXWeb3AccountService.ins.selectWallet != null) {
        addresses = MSXWeb3AccountService.ins.selectWallet!.address;
      }

      var historyModel = await MSXWeb3WalletRepository().getSwapHistory(
          chainId: chainId,
          addresses: addresses,
          requestPage: requestPage,
          size: 10);

      int responseCount = 0;
      if(kDebugMode) {
        if(historyModel != null) {
        }
      }

      if (historyModel != null &&
          historyModel.list != null &&
          historyModel.list!.isNotEmpty) {
        responseCount = historyModel.list!.length;
      }

      _page = requestPage + 1;
      if (isRefresh) {
        allData.clear();
      }

      if (historyModel != null &&
          historyModel.list != null &&
          historyModel.list!.isNotEmpty) {
        updateDetailEntityChainInfo(historyModel.list!);
        allData.addAll(historyModel.list!);
      }

      hasMore.value = responseCount > 0; // 只要本次有数据就认为还有更多
      loadState.value = allData.isEmpty ? MSXLoadState2.empty : MSXLoadState2.success;
    } catch (e) {
      if (isRefresh) {
        loadState.value = MSXLoadState2.error;
      } else {
        loadState.value = MSXLoadState2.loadFail;
      }
    } finally {
      _isRequesting.value = false;
      if (showLoading) {
        MSXLoading.dismiss();
      }
    }
  }

  void updateDetailEntityChainInfo(List<Web3SwapDetailEntity> list) {
    list.forEach((element) {
      if(element.chainId != null) {
        ChainInfo? chainInfo =
        MSXChainService.ins.findChainInfoById(chainId: element.chainId!);
        if(chainInfo != null) {
          element.chainName = chainInfo.name;
          element.chainLogo = chainInfo.icon;
          element.chainSymbol = chainInfo.symbol;
          element.chainDecimal = chainInfo.decimal;
        }
      }
      if(element.toAddress == null || element.toAddress!.isEmpty) {
        if (MSXWeb3AccountService.ins.selectWallet != null) {
          element.toAddress = MSXWeb3AccountService.ins.selectWallet!.address;
        }
      }
    });
  }

  int get selectedChainId {
    if(_innerSelectedChainId == null) {
      return _AllChainID;
    }

    return _innerSelectedChainId!;
  }

  void updateSelectedChainId(int chainId) {
    if(chainId == _AllChainID) {
      _innerSelectedChainId = null;
    } else {
      _innerSelectedChainId = chainId;
    }
  }

  List<ChainInfo> get chainListWithAll {
    if (_chainList.length > 1) {
      return _chainList;
    }

    _chainList.clear();
    ChainInfo allChainItem = swapAllChainInfo();
    _chainList.add(allChainItem);
    List<ChainInfo> chainInfoList =
    List<ChainInfo>.from(MSXChainService.ins.allChainInfo)
        .where((e) => e.chainType == MSXChainType.evm && e.swapOn == true)
        .toList();
    _chainList.addAll(chainInfoList);
    return _chainList;
  }

  ChainInfo swapAllChainInfo() {
    return ChainInfo(
      name: "ALL",
      symbol: "ALL",
      chain: "ALL",
      decimal: 18,
      chainId: _AllChainID,
      coinTypeForBip32: 60,
      chainType: MSXChainType.evm,
      useEip1559: false,
      switchOn: true,
      tokenProtocol: "",
      icon: MsximageAsset.assetSvgMsxWalletsWeb3SwapEarthIcon,
      browser: "",
      minimumGasPrice: BigInt.from(100000000),
      rpcList: [],
      swapOn: false
    );
  }

}