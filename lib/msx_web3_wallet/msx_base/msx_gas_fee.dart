import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_gas_setting_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_tron/msx_onchain_tron.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';
import 'package:on_chain/on_chain.dart';
import 'package:on_chain/solana/src/utils/utils.dart';
import 'package:rxdart/rxdart.dart';
import 'package:tuple/tuple.dart';
import 'package:wallet_core/plugin/wallet_core.ext.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:web3dart/json_rpc.dart' hide RPCError;
import 'package:web3dart/web3dart.dart' hide Transaction;
import 'package:msx/generated/jc_assets.dart';
import 'package:blockchain_utils/blockchain_utils.dart' hide MSXChainType;

enum MSXHttpStatue { req, fail, done }

mixin MSXWeb3SendTx<T extends StatefulWidget> on State<T> {
  /// gas 的状态
  MSXHttpStatue gasStatue = MSXHttpStatue.req;

  /// gas  获取失败的消息
  String? gasFailMsg;

  ChainInfo get chainInfo;

  /// 服务器下发的GasPrice三档
  List<MSXEvmFeeConfig> evmFeeConfig = [];

  /// dialog的页面订阅
  BehaviorSubject<List<MSXEvmFeeConfig>> feeConfigSubject =
      BehaviorSubject<List<MSXEvmFeeConfig>>();

  /// 选择的费用
  MSXEvmFeeConfig? _evmSelectFee;

  MSXEvmFeeConfig? get evmSelectFee => _evmSelectFee;

  set evmSelectFee(fee) {
    if (fee != _evmSelectFee) {
      _evmSelectFee = fee;
      onGasFeeChange();
    }
  }

  int? _modifyEvmNonce; // 修改的nonce
  int? _initEvmNonce; // 为修改nonce

  /// nonce修改过就使用修改后的nonce
  /// 否则不设置nonce，发送的时候自动获取nonce
  int? get evmNonce =>
      evmSelectFee?.feeType == MSXFeeType.custom ? _modifyEvmNonce : null;

  bool get offstageCustomFee => false;

  bool get fetchGasPriceWhenInit => true;

  //solana tron链的手续费
  BigInt? fee;

  String get feeDisplay {
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        return evmSelectFee?.uiFeeEtherAmount ?? "";
      case MSXChainType.sol:
        {
          Decimal feeDecimal = fee?.toDecimal() ?? Decimal.zero;
          Decimal feeSol =
              (feeDecimal / (Decimal.fromInt(SolanaUtils.lamportsPerSol)))
                  .toDecimal(scaleOnInfinitePrecision: SolanaUtils.decimal);
          return "≈${feeSol.toString()}";
        }
      case MSXChainType.tron:
        {
          return "≈${TronHelper.fromSun(fee ?? BigInt.zero)}";
        }
    }
  }

  bool get hasFee {
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        return evmSelectFee != null;
      case MSXChainType.sol:
      case MSXChainType.tron:
        return fee != null;
    }
  }

  @override
  void initState() {
    super.initState();
    if (fetchGasPriceWhenInit) {
      fetchGasAndBalance(isRefresh: false);
    }
  }

  @override
  void dispose() {
    feeConfigSubject.close();
    super.dispose();
  }

  Widget buildGasFee(BuildContext context, {bool removePadding = false}) {
    return _buildFeeInfo(removePadding: removePadding);
  }

  Widget buildFailGas() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
            width: 120,
            child: Text(
              context.l10n().gas_fee,
              textAlign: TextAlign.start,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textSecond),
            )),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  gasFailMsg ?? "",
                  textAlign: TextAlign.end,
                  style: context
                      .font14()
                      .medium()
                      .copyWith(color: context.cvColors().negative),
                ),
              ),
            ],
          ).onTap(() {}),
        )
      ],
    );
  }

  Widget _buildFeeInfo({bool removePadding = false}) {
    Widget feedWidget;
    switch (gasStatue) {
      case MSXHttpStatue.req:
        feedWidget = buildReqGas();
        break;
      case MSXHttpStatue.fail:
        feedWidget = buildFailGas();
        break;
      case MSXHttpStatue.done:
        feedWidget = buildEvmDoneGasDetail();
        break;
    }
    List<Widget> feeItems = [];
    feeItems.add(feedWidget);
    for (int i = feeItems.length - 1; i > 0; i--) {
      feeItems.insert(i, const SizedBox(height: 24));
    }
    return AnimatedContainer(
            duration: 250.milliseconds,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: feeItems,
            ))
        .extStyle(
            margin: removePadding
                ? EdgeInsets.zero
                : const EdgeInsets.only(left: 20, right: 20, top: 24));
  }

  Widget buildReqGas() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
            width: 120,
            child: Text(
              context.l10n().gas_fee,
              textAlign: TextAlign.start,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textSecond),
            )),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "--",
                  textAlign: TextAlign.end,
                  style: context
                      .font14()
                      .medium()
                      .copyWith(color: context.cvColors().textFirst),
                ),
              ),
            ],
          ).onTap(() {}),
        )
      ],
    );
  }

  Widget buildEvmDoneGasDetail() {
    String predictFee =
        "${evmSelectFee?.uiFeeEtherAmount} ${evmSelectFee?.uiSymbol}";
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
            width: 120,
            child: Text(
              context.l10n().gas_fee,
              textAlign: TextAlign.start,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textSecond),
            )),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  predictFee,
                  textAlign: TextAlign.end,
                  style: context
                      .font14()
                      .medium()
                      .copyWith(color: context.cvColors().textFirst),
                ),
              ),
              !offstageCustomFee ? const SizedBox(width: 4) : const SizedBox(),
              !offstageCustomFee
                  ? SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxUserRightIcon),
                      width: MSXUIConstants.px_16,
                      height: MSXUIConstants.px_16,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcATop))
                  : const SizedBox()
            ],
          ).onTap(() {
            if (offstageCustomFee) return;
            onTapConfigGas();
          }),
        )
      ],
    );
  }

  /// gas
  BigInt getMaxGasFeeBigint() {
    return getMaxGasPrice() * evmSelectFee!.gasLimitFactor;
  }

  BigInt getEstimateGasFeeBigint() {
    /// gas
    return getBaseGasPrice() * evmSelectFee!.estimateGas;
  }

  BigInt getBaseGasPrice() {
    return chainInfo.useEip1559
        ? (evmSelectFee!.baseFee + evmSelectFee!.priorityFee)
        : evmSelectFee!.gasPrice;
  }

  BigInt getMaxGasPrice() {
    return chainInfo.useEip1559
        ? (evmSelectFee!.maxBaseFee + evmSelectFee!.priorityFee)
        : evmSelectFee!.gasPrice;
  }

  void onTapConfigGas() {
    if (chainInfo.useEip1559) {
      _onEip1559TapGasSetting();
    } else {
      _onLegacyTapGasSetting();
    }
  }

  /// [Deprecated]
  void _onLegacyTapGasSetting() {
    var feeConfig = evmFeeConfig;
    showGasSetting<MSXEvmFeeConfig>(context, () {},
            feeConfig: feeConfig, selectedType: evmSelectFee?.feeType)
        .then((c) {
      if (c != null) {
        var nextFee;
        if (c.feeType == MSXFeeType.custom) {
          nextFee = c;
        } else {
          nextFee = evmFeeConfig.firstWhereOr((it) => it.feeType == c.feeType);
        }
        setState(() {
          if (nextFee != null) evmSelectFee = nextFee;
        });
      }
    });
  }

  void _onEip1559TapGasSetting() {}

  fetchGasAndBalance({bool isRefresh = false}) {
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        _onFetchEvmGasAndBalance(isRefresh: isRefresh);
        break;
      case MSXChainType.sol:
        _onFetchSolFee(isRefresh: isRefresh);
        break;
      case MSXChainType.tron:
        _onFetchTronFee(isRefresh: isRefresh);
        break;
    }
  }

  /// 获取gasPrice
  _onFetchTronFee({bool isRefresh = false}) {
    return MSXWeb3AccountService.ins.getAddress().then((selfWalletAddress) {
      return Future.wait([
        onFetchTronFee(),
      ]).then((resp) {
        setState(() {
          gasStatue = MSXHttpStatue.done;
          fee = resp[0];
        });
        onGasFeeChange();
      }).catchError((error, trace) {
        _handleError(error);
        throw error;
      });
    });
  }

  /// 获取gasPrice
  _onFetchSolFee({bool isRefresh = false}) {
    return MSXWeb3AccountService.ins.getAddress().then((selfWalletAddress) {
      return Future.wait([
        onFetchSolFee(),
      ]).then((resp) {
        setState(() {
          gasStatue = MSXHttpStatue.done;
          fee = resp[0];
        });
        onGasFeeChange();
      }).catchError((error, trace) {
        _handleError(error);
        throw error;
      });
    });
  }

  /// 获取gasPrice
  _onFetchEvmGasAndBalance({bool isRefresh = false}) {
    return MSXWeb3AccountService.ins.getAddress().then((selfWalletAddress) {
      return Future.wait([
        onFetchGasLimit(),
        onFetchNoncePending(selfWalletAddress),
        MSXOnChainEvm().getGasPrice(chainInfo.chain),
      ]).then((resp) {
        Tuple2<BigInt, BigInt> gasLimitTuple2 =
            resp[0] as Tuple2<BigInt, BigInt>;
        _initEvmNonce = resp[1] as int;
        var gasPriceData = resp[2] as BigInt;
        setState(() {
          gasStatue = MSXHttpStatue.done;
          evmFeeConfig = _getLegacyGasFeeConfig(
              gasPriceData: gasPriceData,
              gasLimit: gasLimitTuple2,
              gasSymbol: chainInfo.symbol,
              price: Decimal.one);
          feeConfigSubject.add(evmFeeConfig);
          if (isRefresh && evmSelectFee != null) {
            var nextFee = evmFeeConfig
                .firstWhereOr((it) => it.feeType == evmSelectFee!.feeType);
            // [selectFee] 是自定义的时候，nextFee是空，不用更新
            if (nextFee != null) evmSelectFee = nextFee;
          } else {
            evmSelectFee = evmFeeConfig[1];
          }
        });
      }).catchError((error, trace) {
        _handleError(error);
        throw error;
      });
    });
  }

  void _handleError(dynamic error) {
    var errMsg = "";
    var toastErrorContentMsg = "";
    if (error is DioException) {
      if (error.response?.statusCode == 429) {
        toastErrorContentMsg = context.l10n().web3_error_501;
      } else {
        toastErrorContentMsg = context.l10n().http_server_error_toast;
      }
    }
    if (toastErrorContentMsg.isNotEmpty) {
      XCMToast.error(toastErrorContentMsg);
    }
    setState(() {
      gasFailMsg = errMsg;
      gasStatue = MSXHttpStatue.fail;
    });
  }

  /// 获取gasLimit
  Future<Tuple2<BigInt, BigInt>> onFetchGasLimit();

  Future<BigInt> onFetchSolFee() async {
    return BigInt.zero;
  }

  Future<BigInt> onFetchTronFee() async {
    return BigInt.zero;
  }

  /// Tuple2, item1: estimateGas, item2: 发送时使用，乘以了安全系数
  Future<Tuple2<BigInt, BigInt>> estimateGas({
    required String sender,
    required String toAddress,
    BigInt? value,
    String? data,
    String factor = '1.2',
    String factorL2 = '2.0',
  }) async {
    return Future.wait([
      MSXOnChainEvm().estimateGas(chainInfo.chain, {
        'from': sender,
        'to': toAddress,
        if (value != null) 'value': '0x${value.toRadixString(16)}',
        if (data != null) 'data': data,
      }),
    ]).then((resp) {
      if (chainInfo.isL2Chain == true) {
        /// 二层网络gas变化很快，依赖主网的gas波动，
        /// 确保功能稳定行，gasLimit✖️2倍(通过区块浏览器查看交易得出的一个经验值)
        factor = factorL2;
      }
      var result = resp[0];
      return Tuple2(
          result, (result.toDecimal() * Decimal.parse(factor)).toBigInt());
    });
  }

  /// 获取主币的资产
  Future<BigInt> onFetchMainCoinBalance(String accountAddress) async {
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        return MSXOnChainEvm().getBalance(chainInfo.chain, accountAddress);
      case MSXChainType.sol:
        return MSXOnChainSolana().getBalance(accountAddress);
      case MSXChainType.tron:
        return MSXOnChainTron().getBalance(accountAddress);
    }
  }

  /// 获取主币的资产
  Future<int> onFetchNoncePending(String accountAddress) async {
    return MSXOnChainEvm().getNonce(chainInfo.chain, accountAddress);
  }

  void onGasFeeChange() {}

  //--------------- TRON-----------------//
  Future<String> sendTronTransactionAndtoastContent({
    FutureOr Function()? preSendFunc,
    Future<bool> Function(String txHash)? signFunc,
    required String privateKey,
    required String fromAddress,
    required String toAddress,
    required String amount,
    String? contract,
  }) async {
    showSendtoastContent();
    await preSendFunc?.call();
    try {
      var web3Tron = MSXOnChainTron();
      TransactionRaw rawTr;
      int? energyUsed;
      if (contract?.isNotEmpty == true) {
        var res = await web3Tron.buildTokenTransaction(
            from: fromAddress,
            to: toAddress,
            amount: BigInt.parse(amount),
            contract: contract!);
        rawTr = res.item1;
        energyUsed = res.item2;
      } else {
        rawTr = await web3Tron.buildTransaction(
            from: fromAddress, to: toAddress, amount: BigInt.parse(amount));
      }
      var feeLimit = await web3Tron.getFeeLimit(
          rawTr: rawTr,
          from: fromAddress,
          to: toAddress,
          energyUsed: energyUsed);
      if (feeLimit > BigInt.zero) {
        rawTr = rawTr.copyWith(feeLimit: feeLimit);
      } else {
        rawTr = rawTr.copyWith(feeLimit: null);
      }

      /// txID
      final txID = rawTr.txID;

      var signature = await WalletCoreApi()
          .tronSignTxId(privateKey: privateKey, txId: txID);
      var sign = hexToBytes(signature);

      /// create transaction object and add raw data and signature to this
      final transaction = Transaction(rawData: rawTr, signature: [sign]);

      /// get raw data buffer
      final signedTx = transaction.toHex;
      var result = await web3Tron
          .sendSignedTransaction(signedTx)
          .timeout(Duration(seconds: 20));
      await signFunc?.call(result);
      dismissSendtoastContent(true);

      MSXWeb3EventsTrackUtil.trackTransferBroadcast(
          transaction_hash: result, signed_tx_data: signedTx);

      return result;
    } catch (error) {
      dismissSendtoastContent(false);
      rethrow;
    }
  }

  //--------------- TRON-----------------//

  //--------------- SOLANA-----------------//
  Future<String> sendSolTransactionAndtoastContent(
      {FutureOr Function()? preSendFunc,
      Future<bool> Function(String txHash)? signFunc,
      required String privateKey,
      required String toAddress,
      required String amount}) async {
    showSendtoastContent();
    await preSendFunc?.call();
    try {
      var web3Sol = MSXOnChainSolana();
      String blockHash = await web3Sol.getBlockHash();
      var signedTx = await WalletCoreApi().solSignTransfer(
          privateKey: privateKey,
          recipient: toAddress,
          amount: amount,
          blockHash: blockHash);
      var result = await web3Sol
          .sendSignedTransaction(signedTx)
          .timeout(Duration(seconds: 20));
      await signFunc?.call(result);

      dismissSendtoastContent(true);

      MSXWeb3EventsTrackUtil.trackTransferBroadcast(
          transaction_hash: result, signed_tx_data: signedTx);

      return result;
    } catch (error) {
      dismissSendtoastContent(false);
      rethrow;
    }
  }

  Future<String> sendSolTokenTransactionAndtoastContent(
      {FutureOr Function()? preSendFunc,
      Future<bool> Function(String txHash)? signFunc,
      required String privateKey,
      required String toAddress,
      required String fromAddress,
      required String mintAddress,
      required String amount,
      String? recipientTokenAddress}) async {
    showSendtoastContent();
    await preSendFunc?.call();
    try {
      var web3Sol = MSXOnChainSolana();
      String blockHash = await web3Sol.getBlockHash();
      String senderTokenAddress =
          await web3Sol.getTokenAccountByOwner(fromAddress, mintAddress) ?? "";
      String decimals = await web3Sol.getTokenDecimals(mintAddress);

      var signedTx = await WalletCoreApi().solSignTransferToken(
          privateKey: privateKey,
          amount: amount,
          blockHash: blockHash,
          recipientMainAddress: toAddress,
          tokenMintAddress: mintAddress,
          senderTokenAddress: senderTokenAddress,
          recipientTokenAddress: recipientTokenAddress,
          decimals: decimals);
      var result = await web3Sol
          .sendSignedTransaction(signedTx)
          .timeout(Duration(seconds: 20));
      await signFunc?.call(result);
      dismissSendtoastContent(true);

      MSXWeb3EventsTrackUtil.trackTransferBroadcast(
          transaction_hash: result, signed_tx_data: signedTx);

      return result;
    } catch (error) {
      dismissSendtoastContent(false);
      rethrow;
    }
  }

  Future<String> sendSolSignTransactionAndtoastContent(
      {FutureOr Function()? preSendFunc,
      required String privateKey,
      required String encodedTx}) async {
    showSendtoastContent();
    await preSendFunc?.call();
    try {
      var web3Sol = MSXOnChainSolana();
      var signedTx = await WalletCoreApi()
          .solSignTx(privateKey: privateKey, encodedTx: encodedTx);
      var result = await web3Sol
          .sendSignedTransaction(signedTx)
          .timeout(Duration(seconds: 20));
      dismissSendtoastContent(true);
      return result;
    } catch (error) {
      dismissSendtoastContent(false);
      rethrow;
    }
  }
  //--------------- SOLANA-----------------//

  //--------------- EVM-----------------//
  /// 上链
  Future<Tuple2<String, int>> sendTransactionAndtoastContent({
    FutureOr Function()? preSendFunc,
    Future<bool> Function(String txHash, int nonce)? signFunc,
    required String senderAddress,
    required String privateKey,
    required int chainId,
    required String toAddress,
    MSXEvmFeeConfig? gasFee,
    BigInt? value,
    int? nonce,
    Uint8List? data,
  }) async {
    showSendtoastContent();
    await preSendFunc?.call();
    try {
      var currentNonce = nonce;
      if (currentNonce == null) {
        currentNonce = await onFetchNoncePending(senderAddress);
      }
      JTxResult jTxResult = await WalletCoreApi().ethSignTransactionWithHash(
          privateKey: privateKey,
          chainId: chainId.toString(),
          toAddress: toAddress,
          gasLimit: gasFee?.gasLimitFactor.toString() ?? "210000",
          nonce: currentNonce.toString(),
          value: value.toString(),
          data: data,
          gasPrice: gasFee?.gasPrice.toString());

      await signFunc?.call('0x${jTxResult.txHash}', currentNonce);

      var tx = await WalletCoreApi().ethSignTransaction(
          privateKey: privateKey,
          chainId: chainId.toString(),
          toAddress: toAddress,
          gasLimit: gasFee?.gasLimitFactor.toString() ?? "210000",
          nonce: currentNonce.toString(),
          value: value.toString(),
          data: data,
          gasPrice: gasFee?.gasPrice.toString());
      tx = "0x$tx";
      var result = await MSXOnChainEvm()
          .sendSignedTransaction(chainInfo.chain, tx)
          .timeout(Duration(seconds: 20));
      var hash = result;
      dismissSendtoastContent(true);

      MSXWeb3EventsTrackUtil.trackTransferBroadcast(
          transaction_hash: hash, signed_tx_data: tx);

      return Tuple2(hash, currentNonce);
    } catch (error) {
      dismissSendtoastContent(false);
      rethrow;
    }
  }

  //--------------- EVM-----------------//

  void submitTxSuccessCallBack() => throw UnimplementedError();

  void showSendtoastContent() {
    MSXLoading.show();
  }

  void dismissSendtoastContent(bool success) {
    MSXLoading.dismiss();
    if (success) {
      _showSuccesstoastContent();
    }
  }

  ///  成功toast提示
  void _showSuccesstoastContent() {
    XCMToast.success(context.l10n().web3_send_success);
  }

  Future setTransferFinish(
      {required String txHash,
      required MSXEvmFeeConfig gasFee,
      required int nonce,
      required String senderAddress,
      required String chainId,
      required String toAddress,
      required String value,
      required String data,
      required String symbol,
      required String decimal,
      required String tokenAddress,
      required String amount}) async {
    String chain = chainInfo.chain;
    String userId = await MSXWeb3AccountService.ins.getUserId();
    int account = await MSXWeb3AccountService.ins.getAccount();
    TxEntity txEntity = TxEntity(
        senderAddress: senderAddress,
        toAddress: toAddress,
        chainId: chainId,
        nonce: nonce,
        value: value,
        data: data,
        txHash: txHash,
        chain: chain,
        txTime: DateTime.now().millisecondsSinceEpoch.toString(),
        tokenAddress: tokenAddress,
        symbol: symbol,
        amount: amount,
        txFee: gasFee.uiFeeEtherAmount,
        decimal: decimal,
        userId: userId,
        account: account,
        txType: TxType.transfer,
        txState: TxState.pending);
    await MSXWeb3AccountService.ins.saveTransferRecord(txEntity);
  }

  List<MSXEvmFeeConfig> _getLegacyGasFeeConfig({
    required BigInt gasPriceData,
    required Tuple2<BigInt, BigInt> gasLimit,
    required String gasSymbol,
    required Decimal price,
  }) {
    //防止交易因为price不够卡住，乘一个1.2的系数
    if (gasPriceData <= chainInfo.minimumGasPrice) {
      gasPriceData = chainInfo.minimumGasPrice;
    }

    BigInt mid = (gasPriceData.toDecimal() * Decimal.parse("1.2")).toBigInt();
    BigInt slow = (mid.toDecimal() * Decimal.parse("0.9")).toBigInt();
    BigInt fast = (mid.toDecimal() * Decimal.parse("1.2")).toBigInt();

    return [
      MSXEvmFeeConfig()
        ..feeType = MSXFeeType.slow
        ..mainTokenPrice = price
        ..uiSymbol = gasSymbol
        ..gasPrice = slow
        ..estimateGas = gasLimit.item1
        ..gasLimitFactor = gasLimit.item2
        ..uiPredictTime = ""
        ..uiSpeedTitle = context.l10n().gas_fee_slow,
      MSXEvmFeeConfig()
        ..feeType = MSXFeeType.mid
        ..mainTokenPrice = price
        ..uiSymbol = gasSymbol
        ..gasPrice = mid
        ..estimateGas = gasLimit.item1
        ..gasLimitFactor = gasLimit.item2
        ..uiPredictTime = ""
        ..uiSpeedTitle = context.l10n().gas_fee_normal,
      MSXEvmFeeConfig()
        ..feeType = MSXFeeType.fast
        ..mainTokenPrice = price
        ..uiSymbol = gasSymbol
        ..gasPrice = fast
        ..estimateGas = gasLimit.item1
        ..gasLimitFactor = gasLimit.item2
        ..uiPredictTime = ""
        ..uiSpeedTitle = context.l10n().gas_fee_fast
    ];
  }

  String covertEtherToWei(dynamic value, {int powNum = 18}) {
    Decimal decimalValue = Decimal.zero;
    if (value is BigInt) {
      decimalValue = Decimal.fromBigInt(value);
    } else if (value is String) {
      decimalValue = Decimal.tryParse(value) ?? Decimal.zero;
    } else if (value is int) {
      decimalValue = Decimal.fromInt(value);
    } else if (value is double) {
      decimalValue = Decimal.tryParse(value.toString()) ?? Decimal.zero;
    } else {
      throw ArgumentError('Invalid type, must be BigInt, string or int');
    }
    return decimalValue.shift(powNum).toBigInt().toString();
  }
}

class MSXEvmFeeConfig {
  late MSXFeeType feeType;
  late String uiSpeedTitle;
  late String uiPredictTime;
  late String uiSymbol;
  late BigInt estimateGas;

  /// 预估gas 乘以安全系数
  late BigInt gasLimitFactor;

  /// 乘以系数后的gas（兜底防止合约执行误差）
  late Decimal mainTokenPrice;
  BigInt gasPrice = BigInt.zero;

  /// 新增加字段
  bool isEip1559 = false;
  BigInt baseFee = BigInt.zero;
  BigInt maxBaseFee = BigInt.zero;
  BigInt priorityFee = BigInt.zero;
  String uiBaseFeeEtherAmount = '';

  BigInt get maxFeePerGas => maxBaseFee + priorityFee;

  //获取gas 费方法，限于展示
  String get uiFeeEtherAmount {
    if (isEip1559) {
      return _gasFee(baseFee + priorityFee, gasLimit: estimateGas.toInt());
    } else {
      return _gasFee(gasPrice, gasLimit: estimateGas.toInt());
    }
  }

  String get uiGasPriceGWeiAmount {
    var _gasPrice;
    if (isEip1559) {
      _gasPrice = baseFee + priorityFee;
    } else {
      _gasPrice = gasPrice;
    }
    EtherAmount etherAmount = EtherAmount.inWei(_gasPrice);
    return etherAmount.getValueInUnit(EtherUnit.gwei).toStringAsFixed(4);
  }

  MSXEvmFeeConfig copyWith({
    MSXFeeType? feeType,
    String? uiSymbol,
    String? uiSpeedTitle,
    String? uiPredictTime,
    BigInt? estimateGas,
    BigInt? gasLimitFactor,
    BigInt? gasPrice,
    BigInt? baseFee,
    BigInt? maxBaseFee,
    BigInt? priorityFee,
    Decimal? mainTokenPrice,
  }) {
    return MSXEvmFeeConfig()
      ..uiSymbol = uiSymbol ?? this.uiSymbol
      ..uiSpeedTitle = uiSpeedTitle ?? this.uiSpeedTitle
      ..uiPredictTime = uiPredictTime ?? this.uiPredictTime
      ..estimateGas = estimateGas ?? this.estimateGas
      ..gasLimitFactor = gasLimitFactor ?? this.gasLimitFactor
      ..gasPrice = gasPrice ?? this.gasPrice
      ..baseFee = baseFee ?? this.baseFee
      ..maxBaseFee = maxBaseFee ?? this.maxBaseFee
      ..priorityFee = priorityFee ?? this.priorityFee
      ..mainTokenPrice = mainTokenPrice ?? this.mainTokenPrice
      ..feeType = feeType ?? this.feeType
      ..isEip1559 = isEip1559;
  }

  @override
  String toString() {
    return 'FeeConfig{feeType: $feeType, uiSpeedTitle: $uiSpeedTitle, uiPredictTime: $uiPredictTime, uiSymbol: $uiSymbol, estimateGas: $estimateGas, gasLimitFactor: $gasLimitFactor, mainTokenPrice: $mainTokenPrice, gasPrice: $gasPrice, isEip1559: $isEip1559, baseFee: $baseFee, maxBaseFee: $maxBaseFee, priorityFee: $priorityFee, uiBaseFeeEtherAmount: $uiBaseFeeEtherAmount}';
  }

  String _gasFee(dynamic gasPrice,
      {int gasLimit = 21000, EtherUnit formatUnit = EtherUnit.ether}) {
    BigInt gasPriceBitInt = BigInt.zero;
    if (gasPrice is BigInt) {
      gasPriceBitInt = gasPrice;
    } else if (gasPrice is String) {
      gasPriceBitInt = BigInt.parse(gasPrice);
    } else if (gasPrice is int) {
      gasPriceBitInt = BigInt.from(gasPrice);
    } else {
      throw ArgumentError('Invalid type, must be BigInt, string or int');
    }

    EtherAmount etherAmount =
        EtherAmount.inWei(gasPriceBitInt * BigInt.from(gasLimit));

    if (formatUnit == EtherUnit.wei) {
      String gasFeeStr = etherAmount.getInWei.toString();
      return gasFeeStr;
    }
    String gasFeeStr =
        etherAmount.getValueInUnit(formatUnit).toStringAsFixed(8);
    return gasFeeStr;
  }
}

enum MSXFeeType { slow, mid, fast, custom }

extension MSXRPCErrorExt on RPCError {
  int? get code {
    return statusCode ?? details?["statusCode"];
  }
}
