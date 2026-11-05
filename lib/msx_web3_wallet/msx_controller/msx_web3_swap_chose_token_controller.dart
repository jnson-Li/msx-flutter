import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_future_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_swap/msx_swap_chose_crypto_page.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_swap_service.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:tuple/tuple.dart';

extension MSXTokenModelExt on CommonTokenModel {
  TokenModel toTokenModel() {
    return TokenModel(
        tokenAddress: tokenAddress,
        symbol: symbol,
        tokenName: tokenName,
        tokenBalance: "0",
        tokenOriginBalance: "0",
        tokenDecimal: tokenDecimal);
  }
}

class MSXWeb3SwapChoseTokenController extends MSXBaseController {
  final RefreshController refreshController =
      RefreshController(initialRefresh: false);
  RxString keyword = "".obs;
  RxInt selectedChainId = RxInt(-1);
  MSXWeb3WalletRepository _repository = MSXWeb3WalletRepository();
  RxList<SwapTokenModel> searchTokenList = RxList();
  RxList<SwapTokenModel> tokenList = RxList();
  RxList<SwapTokenModel> juChaintokenList = RxList();
  RxMap juCoinTokenPairsMap = RxMap();
  RxInt page = 1.obs;
  RxInt pageSize = 15.obs;
  Rx<MSXSwapChoseCryptoParam> choseType = MSXSwapChoseCryptoParam().obs;
  final ScrollController scrollController = ScrollController();
  RxBool isRequesting = false.obs;

  onClose() {
    scrollController.dispose();
  }

  Future<void> searchToken(String keywords) async {
    searchTokenList.value = [];
    var content = keywords.trim();
    if (content.isEmpty) {
      return;
    }
    try {
      final chains = "${selectedChainId.value}";
      var userAddress = await MSXWeb3AccountService.ins.getAddress();
      MSXLoading.show();
      isRequesting.value = true;
      final list = await _repository
          .swapSearchToken(
              keyword: content, chains: chains, address: userAddress)
          .atomicScope<List<SwapTokenModel>>(
              flag: () => Future.value(keyword.value));
      isRequesting.value = false;
      MSXLoading.dismiss();
      if (selectedChainId.value == 210000 || selectedChainId.value == 202599) {
        if (choseType.value.type == MSXSwapChoseCryptoType.to &&
            choseType.value.chainId == selectedChainId.value) {
          //是从juchain链路过来的 就根据fromToken 来匹配toToken
          SwapTokenModel? token = choseType.value.fromToken;
          List<SwapTokenModel> tempList = [];
          final arr = findTokenArrayFromJuCoinTokenPairMap(
              selectedChainId.value, token);
          if (arr.isEmpty) {
            searchTokenList.value = [];
          } else {
            for (var juChainToken in list) {
              final model = arr.firstWhereOrNull((e) =>
                  (e.contractAddress?.toLowerCase() ==
                          juChainToken.contractAddress?.toLowerCase() &&
                      juChainToken.contractAddress != null));
              if (model != null) {
                tempList.add(model);
              }
            }
          }
          searchTokenList.value = tempList;
        } else {
          List<SwapTokenModel> tempList = [];
          for (var juChainToken in list) {
            final arr = findTokenArrayFromJuCoinTokenPairMap(
                selectedChainId.value, juChainToken);
            if (arr.isNotEmpty) {
              tempList.add(juChainToken);
            }
          }
          searchTokenList.value = [...tempList];
        }
      } else {
        searchTokenList.value = [...list];
      }
    } catch (e) {
      if (e is MSXScopeException) {
      } else {
        isRequesting.value = false;
      }
      MSXLoading.dismiss();
    }
  }

  requestBatch(MSXSwapChoseCryptoParam param, {bool isRefresh = false}) async {
    int chainId = param.chainId!;
    await requestOkDexAllTokens(true, showLoading: !isRefresh);
    await requestJucoinTokenPairs(chainId);
    isRequesting.value = false;
    if (keyword.value.isNotEmpty) {
      await searchToken(keyword.value);
    }
    ChainInfo? chainInfo =
        MSXChainService.ins.findChainInfoById(chainId: selectedChainId.value);
    if (param.type == MSXSwapChoseCryptoType.to) {
      SwapTokenModel? token = param.fromToken;
      if (chainInfo?.isJuChain ?? false) {
        final arr =
            findTokenArrayFromJuCoinTokenPairMap(selectedChainId.value, token);
        tokenList.value = arr;
      }
    }
  }

  List<SwapTokenModel> findTokenArrayFromJuCoinTokenPairMap(
      int chainId, SwapTokenModel? token) {
    var key = '${chainId}-${token?.contractAddress?.toLowerCase()}';
    // if (token?.contractAddress?.toLowerCase() == mainToken) {
    //   if (chainId == 210000) {
    //     key = '${chainId}-${'0xb8cdb16bc2b64d42638e285a691973ff10078d8e'}';
    //   } else {
    //     key = '${chainId}-${'0xb8cdb16bc2b64d42638e285a691973ff10078d8e'}';
    //   }
    // }
    var pairsKey = juCoinTokenPairsMap.value.keys
        .firstWhere((e) => e == key, orElse: () => '');
    if (pairsKey.isNotEmpty) {
      final arr = juCoinTokenPairsMap[pairsKey];
      if (arr != null && arr.isNotEmpty) {
        return arr;
      }
    }
    return [];
  }

  //juchain 选择fromToken, toToken 需要匹配toToken, fromToken 不是juchain就返回null 元祖第一个返回是否支持swap
  Tuple2<bool, SwapTokenModel?> juchainChoseFromOrToTokenGetPariToOrFromToken(
      MSXSwapChoseCryptoParam param, SwapTokenModel choseToken) {
    if (selectedChainId.value == 202599 || selectedChainId.value == 210000) {
      if (param.chainId == selectedChainId.value) {
        //过来的时候链路是juchain
        //juchain 选择from,to 要匹配对应的toToken fromToken
        SwapTokenModel fromOrToToken = (param.type == MSXSwapChoseCryptoType.from)
            ? param.fromToken!
            : param.toToken!;
        if (fromOrToToken.contractAddress == choseToken.contractAddress) {
          return const Tuple2(true, null);
        }
        final arr = findTokenArrayFromJuCoinTokenPairMap(
            selectedChainId.value, choseToken);
        if (arr.isNotEmpty) {
          SwapTokenModel toOrFromToken =
              (param.type == MSXSwapChoseCryptoType.from)
                  ? param.toToken!
                  : param.fromToken!;
          var toOrFromTokenContractAddress =
              toOrFromToken.contractAddress?.toLowerCase();
          // if (toOrFromTokenContractAddress == mainToken) {
          //   toOrFromTokenContractAddress =
          //       '0xb8cdb16bc2b64d42638e285a691973ff10078d8e';
          // }
          SwapTokenModel? token = arr.firstWhereOrNull((element) =>
              element.contractAddress == toOrFromTokenContractAddress);
          if (token == null) {
            //之前toOrFromToken 不在匹配列表里面 表示要匹配新的toToken
            return Tuple2(true, arr.first);
          }
          return const Tuple2(true, null);
        } else {
          //交易对没有找到该币种 表示不支持swap
          return const Tuple2(false, null);
        }
      } else {
        // 过来的时候链路不是juchain  选择fromToken, toToken 要匹配对应的toToken, fromToken
        final arr = findTokenArrayFromJuCoinTokenPairMap(
            selectedChainId.value, choseToken);
        if (arr.isNotEmpty) {
          SwapTokenModel? toOrFromtoken = arr.firstWhereOrNull((element) =>
              element.contractAddress != choseToken.contractAddress);
          if (toOrFromtoken != null) {
            //找到toOrFromToken
            return Tuple2(true, toOrFromtoken);
          }
          //交易对没有找到该币种 表示不支持swap
          return const Tuple2(false, null);
        } else {
          //交易对没有找到该币种 表示不支持swap
          return const Tuple2(false, null);
        }
      }
    }
    return const Tuple2(true, null);
  }

  //获取jucoin 币种对
  Future<void> requestJucoinTokenPairs(int chainId) async {
    try {
      MSXLoading.show();
      final list = await _repository.getJuchainTokenAllPairs(
          chainId: chainId, page: page.value, pageSize: 100);
      MSXLoading.dismiss();

      var map = {};
      var filerMap = {};
      List<SwapTokenModel> allTokens = [];
      ChainInfo? chainInfo =
          MSXChainService.ins.findChainInfoById(chainId: selectedChainId.value);
      if (choseType.value.type == MSXSwapChoseCryptoType.to &&
          chainInfo?.isJuChain == true) {
        allTokens.addAll(juChaintokenList);
      } else {
        allTokens.addAll(tokenList);
      }
      List<SwapTokenModel> pairsList = [];
      for (var pairModel in list) {
        final token0FromTokenList = allTokens.firstWhereOrNull(
            (element) => element.contractAddress == pairModel.token0);
        final token1FromTokenList = allTokens.firstWhereOrNull(
            (element) => element.contractAddress == pairModel.token1);
        final token0 = SwapTokenModel(
            decimals: pairModel.token0Decimal?.toString(),
            contractAddress: pairModel.token0,
            name: pairModel.token0Name,
            symbol: pairModel.token0Symbol,
            logoUrl: token0FromTokenList?.logoUrl,
            price: token0FromTokenList?.price,
            balance: token0FromTokenList?.balance);
        final token1 = SwapTokenModel(
            decimals: pairModel.token1Decimal.toString(),
            contractAddress: pairModel.token1,
            name: pairModel.token1Name,
            symbol: pairModel.token1Symbol,
            logoUrl: token1FromTokenList?.logoUrl,
            price: token1FromTokenList?.price,
            balance: token1FromTokenList?.balance);
        var key1 = '${chainId}-${token0.contractAddress?.toLowerCase()}';
        var key2 = '${chainId}-${token1.contractAddress?.toLowerCase()}';
        if (map[key1] == null) {
          map[key1] = [token1];
        } else {
          var arr = map[key1];
          arr.add(token1);
          map[key1] = arr;
        }
        if (map[key2] == null) {
          map[key2] = [token0];
        } else {
          var arr = map[key2];
          arr.add(token0);
          map[key2] = arr;
        }
        if (filerMap[key1] == null) {
          filerMap[key1] = token0;
          pairsList.add(token0);
        }

        if (filerMap[key2] == null) {
          filerMap[key2] = token1;
          pairsList.add(token1);
        }
      }

      juCoinTokenPairsMap.value = map;
    } catch (e) {
      MSXLoading.dismiss();
      XCMToast.error(e.toString());
    }
  }

  //获取jucoin链和其他链的okDex的所有token
  Future<void> requestOkDexAllTokens(bool isRefresh,
      {bool showLoading = false}) async {
    final currentWallet = MSXWeb3SwapService.ins.getCurrentWalletWallet();
    final address = currentWallet?.address;
    if (address == null) {
      return;
    }
    if (isRefresh || showLoading) {
      page.value = 1;
    } else {
      page.value = page.value + 1;
    }
    try {
      if (showLoading) {
        isRequesting.value = true;
        MSXLoading.show();
      }

      final allTokens = await _repository.getSwapAllTokens(
          chainId: selectedChainId.value,
          address: address,
          page: page.value,
          size: pageSize.value);
      ChainInfo? chainInfo =
          MSXChainService.ins.findChainInfoById(chainId: selectedChainId.value);
      if (page.value == 1) {
        if (choseType.value.type == MSXSwapChoseCryptoType.to &&
            chainInfo?.isJuChain == true) {
          juChaintokenList.clear();
        } else {
          tokenList.clear();
        }
      }
      if (refreshController.isRefresh) {
        refreshController.refreshCompleted();
      } else {
        if (allTokens.length < pageSize.value) {
          refreshController.loadNoData();
        } else {
          refreshController.loadComplete();
        }
      }

      if (showLoading) {
        MSXLoading.dismiss();
      }

      if (choseType.value.type == MSXSwapChoseCryptoType.to &&
          chainInfo?.isJuChain == true) {
        juChaintokenList.value = [...tokenList, ...allTokens];
      } else {
        tokenList.value = [...tokenList, ...allTokens];
        isRequesting.value = false;
      }
      if (page.value == 1) {
        Future.delayed(const Duration(milliseconds: 50), () {
          if (scrollController.hasClients) {
            scrollController.jumpTo(0.0);
          }
        });
      }
    } catch (e) {
      isRequesting.value = false;
      if (showLoading) {
        MSXLoading.dismiss();
      }
      if (refreshController.isRefresh) {
        refreshController.refreshCompleted();
      } else {
        refreshController.loadComplete();
      }
      XCMToast.error(e.toString());
    }
  }

  // 获取token的Balance列表
  Future<List<BalanceModel>> getTokenListInfo(
      List<String> tokenAddressList, int chainId) async {
    try {
      final address = await MSXWeb3AccountService.ins.getAddress();
      return await _repository.getTokenBalances(
          chainId: chainId.toString(),
          address: address,
          tokenAddressesList: tokenAddressList);
    } catch (e) {
      rethrow;
    }
  }
}
