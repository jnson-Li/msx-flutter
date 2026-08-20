import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_approve_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_dex_routes_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_exchange_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_swap_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_add_token_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_transaction_confirm.dart';
import 'package:on_chain/ethereum/src/models/transaction_receipt.dart'
    show TransactionReceipt;
import 'package:path/path.dart';
import 'package:tuple/tuple.dart';
import 'package:collection/collection.dart';
import 'package:wallet_core/crypto/web3_crypto.dart';
import 'package:web3dart/web3dart.dart' hide TransactionReceipt;

class MSXWeb3SwapHomeController extends MSXBaseController {
  RxInt chainId = 1.obs;
  RxString sendAmount = "0".obs;
  RxString slip = '0.3'.obs;
  RxInt slipSelectedIndex = 0.obs;
  Rx<SwapTokenModel> fromToken = SwapTokenModel().obs;
  Rx<SwapTokenModel> toToken = SwapTokenModel().obs;

  Rx<SwapDexRoutesModel?> quoteModel = SwapDexRoutesModel().obs;

  RxString fromNativeTokenAmount = '0'.obs;
  RxString toNativeTokenAmount = '0'.obs;

  RxString currentWalletAddress = ''.obs;
  RxString routerAddress = ''.obs;

  Rx<bool> isBalanceEnought = true.obs;

  Rx<bool> switchExchangeRate = false.obs;
  RxString inputAmount = '0.00'.obs;
  RxString receiveAmount = '0.00'.obs;

  bool get isMainCoin =>
      fromToken.value.contractAddress?.toLowerCase() == mainToken;
  RxString swapData = ''.obs;
  MSXWeb3WalletRepository _repository = MSXWeb3WalletRepository();

  final TextEditingController payController = TextEditingController();
  final FocusNode payFocusNode = FocusNode();

  final TextEditingController receiveController = TextEditingController();
  final FocusNode receiveFocusNode = FocusNode();
  final RxString amountErrorMsg = ''.obs;
  final RxBool gasFeeInsufficient = false.obs;
  Rx<bool> isRequestingQuote = false.obs;
  Rx<bool> isSwaping = false.obs;
  Rx<bool> isClickMaxAndCalEstimateGas = false.obs;
  final Map<int, BigInt> gasPriceMap = {};
  final Map<int, BigInt> nativeBalanceMap = {};

  final Rx<bool> swapConfirmDialogShow = false.obs;

  Rx<bool> addTokenShowLoading = false.obs;

  Timer? _debounce;
  CancelToken? _cancelToken;
  setDefaultTokenPairList() {
    var defaultTokenPairList = getDefaultTokenPairList();
    final tempFromTokenDic = defaultTokenPairList.firstWhere(
        (element) =>
            element['chainId'] == chainId.value && element['swapOn'] == true,
        orElse: () {
      chainId.value = defaultTokenPairList.first['chainId'];
      return defaultTokenPairList.first;
    });
    final tempFromToken = tempFromTokenDic['fromToken'];
    setFromToken(tempFromToken);
    final tempToTokenDic = defaultTokenPairList.firstWhere(
        (element) =>
            element['chainId'] == chainId.value && element['swapOn'] == true,
        orElse: () => defaultTokenPairList.first);
    final tempToToken = tempToTokenDic['toToken'];
    setToToken(tempToToken);
    quoteModel.value = SwapDexRoutesModel();
    payControllerSetText('');
  }

  SwapTokenModel? findDefaultTokenPairFromToken() {
    var defaultTokenPairList = getDefaultTokenPairList();
    final tempFromTokenDic = defaultTokenPairList.firstWhere(
        (element) =>
            element['chainId'] == chainId.value && element['swapOn'] == true,
        orElse: () => defaultTokenPairList.first);
    final tempFromToken = tempFromTokenDic['fromToken'];
    return tempFromToken;
  }

  SwapTokenModel? findDefaultTokenPairToToken() {
    var defaultTokenPairList = getDefaultTokenPairList();
    final tempToTokenDic = defaultTokenPairList.firstWhere(
        (element) =>
            element['chainId'] == chainId.value && element['swapOn'] == true,
        orElse: () => defaultTokenPairList.first);
    final tempToToken = tempToTokenDic['toToken'];
    return tempToToken;
  }

  int inputDisplayDecimal(
      {required SwapTokenModel token, required int chainId}) {
    /** 输入框:BNB链和ETH链最大都是12位 */
    return (token.decimals?.toInt() ?? 12) < 12
        ? (token.decimals?.toInt() ?? 12)
        : 12;
  }

  payControllerAndReciveControllerTextSetZero() {
    quoteModel.value = SwapDexRoutesModel();
    payControllerSetText('');
    receiveControllerSetText('');
  }

  switchWallet() {
    final switchCurrentWalletAddress =
        MSXWeb3SwapService.ins.getCurrentWalletWallet()?.address ?? '';
    if (currentWalletAddress.value != switchCurrentWalletAddress) {
      currentWalletAddress.value = switchCurrentWalletAddress;
      final fToken = fromToken.value;
      fromToken.value = fToken.copyWith(balance: null);
      final tToken = toToken.value.copyWith(balance: null);
      setToToken(tToken);
      nativeBalanceMap.clear();
      requestOkDexAllTokens();
      quoteFromTokenBalanceAndFromNativeTokenBalance(isRefresh: true);
      quoteToTokenBalance(isRefresh: true);
    }
  }

  int findDefaultTokenPairToTokenChainId() {
    var defaultTokenPairList = getDefaultTokenPairList();
    final tempToTokenDic = defaultTokenPairList.firstWhere(
        (element) => element['chainId'] == chainId.value,
        orElse: () => defaultTokenPairList.first);
    final defaultTokenPairtToTokenChainId = tempToTokenDic['chainId'];
    return defaultTokenPairtToTokenChainId;
  }

  Future<void> requestOkDexAllTokens() async {
    final currentWallet = MSXWeb3SwapService.ins.getCurrentWalletWallet();
    final address = currentWallet?.address;
    if (address == null) {
      return;
    }
    try {
      final allTokens = await _repository.getSwapAllTokens(
          chainId: chainId.value, address: address, page: 1, size: 15);
      final fromTokenInList = allTokens.firstWhere(
          (e) => e.contractAddress == fromToken.value.contractAddress,
          orElse: () => fromToken.value);
      if (fromTokenInList.price != null) {
        final fToken = fromToken.value;
        fromToken.value = fToken.copyWith(
          balance: fromTokenInList.balance,
          price: fromTokenInList.price,
        );
      }
    } catch (e) {}
  }

  setFromToken(SwapTokenModel token) {
    gasFeeInsufficient.value = false;
    fromToken.value = token;
    quoteFromTokenBalanceAndFromNativeTokenBalance();
  }

  //设置fromToken or toToken 时，需要更新chainId
  setChainIdFromTokenOrToToken(int chainIdInput, SwapTokenModel? fromTokenInput,
      SwapTokenModel? toTokenInput) {
    var sameChainId = true;
    if (chainIdInput != chainId.value) {
      chainId.value = chainIdInput;
      sameChainId = false;
    }

    if (toTokenInput != null) {
      if (fromTokenInput != null) {
        setFromToken(fromTokenInput);
      }
      setToToken(toTokenInput);
    } else {
      if (!sameChainId) {
        if (fromTokenInput != null) {
          setFromToken(fromTokenInput);
        }
        var tokenPairToToken = findDefaultTokenPairToToken();
        if (fromTokenInput?.contractAddress?.toLowerCase() ==
            tokenPairToToken?.contractAddress?.toLowerCase()) {
          tokenPairToToken = findDefaultTokenPairFromToken();
        }
        if (tokenPairToToken != null) {
          setToToken(tokenPairToToken);
        }
      } else {
        if (fromTokenInput?.contractAddress?.toLowerCase() ==
            toToken.value.contractAddress?.toLowerCase()) {
          exchangeToken();
        } else {
          if (fromTokenInput != null &&
              (fromTokenInput.contractAddress?.toLowerCase() !=
                  fromToken.value.contractAddress?.toLowerCase())) {
            setFromToken(fromTokenInput);
          }
        }
      }
    }
  }

  choseBalancePercent(num percent) {
    final amount = (Decimal.parse(fromToken.value.balance ?? '0') *
            Decimal.parse('$percent'))
        .toStringAsFixed(inputDisplayDecimal(
            token: fromToken.value,
            chainId: chainId.value)); //fromToken.value.decimals?.toInt() ?? 18
    if (percent == 1) {
      doClickMaxBalance();
      return;
    }
    payControllerSetText(amount);
  }

  //计算预估gas
  Future<Decimal?> calEstimateGas({bool isRefresh = false}) async {
    try {
      ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
      if (chainInfo == null) {
        return null;
      }
      if (quoteModel.value?.fromTokenAmount == null) {
        final realAmount = Decimal.parse(fromToken.value.balance ?? '0')
            .shift(fromToken.value.decimals?.toInt() ?? 18);
        if (realAmount > Decimal.zero) {
          await requestQuote(realAmount.toString());
        }
      }

      if (quoteModel.value?.fromTokenAmount != null) {
        // if (quoteModel.value?.fromToken?.tokenContractAddress?.toLowerCase() ==
        //         fromToken.value.contractAddress?.toLowerCase() &&
        //     (fromToken.value.contractAddress?.isNotEmpty == true)) {
        BigInt gasPrice;
        if (gasPriceMap[chainId.value] == null || isRefresh) {
          gasPrice = await MSXOnChainEvm().getGasPrice(chainInfo.chain);
          gasPriceMap[chainId.value] = gasPrice;
        } else {
          gasPrice = gasPriceMap[chainId.value]!;
        }
        final gasFee = Decimal.parse(quoteModel.value?.estimateGasFee ?? '0') *
            Decimal.fromBigInt(gasPrice) *
            Decimal.parse("1.2") *
            Decimal.parse(chainInfo.isL2Chain ? '2.0' : "1.2");
        BigInt nativeBalance;
        if (nativeBalanceMap[chainId.value] == null || isRefresh) {
          nativeBalance = await MSXOnChainEvm()
              .getBalance(chainInfo.chain, currentWalletAddress.value);
          nativeBalanceMap[chainId.value] = nativeBalance;
        } else {
          nativeBalance = nativeBalanceMap[chainId.value]!;
        }
        fromNativeTokenAmount.value = nativeBalance.toString();
        gasFeeInsufficient.value =
            gasFee > Decimal.parse(fromNativeTokenAmount.value);
        return gasFee;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  //对调fromToken和toToken
  exchangeToken() {
    SwapTokenModel tempToken = fromToken.value;
    setFromToken(toToken.value);
    setToToken(tempToken);
    final tempReceiveAmount = Decimal.parse(
                receiveAmount.value.isNotEmpty ? receiveAmount.value : '0.00') >
            Decimal.zero
        ? Decimal.parse(receiveAmount.value).toStringAsFixed(18)
        : '0.00';
    final tempPaymentAmount = Decimal.parse(
                inputAmount.value.isNotEmpty ? inputAmount.value : '0.00') >
            Decimal.zero
        ? Decimal.parse(
                inputAmount.value.isNotEmpty ? inputAmount.value : '0.00')
            .toStringAsFixed(18)
        : '0.00';
    receiveControllerSetText(tempPaymentAmount);
    payControllerSetText(tempReceiveAmount);
  }

  //查询fromToken的余额以及主币的余额
  quoteFromTokenBalanceAndFromNativeTokenBalance(
      {bool isRefresh = false, BuildContext? context}) {
    final contractAddress =
        fromToken.value.contractAddress?.toLowerCase() ?? '';
    ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
    if (chainInfo == null) {
    }
    try {
      if (fromToken.value.balance == null || isRefresh) {
        requestTokenBalance([contractAddress]).then((res) async {
          if (res.isNotEmpty) {
            final model = res.first.assetDetail.firstWhere(
                (e) => e.tokenAddress?.toLowerCase() == contractAddress);
            final nativeTokenmodel = res.first.assetDetail
                .firstWhere((e) => e.tokenAddress?.toLowerCase() == mainToken);
            if (model != null &&
                model.tokenBalance != null &&
                nativeTokenmodel != null &&
                nativeTokenmodel.tokenBalance != null) {
              if (contractAddress ==
                      fromToken.value.contractAddress?.toLowerCase() &&
                  chainInfo!.chainId == chainId.value) {
                fromToken.value = fromToken.value
                    .copyWith(balance: model?.tokenBalance ?? '0');
                fromNativeTokenAmount.value =
                    Decimal.parse(nativeTokenmodel?.tokenBalance ?? '0')
                        .shift(nativeTokenmodel?.tokenDecimal ?? 18)
                        .toString();
                nativeBalanceMap[chainId.value] =
                    Decimal.parse(nativeTokenmodel?.tokenBalance ?? '0')
                        .shift(nativeTokenmodel?.tokenDecimal ?? 18)
                        .toBigInt();
                balanceIsEnought(inputAmount.value, context: context);
              }
            } else {
              final tuple = await rpcRequestTokenBalanceAndNativeTokenBalance(
                  fromToken.value);
              if (contractAddress ==
                      fromToken.value.contractAddress?.toLowerCase() &&
                  chainInfo!.chainId == chainId.value) {
                fromToken.value =
                    fromToken.value.copyWith(balance: tuple.item1);
                fromNativeTokenAmount.value = tuple.item2;
                nativeBalanceMap[chainId.value] =
                    Decimal.parse(tuple.item2).toBigInt();
                balanceIsEnought(inputAmount.value, context: context);
              }
            }
          } else {
            final tuple = await rpcRequestTokenBalanceAndNativeTokenBalance(
                fromToken.value);
            if (contractAddress ==
                    fromToken.value.contractAddress?.toLowerCase() &&
                chainInfo!.chainId == chainId.value) {
              fromToken.value = fromToken.value.copyWith(balance: tuple.item1);
              fromNativeTokenAmount.value = tuple.item2;
              nativeBalanceMap[chainId.value] =
                  Decimal.parse(tuple.item2).toBigInt();
              balanceIsEnought(inputAmount.value, context: context);
            }
          }
        });
      } else {
        balanceIsEnought(inputAmount.value, context: context);
      }
    } catch (e) {
      rpcRequestTokenBalanceAndNativeTokenBalance(fromToken.value)
          .then((tuple) {
        if (contractAddress == fromToken.value.contractAddress?.toLowerCase() &&
            chainInfo!.chainId == chainId.value) {
          fromToken.value = fromToken.value.copyWith(balance: tuple.item1);
          fromNativeTokenAmount.value = tuple.item2;
          nativeBalanceMap[chainId.value] =
              Decimal.parse(tuple.item2).toBigInt();
          balanceIsEnought(inputAmount.value, context: context);
        }
      });
    }
  }

  Future<Tuple2<String, String>> rpcRequestTokenBalanceAndNativeTokenBalance(
      SwapTokenModel token) async {
    try {
      ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
      if (chainInfo == null) {
        return Tuple2('0', '0');
      }
      final nativeBalanceValue = await MSXOnChainEvm()
          .getBalance(chainInfo.chain, currentWalletAddress.value);
      final tokenValueStr = Decimal.fromBigInt(nativeBalanceValue)
          .shift(-(token.decimals?.toInt() ?? 18))
          .toString();
      if (token.contractAddress?.toLowerCase() == mainToken) {
        return Tuple2(tokenValueStr, nativeBalanceValue.toString());
      } else {
        final tokenBalance = await MSXOnChainEvm().getTokenBalance(chainInfo.chain,
            currentWalletAddress.value, token.contractAddress ?? '');
        final tokenValueStr = Decimal.fromBigInt(tokenBalance)
            .shift(-(token.decimals?.toInt() ?? 18))
            .toString();
        return Tuple2(tokenValueStr, nativeBalanceValue.toString());
      }
    } catch (e) {
      rethrow;
    }
  }

  requestTokenBalance(List<String> tokenAddressesList) async {
    return await _repository.getTokenBalances(
        chainId: chainId.value.toString(),
        address: currentWalletAddress.value,
        tokenAddressesList: tokenAddressesList);
  }

  setToToken(SwapTokenModel token) {
    gasFeeInsufficient.value = false;
    toToken.value = token;
    quoteToTokenBalance();
  }

  quoteToTokenBalance({bool isRefresh = false}) {
    final contractAddress = toToken.value.contractAddress?.toLowerCase() ?? '';
    ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
    if (chainInfo == null) {
      return;
    }
    try {
      if (toToken.value.balance == null || isRefresh) {
        requestTokenBalance([contractAddress]).then((res) async {
          if (res.isNotEmpty) {
            final model = res.first.assetDetail.firstWhere(
                (e) => e.tokenAddress?.toLowerCase() == contractAddress);
            final nativeTokenmodel = res.first.assetDetail
                .firstWhere((e) => e.tokenAddress?.toLowerCase() == mainToken);
            if (model != null && model.tokenBalance != null) {
              if (contractAddress ==
                      toToken.value.contractAddress?.toLowerCase() &&
                  chainInfo.chainId == chainId.value) {
                toToken.value =
                    toToken.value.copyWith(balance: model?.tokenBalance ?? '0');
                if (nativeTokenmodel?.tokenBalance != null) {
                  fromNativeTokenAmount.value =
                      Decimal.parse(nativeTokenmodel?.tokenBalance ?? '0')
                          .shift(nativeTokenmodel?.tokenDecimal ?? 18)
                          .toString();
                  nativeBalanceMap[chainId.value] =
                      Decimal.parse(nativeTokenmodel?.tokenBalance ?? '0')
                          .shift(nativeTokenmodel?.tokenDecimal ?? 18)
                          .toBigInt();
                }
              }
            } else {
              final tuple = await rpcRequestTokenBalanceAndNativeTokenBalance(
                  toToken.value);
              if (contractAddress ==
                      toToken.value.contractAddress?.toLowerCase() &&
                  chainInfo.chainId == chainId.value) {
                toToken.value = toToken.value.copyWith(balance: tuple.item1);
                fromNativeTokenAmount.value = tuple.item2;
                nativeBalanceMap[chainId.value] =
                    Decimal.parse(tuple.item2).toBigInt();
              }
            }
          } else {
            final tuple = await rpcRequestTokenBalanceAndNativeTokenBalance(
                toToken.value);
            if (contractAddress ==
                    toToken.value.contractAddress?.toLowerCase() &&
                chainInfo.chainId == chainId.value) {
              toToken.value = toToken.value.copyWith(balance: tuple.item1);
              fromNativeTokenAmount.value = tuple.item2;
              nativeBalanceMap[chainId.value] =
                  Decimal.parse(tuple.item2).toBigInt();
            }
          }
        });
      }
    } catch (e) {
      rpcRequestTokenBalanceAndNativeTokenBalance(toToken.value).then((tuple) {
        if (contractAddress == toToken.value.contractAddress?.toLowerCase() &&
            chainInfo.chainId == chainId.value) {
          toToken.value = toToken.value.copyWith(balance: tuple.item1);
          fromNativeTokenAmount.value = tuple.item2;
          nativeBalanceMap[chainId.value] =
              Decimal.parse(tuple.item2).toBigInt();
        }
      });
    }
  }

  //计算余额是否足够
  balanceIsEnought(String inputAmount, {BuildContext? context}) {
    var tempInputAmount;
    if (inputAmount.isEmpty) {
      tempInputAmount = '0';
    } else {
      tempInputAmount = inputAmount;
    }
    final inputAmountDecimal = Decimal.parse(tempInputAmount);
    if (inputAmountDecimal == Decimal.zero) {
      if (swapConfirmDialogShow.value) {
        if (context?.mounted ?? false) {
          Navigator.pop(context!);
        }
      }
      quoteModel.value = SwapDexRoutesModel();
    }
    final fromTokenBalanceDecimal =
        Decimal.parse(fromToken.value.balance ?? '0');
    bool isEnought = (inputAmountDecimal <= fromTokenBalanceDecimal) &&
        (fromTokenBalanceDecimal > Decimal.zero);
    isBalanceEnought.value = isEnought;
  }

  //输入金额是否大于0
  bool inputAmountGtZero() {
    return Decimal.parse(inputAmount.value) > Decimal.zero;
  }

  List<Map<String, dynamic>> getDefaultTokenPairList() {
    return [
      {
        "chainId": 1,
        "fromToken": SwapTokenModel(
          decimals: '18',
          contractAddress: '0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE',
          logoUrl: 'https://static.okx.com/cdn/wallet/logo/ETH-20220328.png',
          name: "Ethereum",
          symbol: "ETH",
        ),
        "toToken": SwapTokenModel(
          decimals: '6',
          contractAddress: '0xdac17f958d2ee523a2206206994597c13d831ec7',
          logoUrl:
              "https://static.okx.com/cdn/web3/currency/token/large/137-0x1e4a5963abfd975d8c9021ce480b42188849d41d-107/type=default_90_0?v=1756972620170",
          name: "Tether USD",
          symbol: "USDT",
        ),
        "swapOn": true,
      },
      {
        "chainId": 210000,
        "fromToken": SwapTokenModel(
          decimals: '18',
          contractAddress: '0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE',
          logoUrl: 'https://static.okx.com/cdn/wallet/logo/ETH-20220328.png',
          name: "Ju",
          symbol: "Ju",
        ),
        "toToken": SwapTokenModel(
          decimals: '18',
          contractAddress: '0x9501b01323396b4d36458e17d658eae1d3d12400',
          logoUrl:
              "https://static.okx.com/cdn/web3/currency/token/large/137-0x1e4a5963abfd975d8c9021ce480b42188849d41d-107/type=default_90_0?v=1756972620170",
          name: "KEY",
          symbol: "KEY",
        ),
        "swapOn": false,
      },
      {
        "chainId": 202599,
        "fromToken": SwapTokenModel(
          decimals: '18',
          contractAddress: '0xeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          logoUrl:
              'https://storage.jucoin.online/1/currency/1d65fee7-d667-460b-909c-10ad131f4955-1737703580114.png',
          name: "JuChain",
          symbol: "Ju",
        ),
        "toToken": SwapTokenModel(
            decimals: '18',
            contractAddress: '0x1d182ec75ed970b67d7f587f85e04c5f3c22dea8',
            logoUrl:
                "https://storage.webstatic.cc/web3/images/token/1753352725567/256x256.svg",
            name: "USDT",
            symbol: "USDT",
            price: "0.0"),
        "swapOn": false,
      },
      {
        "chainId": 56,
        "fromToken": SwapTokenModel(
            decimals: '18',
            contractAddress: '0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE',
            logoUrl: "https://static.okx.com/cdn/wallet/logo/bnb_5000_new.png",
            name: "BNB Chain",
            symbol: "BNB"),
        "toToken": SwapTokenModel(
          decimals: '18',
          contractAddress: '0x55d398326f99059ff775485246999027b3197955',
          logoUrl:
              "https://static.okx.com/cdn/web3/currency/token/large/137-0x1e4a5963abfd975d8c9021ce480b42188849d41d-107/type=default_90_0?v=1756972620170",
          name: "Tether USD",
          symbol: "USDT",
        ),
        "swapOn": true,
      }
    ];
  }

  //切换兑换率
  doSwitchExchangeRate() {
    switchExchangeRate.value = !switchExchangeRate.value;
  }

  //获取兑换率
  String getExchangeRate() {
    if (quoteModel.value?.fromTokenAmount == null) {
      return '--';
    }
    final toTokenAmount = Decimal.parse(quoteModel.value!.toTokenAmount ?? '1')
        .shift(-(toToken.value.decimals?.toInt() ?? 18));
    if (toTokenAmount == Decimal.zero) {
      return '--';
    }
    final fromTokenAmount =
        Decimal.parse(quoteModel.value!.fromTokenAmount ?? '1')
            .shift(-(fromToken.value.decimals?.toInt() ?? 18));
    String rate;
    if (switchExchangeRate.value) {
      rate = (fromTokenAmount / toTokenAmount).toDouble().toString();
    } else {
      rate = (toTokenAmount / fromTokenAmount).toDouble().toString();
    }

    var formattedRate =
        MSXNumberUtils.truncateFractionDigits(value: rate, nonZeroDigits: 2);
    // if (switchExchangeRate.value) {
    //   formattedRate =
    //       MSXNumberUtils.truncateFractionDigits(value: rate, nonZeroDigits: 2);
    // } else {
    //   formattedRate = MSXNumberUtils.formatNumberWithFullInt(rate,
    //       maxDecimals: toToken.value.decimals?.toInt() ?? 18);
    // }
    return switchExchangeRate.value
        ? '1 ${toToken.value.symbol ?? ''} ≈ ${formattedRate} ${fromToken.value.symbol}'
        : '1 ${fromToken.value.symbol ?? ''} ≈ ${formattedRate} ${toToken.value.symbol}';
  }

  payControllerSetText(String amount) {
    var realAmount = MSXNumberUtils.formatNumberWithFullInt(
        amount.isEmpty ? '0.00' : amount,
        maxDecimals: inputDisplayDecimal(
            token: fromToken.value, chainId: chainId.value));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      payController.text = realAmount;
      inputAmount.value = realAmount; //amount.isEmpty ? '0.00' : amount;
    });
  }

  receiveControllerSetText(String amount) {
    var realAmount = MSXNumberUtils.formatNumberWithFullInt(
        amount.isEmpty ? '0.00' : amount,
        maxDecimals:
            inputDisplayDecimal(token: toToken.value, chainId: chainId.value));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      receiveAmount.value = realAmount;
      receiveController.text = realAmount;
      // payController.value = TextEditingValue(
      //   text: amount,
      //   selection: TextSelection.collapsed(offset: amount.length),
      // );
    });
  }

  //debounce询价
  debounceQuote({bool isRefresh = false}) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      var realAmount =
          Decimal.parse(inputAmount.value.isEmpty ? '0.00' : inputAmount.value)
              .shift(fromToken.value.decimals?.toInt() ?? 18);
      if (realAmount == Decimal.zero) {
        receiveControllerSetText('0.00');
        return;
      }
      requestQuote(realAmount.toString(), isRefresh: isRefresh).then((_) {
        if (Decimal.parse(
                inputAmount.value.isEmpty ? '0.00' : inputAmount.value) ==
            Decimal.zero) {
          receiveControllerSetText('0.00');
          return;
        }
        var realReceiveAmount =
            Decimal.parse(quoteModel.value?.toTokenAmount ?? '0.00')
                .shift(-(toToken.value.decimals?.toInt() ?? 18))
                .toString();
        receiveControllerSetText(realReceiveAmount);
      });
    });
  }

  Future<void> noDelayQuoteRequest() async {
    var realAmount =
        Decimal.parse(inputAmount.value.isEmpty ? '0.00' : inputAmount.value)
            .shift(fromToken.value.decimals?.toInt() ?? 18);
    if (realAmount == Decimal.zero) {
      receiveControllerSetText('0.00');
      return;
    }
    await requestQuote(realAmount.toString(), isRefresh: true);
    if (Decimal.parse(inputAmount.value.isEmpty ? '0.00' : inputAmount.value) ==
        Decimal.zero) {
      receiveControllerSetText('0.00');
      return;
    }
    var realReceiveAmount =
        Decimal.parse(quoteModel.value?.toTokenAmount ?? '0.00')
            .shift(-(toToken.value.decimals?.toInt() ?? 18))
            .toString();
    receiveControllerSetText(realReceiveAmount);
  }

  //点击最大金额
  doClickMaxBalance() async {
    final fromTokenBalanceDecimal =
        Decimal.parse(fromToken.value.balance ?? '0');
    if (isMainCoin) {
      if (fromTokenBalanceDecimal == Decimal.zero) {
        payControllerSetText("0.00");
        return;
      }
      isClickMaxAndCalEstimateGas.value = true;
      final gasFee = await calEstimateGas();
      isClickMaxAndCalEstimateGas.value = false;
      if (gasFee != null) {
        final fromTokenBalanceSubGasFee =
            Decimal.parse(fromToken.value.balance ?? '0.00')
                    .shift(fromToken.value.decimals?.toInt() ?? 18) -
                gasFee;
        if (fromTokenBalanceSubGasFee <= Decimal.zero) {
          payControllerSetText('0.00');
        } else {
          final fromTokenBalanceSubGasFeeStr = fromTokenBalanceSubGasFee
              .shift(-(fromToken.value.decimals?.toInt() ?? 18))
              .toString();
          payControllerSetText(fromTokenBalanceSubGasFeeStr);
        }
      } else {
        final maxBalanace = fromTokenBalanceDecimal * Decimal.parse('0.9');
        payControllerSetText(maxBalanace.toString());
      }
    } else {
      payControllerSetText(fromTokenBalanceDecimal.toString());
    }
  }

  //卖出数量以及价格
  String getSellAmountAndPrice() {
    if (quoteModel.value?.fromTokenAmount == null) {
      return '--';
    }
    final fromTokenAmount =
        Decimal.parse(quoteModel.value!.fromTokenAmount ?? '1')
            .shift(-(fromToken.value.decimals?.toInt() ?? 18));
    final totalPrice =
        (fromTokenAmount * Decimal.parse(fromToken.value.price ?? '0'))
            .toStringAsFixed(2);
    if (Decimal.parse(fromToken.value.price ?? '0') == Decimal.zero ||
        Decimal.parse(toToken.value.price ?? '0') == Decimal.zero) {
      return '${fromTokenAmount.toString()} ${fromToken.value.symbol ?? ''}';
    }
    return '${fromTokenAmount.toString()} ${fromToken.value.symbol ?? ''} (\$${totalPrice})';
  }

  //得到数量以及价格
  String getReceiveAmountAndPrice() {
    if (quoteModel.value?.fromTokenAmount == null) {
      return '--';
    }
    final toTokenAmount = Decimal.parse(quoteModel.value!.toTokenAmount ?? '1')
        .shift(-(toToken.value.decimals?.toInt() ?? 18));
    final totalPrice =
        (toTokenAmount * Decimal.parse(toToken.value.price ?? '0'))
            .toStringAsFixed(2);
    if (Decimal.parse(fromToken.value.price ?? '0') == Decimal.zero ||
        Decimal.parse(toToken.value.price ?? '0') == Decimal.zero) {
      return '${toTokenAmount.toString()} ${toToken.value.symbol ?? ''}';
    }
    final decimal = (toToken.value.decimals?.toInt() ?? 18) < 8
        ? (toToken.value.decimals?.toInt() ?? 18)
        : 8;
    return '${toTokenAmount.toStringAsFixed(decimal)} ${toToken.value.symbol ?? ''} (\$${totalPrice})';
  }

  //最小获得数量计算
  String minObtainedAmount(String slip) {
    if (quoteModel.value?.fromTokenAmount == null) {
      return '--';
    }
    final toTokenAmount = Decimal.parse(quoteModel.value!.toTokenAmount ?? '1')
        .shift(-(toToken.value.decimals?.toInt() ?? 18));

    final minObtainedAmountStr = (toTokenAmount *
            ((Decimal.parse('100') - Decimal.parse(slip)).shift(-2)))
        .toString();

    final realMinObtainedAmountStr = MSXNumberUtils.formatNumberWithFullInt(
        minObtainedAmountStr,
        maxDecimals: (toToken.value.decimals?.toInt() ?? 8) < 8
            ? (toToken.value.decimals?.toInt() ?? 8)
            : 8);

    return realMinObtainedAmountStr + " ${toToken.value.symbol ?? ''}";
  }

  delayedRefreshBalance({BuildContext? context}) {
    payControllerAndReciveControllerTextSetZero();
    Future.delayed(Duration(milliseconds: 200), () {
      //刷新余额
      quoteFromTokenBalanceAndFromNativeTokenBalance(
          isRefresh: true, context: context);
      quoteToTokenBalance(isRefresh: true);
    });
  }

  //查询swap链上状态并进行余额刷新
  checkOnChainSwapStatusAndRefreshBalance(
      String swapTxhash, BuildContext context) async {
    TransactionReceipt? swapReceipt = await MSXWeb3SwapService.ins
        .getGetTransactionReceipt(chainId: chainId.value, txHash: swapTxhash);
    if (swapReceipt != null) {
      //刷新余额
      quoteFromTokenBalanceAndFromNativeTokenBalance(
          isRefresh: true, context: context);
      quoteToTokenBalance(isRefresh: true);
    }
  }

  //swap需要执行的步骤
  swapStep(BuildContext context) async {
    isSwaping.value = true;
    var amount = payController.text;
    if (amount.isEmpty) {
      isSwaping.value = false;
      return;
    }

    Decimal? gasFee = await calEstimateGas(isRefresh: true);
    if (gasFeeInsufficient.value) {
      isSwaping.value = false;
      XCMToast.error(context.l10n().web3_gas_fee_insufficient);
      Navigator.of(context).pop();
      return;
    }

    await noDelayQuoteRequest();
    var fromTokenAmountStr =
        (Decimal.parse(amount).shift(fromToken.value.decimals?.toInt() ?? 18))
            .toString();
    var toTokenAmountStr = quoteModel.value!.toTokenAmount ?? '0';
    try {
      if (isMainCoin) {
        if (gasFee != null) {
          // 剩余的主币的数量
          final surPlusNativeBalance =
              Decimal.parse(fromToken.value.balance ?? '0.00')
                      .shift(fromToken.value.decimals?.toInt() ?? 18) -
                  Decimal.parse(fromTokenAmountStr);
          if (gasFee > surPlusNativeBalance) {
            //gasFee 如果大于剩余的主币的数量  就需要在转账的数量中减去应该付的(gasFee与剩余主币的差值) 也就是需要补的gas费的数量
            final needGasFeeDelta =
                (gasFee - surPlusNativeBalance); // 需要补的gas费的数量
            // 转账的数量需要减去需要补的gas费的数量 才是真正可以转出去的
            fromTokenAmountStr =
                (Decimal.parse(fromTokenAmountStr) - needGasFeeDelta)
                    .toString();
          }
        }
        final swapTxhash = await excuteSwap(
            context, null, fromTokenAmountStr, toTokenAmountStr, isMainCoin);
        isSwaping.value = false;
        XCMToast.success(context.l10n().web3_send_success);
        Navigator.of(context).pop();
        delayedRefreshBalance(context: context);
        if (swapTxhash != null) {
          checkOnChainSwapStatusAndRefreshBalance(swapTxhash, context);
        }
      } else {
        ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
        if (chainInfo == null) {
          return;
        }
        SwapApproveModel? model = await requestTxApprove(fromTokenAmountStr);
        if (model != null) {
          if (model.allowance != null) {
            final allowanceDecimal = Decimal.parse(model.allowance ?? '0');
            final fromTokenAmountDecimal = Decimal.parse(fromTokenAmountStr);
            if (allowanceDecimal < fromTokenAmountDecimal) {
              //需要授权
              final tokenContractAddress =
                  fromToken.value.contractAddress ?? '';
              final spender = model.dexContractAddress ?? '';
              final gasLimit = (Decimal.parse(model.gasLimit ?? "100000") *
                      Decimal.parse('2'))
                  .toString();
              String? gasPrice = model.gasPrice;
              if (gasPrice == null) {
                final gasPriceBigInt =
                    await MSXOnChainEvm().getGasPrice(chainInfo.chain);
                gasPrice = gasPriceBigInt.toString();
              }

              var nonce = await MSXOnChainEvm()
                  .getNonce(chainInfo.chain, currentWalletAddress.value);
              String? priKey;
              final maxAmount =
                  '115792089237316195423570985008687907853269984665640564039457584007913129639935';
              if (allowanceDecimal > Decimal.zero &&
                  allowanceDecimal != Decimal.parse(maxAmount)) {
                //取消授权
                final tuple = await MSXWeb3SwapService.ins.approve(
                    context: context,
                    chainId: chainId.value,
                    tokenContractAddress: tokenContractAddress,
                    spender: spender,
                    value: '0',
                    gasLimit: gasLimit,
                    gasPrice: gasPrice,
                    nonce: nonce.toString());
                priKey = tuple.item2;
              }
              if (priKey != null) {
                nonce = nonce + 1;
              }

              final tuple2 = await MSXWeb3SwapService.ins.approve(
                  context: context,
                  chainId: chainId.value,
                  tokenContractAddress: tokenContractAddress,
                  spender: spender,
                  value: maxAmount,
                  gasLimit: gasLimit,
                  gasPrice: gasPrice,
                  nonce: nonce.toString(),
                  priKey: priKey);
              final approveHash = tuple2.item1;
              // tuple2.item1
              TransactionReceipt? receipt = await MSXWeb3SwapService.ins
                  .getGetTransactionReceipt(
                      chainId: chainId.value, txHash: approveHash!);
              if (receipt == null || (receipt.status == false)) {
                isSwaping.value = false;
                XCMToast.message(context.l10n().web3_error_501);
                return;
              }

              //授权成功 执行swap
              final swapTxhash = await excuteSwap(context, tuple2.item2,
                  fromTokenAmountStr, toTokenAmountStr, isMainCoin);
              isSwaping.value = false;
              XCMToast.success(context.l10n().web3_send_success);
              Navigator.of(context).pop();
              delayedRefreshBalance(context: context);
              if (swapTxhash != null) {
                checkOnChainSwapStatusAndRefreshBalance(swapTxhash, context);
              }
            } else {
              //不需要授权 执行swap
              final swapTxhash = await excuteSwap(context, null,
                  fromTokenAmountStr, toTokenAmountStr, isMainCoin);
              isSwaping.value = false;
              XCMToast.success(context.l10n().web3_send_success);
              Navigator.of(context).pop();
              delayedRefreshBalance(context: context);
              if (swapTxhash != null) {
                checkOnChainSwapStatusAndRefreshBalance(swapTxhash, context);
              }
            }
          }
        }
      }
    } catch (e) {
      isSwaping.value = false;
      if (e is TimeoutException) {
        XCMToast.error(context.l10n().c2c_time_out);
        return;
      }
      if (e is FlutterError) {
        return;
      }
      if (e == 'gasFeeInsufficient') {
        XCMToast.error(context.l10n().web3_gas_fee_insufficient);
        Navigator.of(context).pop();
        return;
      }
      if (e == 'commit failed') {
        XCMToast.error(context.l10n().web3_error_501);
        Navigator.of(context).pop();
        return;
      }
      if (e is MSXJCBizError) {
        if (e.message == 'TOKEN_MANAGEMENT_MAX_LIMIT') {
          if (swapConfirmDialogShow.value) {
            Navigator.pop(context);
          }
          MSXCommonDialogWidget.show(
            context: context,
            child: Obx(
              () => MSXSwapAddTokenWidget(
                btnEnable: !addTokenShowLoading.value,
                showLoading: addTokenShowLoading.value,
                tokenSymbol: toToken.value.symbol ?? '',
                leftClick: () {
                  Navigator.pop(context);
                },
                rightClick: () async {
                  try {
                    addTokenShowLoading.value = true;
                    await addCoin(context);
                    addTokenShowLoading.value = false;
                    Get.find<MSXWalletHomeTabWalletController>().getAllChainList();
                    Navigator.pop(context);
                    XCMToast.success(context.l10n().add_coin_success);
                    Future.delayed(Duration(milliseconds: 500), () {
                      swapConfirmDialogShow.value = true;
                      MSXCommonDialogWidget.show(
                        context: context,
                        child: MSXSwapTransactionConfirm(
                          onTap: () {
                            //click confirm
                            swapStep(context);
                          },
                        ),
                      ).then((_) {
                        swapConfirmDialogShow.value = false;
                      });
                    });
                  } catch (e) {
                    addTokenShowLoading.value = false;
                    XCMToast.error(e.toString());
                  }
                },
              ),
            ),
          );
          return;
        }
        XCMToast.error(e.message);
        return;
      }
      if (e.toString().contains('RPCError')) {
        XCMToast.message(context.l10n().web3_error_501);
      } else {
        XCMToast.error(e.toString());
      }

    }
    ;
  }

  Future<bool> addCoin(BuildContext context) async {
    try {
      var userAddress = await MSXWeb3AccountService.ins.getAddress();
      var contractAddress = toToken.value?.contractAddress ?? '';
      return await MSXWeb3WalletRepository().tokenManagement(
          userAddress: userAddress,
          chainId: chainId.value,
          type: 1,
          contractAddress: contractAddress);
    } catch (e) {
      rethrow;
    }
  }

  //执行swap
  Future<String?> excuteSwap(
      BuildContext context,
      String? priKey,
      String fromTokenAmountStr,
      String toTokenAmountStr,
      bool isMainCoin) async {
    //主币不需要授权 直接执行swap交易
    try {
      ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
      if (chainInfo == null) {
        return null;
      }
      SwapExchangeModel? model =
          await requestTxSwap(fromTokenAmountStr, toTokenAmountStr);
      if (model != null) {
        String? gasLimit = model.tx?.gas;
        if (gasLimit == null) {
          gasLimit =
              Decimal.parse(quoteModel.value?.estimateGasFee ?? '0').toString();
        }

        gasLimit = (Decimal.parse(gasLimit) * Decimal.parse('2.0'))
            .toBigInt()
            .toString();

        var gasPrice;
        if (model.tx?.gasPrice != null) {
          gasPrice = (Decimal.parse(model.tx?.gasPrice ?? '746462188') *
                  Decimal.parse('1.2'))
              .toBigInt()
              .toString();
        } else {
          BigInt gasPriceBigInt =
              await MSXOnChainEvm().getGasPrice(chainInfo.chain);
          gasPrice = (Decimal.fromBigInt(gasPriceBigInt) * Decimal.parse('1.2'))
              .toBigInt()
              .toString();
        }
        final callData = model.tx?.data ?? '';
        String? maxPriorityFeePerGas = model.tx?.maxPriorityFeePerGas;
        final value = model.tx?.value ?? '0';

        final gasFee = Decimal.parse(gasLimit) * Decimal.parse(gasPrice);

        BigInt nativeBalance;
        if (nativeBalanceMap[chainId.value] == null) {
          nativeBalance = await MSXOnChainEvm()
              .getBalance(chainInfo.chain, currentWalletAddress.value);
          nativeBalanceMap[chainId.value] = nativeBalance;
        } else {
          nativeBalance = nativeBalanceMap[chainId.value]!;
        }
        fromNativeTokenAmount.value = nativeBalance.toString();
        gasFeeInsufficient.value =
            gasFee > Decimal.parse(fromNativeTokenAmount.value);
        if (gasFeeInsufficient.value) {
          throw 'gasFeeInsufficient';
        }

        // 剩余的主币的数量
        if (isMainCoin) {
          final surPlusNativeBalance =
              Decimal.parse(fromToken.value.balance ?? '0.00')
                      .shift(fromToken.value.decimals?.toInt() ?? 18) -
                  Decimal.parse(fromTokenAmountStr);
          if (gasFee > surPlusNativeBalance) {
            //gasFee 如果大于剩余的主币的数量  就需要在转账的数量中减去应该付的(gasFee与剩余主币的差值) 也就是需要补的gas费的数量
            final needGasFeeDelta =
                (gasFee - surPlusNativeBalance); // 需要补的gas费的数量
            // 转账的数量需要减去需要补的gas费的数量 才是真正可以转出去的
            fromTokenAmountStr =
                (Decimal.parse(fromTokenAmountStr) - needGasFeeDelta)
                    .toString();
            return Future<String?>.delayed(Duration(seconds: 1), () {
              return excuteSwap(context, priKey, fromTokenAmountStr,
                  toTokenAmountStr, isMainCoin);
            });
          }
        }

        final nonce = await MSXOnChainEvm()
            .getNonce(chainInfo.chain, currentWalletAddress.value);
        final tokenContractAddress = model.tx?.to ?? '';
        final txHash = await MSXWeb3SwapService.ins.realSwap(
            context: context,
            preCommitFunc: (txhash) async {
              return await preCommit(
                  txhash: txhash,
                  dexRouter: tokenContractAddress,
                  gasPrice: gasPrice,
                  gasLimit: gasLimit);
            },
            chainId: chainId.value,
            tokenContractAddress: tokenContractAddress,
            value: value,
            gasLimit: gasLimit,
            gasPrice: gasPrice,
            priKey: priKey,
            maxPriorityFeePerGas: maxPriorityFeePerGas,
            nonce: nonce.toString(),
            callData: callData);
        if (txHash == null) {
          throw 'commit failed';
        }
        return txHash;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  //获取兑换价格
  Future<void> requestQuote(String amount, {bool isRefresh = false}) async {
    try {
      if (fromToken.value.contractAddress == null ||
          toToken.value.contractAddress == null) {
        return;
      }
      if (!isRefresh) {
        isRequestingQuote.value = true;
      }
      if (_cancelToken != null) {
        _cancelToken?.cancel();
      }
      _cancelToken = CancelToken();
      final fromTokenContractAddress = fromToken.value.contractAddress ?? '';
      final toTokenContractAddress = toToken.value.contractAddress ?? '';
      final quote = await _repository.getSwapQuote(
          chainId: chainId.value,
          swapMode: 'exactIn',
          amount: amount,
          fromToken: fromTokenContractAddress,
          toToken: toTokenContractAddress,
          cancelToken: _cancelToken);
      if (quote != null) {
        if (quote.fromToken?.tokenUnitPrice != null) {
          final fToken = fromToken.value;
          fromToken.value = fToken.copyWith(
            price: quote.fromToken?.tokenUnitPrice,
          );
        }
        if (quote.toToken?.tokenUnitPrice != null) {
          final tToken = toToken.value;
          toToken.value = tToken.copyWith(
            price: quote.toToken?.tokenUnitPrice,
          );
        }
        quoteModel.value = quote;
        calEstimateGas();
        // if (fromTokenContractAddress != mainToken && gasFeeInsufficient.value) {
        //   //不是主币 并且gas费不足 询价时 要进行预估gas请求
        //   calEstimateGas();
        // }
      }
      isRequestingQuote.value = false;
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        // 如果请求被取消，静默处理，不显示错误提示
      } else {
        isRequestingQuote.value = false;
        rethrow;
      }
    }
  }

  //交易授权
  Future<SwapApproveModel?> requestTxApprove(String amount) async {
    if (fromToken.value.contractAddress == null) {
      return null;
    }
    try {
      final fromTokenContractAddress = fromToken.value.contractAddress ?? '';
      return await _repository.getSwapApprove(
          chainId: chainId.value,
          owner: currentWalletAddress.value,
          tokenContractAddress: fromTokenContractAddress,
          amount: amount);
    } catch (e) {
      rethrow;
    }
  }

  //兑换
  Future<SwapExchangeModel?> requestTxSwap(
      String amountIn, String amountOut) async {
    if (fromToken.value.contractAddress == null ||
        toToken.value.contractAddress == null) {
      return null;
    }
    try {
      final realSlip = Decimal.parse(slip.value).shift(-2).toString();
      final fromTokenContractAddress = fromToken.value.contractAddress ?? '';
      final toTokenContractAddress = toToken.value.contractAddress ?? '';
      var fee = null;
      ChainInfo? chainInfo = MSXWeb3SwapService.ins.getChainInfo(chainId.value);
      if (chainInfo == null) {
        return null;
      }
      if (chainInfo.isJuChain ?? false) {
        fee = fromToken.value.fee ?? '50';
      }
      return await _repository.swapExchange(
          chainId: chainId.value,
          swapMode: 'exactIn',
          amountIn: amountIn,
          amountOut: amountOut,
          fromToken: fromTokenContractAddress,
          toToken: toTokenContractAddress,
          slippage: realSlip,
          userWallet: currentWalletAddress.value,
          fee: fee);
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> preCommit(
      {required String txhash,
      String? dexRouter,
      String? gasPrice,
      String? gasLimit}) async {
    final fromTokenContractAddress = fromToken.value.contractAddress ?? '';
    final toTokenContractAddress = toToken.value.contractAddress ?? '';
    final fromTokenAmountStr = (Decimal.parse(payController.text)
            .shift(fromToken.value.decimals?.toInt() ?? 18))
        .toString();
    final toTokenAmountStr =
        Decimal.parse(quoteModel.value?.toTokenAmount ?? '0').toString();
    try {
      await _repository.swapPreCmmit(
          chainId: chainId.value,
          txhash: txhash,
          fromAddress: currentWalletAddress.value,
          fromToken: fromTokenContractAddress,
          toToken: toTokenContractAddress,
          fromTokenAmount: fromTokenAmountStr,
          toTokenAmount: toTokenAmountStr,
          dexRouter: dexRouter,
          gasPrice: gasPrice,
          gasLimit: gasLimit,
          fromTokenSymbol: fromToken.value.symbol,
          toTokenSymbol: toToken.value.symbol,
          fromTokenDecimals: fromToken.value.decimals?.toInt(),
          toTokenDecimals: toToken.value.decimals?.toInt());
      return true;
    } catch (e) {
      return false;
    }
  }
}
