import 'dart:typed_data';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_string_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_web3_evm/msx_abi/msx_erc20.contract.dart';
import 'package:msx/msx_web3_wallet/msx_web3_evm/msx_web3_evm_decode.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:tuple/tuple.dart';
import 'package:web3dart/credentials.dart';

class SignResult {
  late String txId;
}

typedef CloseCallBack = void Function();

class SignTransactionDialog extends SignBase {
  final Map<String, dynamic> data;
  final CloseCallBack closeCallBack;

  const SignTransactionDialog({
    super.key,
    required this.data,
    super.dappUrlHost,
    required super.chainInfo,
    required this.closeCallBack,
  });

  @override
  State<SignTransactionDialog> createState() => _SignTransactionDialogState();
}

class _SignTransactionDialogState extends SignBaseState<SignTransactionDialog> with MSXWeb3SendTx {
  late String senderAddress;
  late String receivedAddress;
  late BigInt value;
  late String data;
  String symbol = "";
  String decimal = "18";
  String methodId = "";

  /// erc20 approve;
  MSXDecodedContractFunction? _erc20Func;
  EthereumAddress? _approveAddress;
  BigInt? _approveAmount;
  BigInt? _tokenValue;
  TextEditingController textController = TextEditingController();

  @override
  void initState() {
    senderAddress = widget.data["from"] ?? "";
    receivedAddress = widget.data["to"] ?? "";
    value = BigInt.tryParse(widget.data["value"] ?? "0") ?? BigInt.zero;
    data = widget.data["data"] ?? "0x";
    if (widget.data["token_value"] != null) {
      _tokenValue = BigInt.tryParse(widget.data["token_value"]);
    }

    if (strip0x(data).length > 8) {
      methodId = strip0x(data).substring(0, 8);
    }

    if (isApproveMethod(data)) {
      var decoder = MSXAbiDecoder(contractAbi: MSXErc20.contractAbi);
      _erc20Func = decoder.decodeByHex(data);
      _approveAddress = _erc20Func?.values[0];
      _approveAmount = _erc20Func?.values[1];
      textController.text = _getAmount(_approveAmount);
    }

    MSXOnChainEvm().getERC20Info(chainInfo.chain, receivedAddress).then((res) {
      setState(() {
        symbol = res["symbol"];
        decimal = res["decimals"];
      });
    });

    textController.addListener(() {
      var amount = textController.text;
      if (amount.isNotEmpty && _erc20Func != null && _erc20Func!.values.length > 1 && decimal.isNotEmpty) {
        _erc20Func?.values[1] = BigInt.parse(covertEtherToWei(amount, powNum: decimal.toInt()));
        //重新构建data数据
        Uint8List? dataList = _erc20Func?.reEncodeCall();
        var str = bytesToHex(dataList!, include0x: true);
        data = str;
      }
      setState(() {});
    });

    super.initState();
  }

  BigInt getMaxGasFeeBigint() {
    return BigInt.two;
  }

  _onTapSignTransaction() async {
    MSXLoading.show();
    try {
      /// 主币的值
      var mainValue = value;
      BigInt realTransferValue = value;

      /// gas
      var gasFee = getMaxGasFeeBigint();

      var accountTotal = await onFetchMainCoinBalance(senderAddress);
      var needTotal = mainValue + gasFee;

      /// 转账+gasFee超出了总资产
      if (accountTotal < needTotal) {
        XCMToast.error(context.l10n().web3_gas_fee_insufficient);
        MSXLoading.dismiss();
        return;
      }
      MSXLoading.dismiss();
      MSXWeb3AccountService.ins.getPwd(context).then((psw) {
        MSXWeb3AccountService.ins.getPrivateKey(pwd: psw).then((privateKey) {
          setState(() {
            rightBtnLoading = true;
          });

          sendTransactionAndtoastContent(
                  privateKey: privateKey,
                  chainId: chainInfo.chainId,
                  senderAddress: senderAddress,
                  toAddress: receivedAddress,
                  gasFee: evmSelectFee,
                  nonce: evmNonce,
                  value: realTransferValue,
                  data: (data.isEmpty || data == '0x') ? null : hexToBytes(data))
              .then((res) {
            setState(() {
              rightBtnLoading = false;
            });
            setTransferFinish(
                    txHash: res.item1,
                    gasFee: evmSelectFee!,
                    nonce: res.item2,
                    senderAddress: senderAddress,
                    chainId: chainInfo.chainId.toString(),
                    toAddress: receivedAddress,
                    value: realTransferValue.toString(),
                    data: (data.isEmpty || data == '0x') ? "" : data,
                    symbol: symbol,
                    decimal: decimal,
                    tokenAddress: receivedAddress,
                    amount: mainValue.toString())
                .then((_) {
              Navigator.pop(context, SignResult()..txId = res.item1);
            });
          }).catchError((e) {
            setState(() {
              rightBtnLoading = false;
            });
            Navigator.pop(context, e);
          });
        }).catchError((err) {
          XCMToast.error(context.l10n().error_psw);
        });
      });
    } catch (e) {
      MSXLoading.dismiss();
    }
  }

  @override
  Widget buildContent() {
    if (isApproveMethod(data)) {
      return _buildApprove();
    }
    return _buildTransaction();
  }

  Widget _buildApprove() {
    /// 是否是最大授权， 二进制全是1就是最大
    bool isNotMaxApprove = maxUint256 > _approveAmount!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              width: 0.5,
              color: context.cvColors().divideFirstLine,
            ),
          ),
          width: double.infinity,
          alignment: Alignment.center,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().dapp_request_approve_to,
                style: context
                    .font16()
                    .copyWith(fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textFirst),
              ),
              SizedBox(height: 20),
              Text(
                receivedAddress,
                style: context
                    .font14()
                    .copyWith(fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textFirst),
              ),
              SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration:
                    BoxDecoration(borderRadius: BorderRadius.circular(8), color: context.cvColors().bgThird),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: _buildApproveAmount()),
                    SizedBox(width: 24),
                    SizedBox(
                      child: Text(
                        symbol,
                        maxLines: 1,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: context.font14().copyWith(
                            fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textIconRebateHints),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
        buildGasFee(context, removePadding: true)
      ],
    );
  }

  Widget _buildTransaction() {
    bool isMainCoin = true;
    String tokenAmount;
    String tokenSymbol;

    // if (_tokenValue != null) {
    //   isMainCoin = false;
    //   tokenAmount = CurrencyHelper.covertWeiToEther(_tokenValue);
    //   tokenSymbol = _tokenInfo!.symbol;
    // } else {
    //   tokenAmount = CurrencyHelper.covertWeiToEther(value);
    //   tokenSymbol = widget.chainInfo.symbol;
    // }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              width: 0.5,
              color: context.cvColors().divideFirstLine,
            ),
          ),
          width: double.infinity,
          alignment: Alignment.center,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    width: 108,
                    child: Text(
                      context.l10n().dapp_request_contract,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.font14().copyWith(
                          fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textIconRebateHints),
                    ),
                  ),
                  SizedBox(width: 24),
                  Expanded(
                      child: Text(
                    receivedAddress.hideMiddle(),
                    textAlign: TextAlign.end,
                    style: context.font14().copyWith(
                        fontWeight: MSXUIConstants.fontWeight400, color: context.cvColors().textFirst),
                  )),
                ],
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    width: 108,
                    child: Text(
                      context.l10n().dapp_request_method,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.font14().copyWith(
                          fontWeight: MSXUIConstants.fontWeight500, color: context.cvColors().textIconRebateHints),
                    ),
                  ),
                  SizedBox(width: 24),
                  Expanded(
                      child: Text(
                    methodId,
                    textAlign: TextAlign.end,
                    style: context.font14().copyWith(
                        fontWeight: MSXUIConstants.fontWeight400, color: context.cvColors().textFirst),
                  )),
                ],
              ),
            ],
          ),
        ),
        buildGasFee(context, removePadding: true)
      ],
    );
  }

  _buildApproveAmount() {
    return Container(
        width: double.infinity,
        child: TextField(
            style: context
                .font14()
                .copyWith(fontWeight: MSXUIConstants.fontWeight400, color: context.cvColors().textFirst),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.start,
            controller: textController,
            decoration: InputDecoration(border: InputBorder.none, isCollapsed: true)));
  }

  @override
  String getTitle() {
    return context.l10n().dapp_request_title;
  }

  @override
  void onTapRight() async {
    _onTapSignTransaction();
  }

  @override
  void onTapLeft() {
    super.onTapLeft();
    widget.closeCallBack();
  }

  String _getAmount(BigInt? value) {
    if (value == null) {
      return "~";
    }
    Decimal amount =
        (Decimal.fromBigInt(value) / Decimal.ten.pow(decimal.toInt()).toDecimal(scaleOnInfinitePrecision: 18))
            .toDecimal(scaleOnInfinitePrecision: 18);
    return amount.toStringAsFixed(8);
  }

  @override
  bool getEnableRightButton() {
    if (isApproveMethod(data)) {
      return textController.text.isNotEmpty && evmSelectFee != null;
    }
    return evmSelectFee != null;
  }

  @override
  ChainInfo get chainInfo => widget.chainInfo;

  @override
  Future<Tuple2<BigInt, BigInt>> onFetchGasLimit() {
    return estimateGas(sender: senderAddress, toAddress: receivedAddress, value: value, data: data);
  }

  @override
  Future<BigInt> onFetchSolFee() async {
    return BigInt.zero;
  }
}
