import 'dart:async';
import 'dart:math';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_change_crypto_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_tron/msx_onchain_tron.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_decimal_text_input_formatter.dart';
import 'package:msx/msx_web3_wallet/msx_web3_evm/msx_abi/msx_erc20.contract.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_transaction.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_debounce_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_input_crpyto_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:on_chain/on_chain.dart';
import 'package:tuple/tuple.dart';
import 'package:web3dart/web3dart.dart';
import 'package:msx/generated/jc_assets.dart';

/**
 * 发送代币
 */

class MSXSendCrypto extends StatefulWidget {
  final String tokenAddress;
  final String? walletAddress;
  final String? entryPointString;
  final String? tokenPrice;
  const MSXSendCrypto(
      {super.key,
      required this.tokenAddress,
      this.entryPointString,
      this.tokenPrice,
      this.walletAddress});

  @override
  State<StatefulWidget> createState() {
    return MSXSendCryptoState();
  }
}

class MSXSendCryptoState extends MSXWalletBaseState<MSXSendCrypto, MSXSendCryptoContoller>
    with MSXWeb3SendTx {
  TextEditingController get receverAddressController =>
      controller.receverAddressController;
  TextEditingController get numController => controller.numController;
  bool isCanSend = false;

  @override
  void onReady() async {
    controller.getTokenInfo();
    controller.addTextFieldListener(context);
    eventBus.on<MSXWeb3SendReloadEvent>().listen((_) {
      _canSend();
    });
    super.onReady();
  }

  @override
  void onInit() {
    controller.tokenAddress.value = widget.tokenAddress;
    controller.tokenPrice.value = widget.tokenPrice ?? '';
    controller.chainInfo = chainInfo;
    if (widget.walletAddress?.isNotEmpty == true) {
      controller.receverAddressController.text = widget.walletAddress!;
    }
    super.onInit();
  }

  @override
  bool get resizeToAvoidBottomInset => true;

  @override
  MSXSendCryptoContoller createController() {
    return MSXSendCryptoContoller();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().transfer,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
            child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                  onTap: () {
                    var vc = Get.find<MSXWalletHomeTabWalletController>();
                    if (vc.newTokenList.isNotEmpty) {
                      showChangeCryptoist(context,
                          tokenList: vc.newTokenList,
                          chainInfo: vc.selectChainInfo.value,
                          (tokenAddress, tokenPrice) {
                        controller.tokenAddress.value = tokenAddress;
                        controller.tokenPrice.value = tokenPrice ?? '';
                        controller.getTokenInfo();
                      }, walletAddress: vc.walletAddress.value);
                    } else {
                      XCMToast.error(context.l10n().web3_without_assets);
                    }
                  },
                  child: Obx(() => MSXInputTextWidget(
                        title: context.l10n().coin_and_network,
                        leftIconWidget: MSXRoundedNetworkImage(
                          context: context,
                          imageUrl: controller.coinLogo.value,
                          width: 16,
                          height: 16,
                        ),
                        rightWidget: Row(children: [
                          Text(
                            '${context.l10n().network}：${chainInfo.tokenProtocol}',
                            style: context
                                .font12()
                                .copyWith(
                                  color: context.cvColors().textSecond,
                                )
                                .copyWith(fontWeight: MSXFontWeightXT.w500),
                          ),
                          const SizedBox(width: 4),
                          SvgPicture.asset(
                            MsximageAsset.assetSvgMsxUserArrowRight,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcATop),
                            width: MSXUIConstants.px_12,
                            height: MSXUIConstants.px_12,
                          ),
                        ]),
                        leftText: controller.symbol.value,
                        // rightText:
                        //     '${context.l10n().network}：${chainInfo.tokenProtocol}',
                        marginTop: 12,
                      ).intoPadding(
                          padding:
                              const EdgeInsets.only(left: 20, right: 20)))),
              Obx(() => MSXInputTextWidget(
                    title: context.l10n().send_address,
                    leftText: controller.senderAddress.value,
                  ).intoPadding(
                      padding: const EdgeInsets.only(left: 20, right: 20))),
              Obx(() => MSXInputTextWidget(
                    title: '',
                    titleWidget: Row(
                      children: [
                        Text(
                          context.l10n().receive_address,
                          style: context.font14(),
                        ),
                        const Spacer(),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _onAddressBook(),
                          child: SvgPicture.asset(
                            context
                                .assetNoDark(MsximageAsset.assetSvgMsxWeb3AddressBook),
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcATop),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Container(
                            width: 1,
                            height: 16,
                            color: context.cvColors().borderGutter),
                        const SizedBox(width: 16),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _onScan(),
                          child: SvgPicture.asset(context.asset(
                            MsximageAsset.assetSvgMsxWeb3IcWeb3TradeScan,
                          )),
                        ),
                      ],
                    ),
                    hint: context.l10n().input_or_press_to_paste,
                    canInput: true,
                    mController: receverAddressController,
                    // rightIcon: MsximageAsset.assetSvgMsxWeb3IcWeb3TradeScan,
                    // rightText: context.l10n().paste,
                    rightWidget: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onPaste(),
                      child: Text(
                        context.l10n().paste,
                        style: context.font14().copyWith(
                            color: context.cvColors().main,
                            fontWeight: MSXFontWeightXT.w500),
                      ),
                    ),
                    // inputRightClick: () {
                    //   _onScan();
                    // },
                    inputRightTextIconClick: () async {
                      _onPaste();
                    },
                    errorMsg: controller.addressErrorMsg.value,
                  ).intoPadding(
                      padding: const EdgeInsets.only(left: 20, right: 20))),
              Obx(() => MSXInputTextWidget(
                    title: context.l10n().wallet_fiat_deposit_amount,
                    hint: "${context.l10n().min_amount}0",
                    canInput: true,
                    mController: numController,
                    rightText: controller.symbol.value,
                    rightText2: context.l10n().maximum,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputRightClick: () {
                      if (controller.totalAmount.value.isEmpty) {
                        return;
                      }
                      var totalAmount =
                          Decimal.parse(controller.totalAmount.value).floor(
                              scale: min(controller.decimal.value.toInt(), 8));
                      var totalAmountStr = totalAmount.toStringAsFixed(
                          min(controller.decimal.value.toInt(), 8));
                      numController.text = totalAmountStr;
                    },
                    inputFormatters: [
                      MSXWeb3DecimalTextInputFormatter(
                          decimal: min(controller.decimal.value.toInt(), 8))
                    ],
                    errorMsg: controller.amountErrorMsg.value,
                  ).intoPadding(
                      padding: const EdgeInsets.only(left: 20, right: 20))),
              const SizedBox(
                height: 8,
              ),
              Obx(() {
                if (controller.totalAmount.value.isEmpty) {
                  return const SizedBox();
                }
                var totalAmount = Decimal.parse(controller.totalAmount.value)
                    .floor(scale: min(controller.decimal.value.toInt(), 8));
                var totalAmountStr = totalAmount
                    .toStringAsFixed(min(controller.decimal.value.toInt(), 8));
                return Padding(
                  padding: const EdgeInsets.only(left: 20.0),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: context.l10n().flutter_wallet_margin_available,
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textDisable)),
                    TextSpan(
                        text: '$totalAmountStr ${controller.symbol.value}',
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textSecond))
                  ])),
                );
              }),
              buildGasFee(context, removePadding: true)
            ],
          ),
        )),
        const MSXCommonDividerLine(),
        getBottomWidget(context)
            .intoPadding(padding: const EdgeInsets.only(left: 20, right: 20))
      ],
    ).intoPadding(padding: const EdgeInsets.only(bottom: 12)).onTap(() {
      FocusScopeNode currentFocus = FocusScope.of(context);
      if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
  }

  @override
  Widget buildReqGas() {
    return InkWell(
        onTap: () {},
        child: MSXInputTextWidget(
          title: context.l10n().gas_fee,
          leftText: "--",
        ).intoPadding(padding: const EdgeInsets.only(left: 20, right: 20)));
  }

  @override
  Widget buildFailGas() {
    return InkWell(
        onTap: () {},
        child: MSXInputTextWidget(
          title: context.l10n().gas_fee,
          errorMsg: "$gasFailMsg",
        ).intoPadding(padding: const EdgeInsets.only(left: 20, right: 20)));
  }

  @override
  Widget buildEvmDoneGasDetail() {
    String predictFee = "";
    String rightTextIcon = "";
    if (chainInfo.isEvm) {
      predictFee =
          "${evmSelectFee?.uiFeeEtherAmount ?? ""} ${evmSelectFee?.uiSymbol ?? ""}";
      rightTextIcon = '${evmSelectFee?.uiGasPriceGWeiAmount} GWEi';
    } else if (chainInfo.isSol) {
      predictFee = feeDisplay;
      rightTextIcon = "SOL";
    } else if (chainInfo.isTron) {
      predictFee = feeDisplay;
      rightTextIcon = "TRX";
    }

    return InkWell(
        onTap: () {
          if (chainInfo.isEvm) {
            onTapConfigGas();
          }
        },
        child: MSXInputTextWidget(
          title: context.l10n().gas_fee,
          leftText: predictFee,
          rightWidget: chainInfo.isEvm
              ? null
              : Text(
                  rightTextIcon,
                  style:
                      context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
                ),
          rightTextIcon: rightTextIcon,
          rightTextColor: context.cvColors().textDisable,
          rightIcon:
              chainInfo.isEvm ? MsximageAsset.assetSvgMsxC2cTriangleDown : '',
        ).intoPadding(padding: const EdgeInsets.only(left: 20, right: 20)));
  }

  String getDisplayGasFeeString() {
    String predictFee = "--";
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        predictFee =
            "${evmSelectFee?.uiFeeEtherAmount ?? ""} ${evmSelectFee?.uiSymbol ?? ""}";
        break;
      case MSXChainType.sol:
        predictFee = "$feeDisplay SOL";
        break;
      case MSXChainType.tron:
        predictFee = "$feeDisplay TRX";
        break;
    }
    return predictFee;
  }

  Widget getBottomWidget(BuildContext context) {
    String predictFee = getDisplayGasFeeString();
    return Obx(() {
      return MSXDebounceWidget(
        onPressed: () {
          if (isCanSend) {
            if (chainInfo.isEvm) {
              _onTapSendTransaction();
            } else if (chainInfo.isSol) {
              _onTapSendSolTransaction();
            } else if (chainInfo.isTron) {
              _onTapSendTronTransaction();
            }
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().send_amount,
                    style: context.font12().copyWith(
                          color: context.cvColors().textSecond,
                        ),
                  ),
                  Text(
                    controller.sendAmount.value,
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.w500),
                  ),
                  Text(
                    '${context.l10n().wallet_withdraw_fee_amount_only}:$predictFee',
                    style: context.font12().copyWith(
                          color: context.cvColors().textSecond,
                        ),
                  )
                ],
              ),
            ),
            Container(
              width: 124,
              height: 40,
              decoration: BoxDecoration(
                  color: isCanSend
                      ? context.cvColors().bgInversePrimary
                      : context.cvColors().bgDisable,
                  borderRadius: BorderRadius.circular(1000)),
              child: Center(
                  child: Text(
                context.l10n().send,
                style: context.font14().copyWith(
                    color: isCanSend
                        ? context.cvColors().textInverseMain
                        : context.cvColors().textDisable,
                    fontWeight: MSXFontWeightXT.w500),
              )),
            )
          ],
        ).intoPadding(padding: const EdgeInsets.only(top: 12, bottom: 0)),
      );
    });
  }

  /// 扫码
  void _onScan() {
    controller.onScan(context);
  }

  /// 扫码
  void _onAddressBook() {
    controller.onAddressBook(context);
  }

  void _onPaste() {
    controller.onPaste();
  }

  void _canSend() {
    gasStatue = MSXHttpStatue.req;
    if (controller.hasRecAddress && controller.canSendNum) {
      fetchGasAndBalance(isRefresh: false);
      isCanSend = false;
    } else {
      isCanSend = false;
    }
    setState(() {});
  }

  void _onTapSendTronTransaction() async {
    String _address = receverAddressController.text;
    //检验地址
    if (!validateTronAddress(_address)) {
      controller.addressErrorMsg.value =
          context.l10n().web3_error_address_input;
      return;
    }

    Decimal totalAmount = Decimal.parse(controller.totalAmount.value);
    Decimal sendAmount = Decimal.parse(controller.sendAmount.value);
    if (totalAmount < sendAmount) {
      controller.amountErrorMsg.value = context.l10n().balance_insufficient;
      return;
    }

    controller.addressErrorMsg.value = "";
    controller.amountErrorMsg.value = "";

    var selfWalletAddress = controller.senderAddress.value;
    var toWalletAddress = receverAddressController.text;
    var contractAddress;
    var isMainCoin = controller.isMainCoin;

    /// gas
    var gasFee = fee ?? BigInt.zero;
    BigInt value;

    /// 如果gasFee+ 转账的数量大于总数量，则自动较少发送数量，以满足交易
    if (isMainCoin) {
      value = TronHelper.toSun(controller.sendAmount.value);
      var mainCoinBalance = TronHelper.toSun(controller.totalAmount.value);
      var needTotal = value + gasFee;

      /// 转账+gasFee超出了总资产
      if (mainCoinBalance < needTotal) {
        /// 从输入量内部扣除
        var canTransferValue = mainCoinBalance - gasFee;
        value = canTransferValue;
        if (canTransferValue < BigInt.zero) {
          controller.amountErrorMsg.value =
              context.l10n().web3_gas_fee_insufficient;
          return;
        }
      }
    } else {
      contractAddress = controller.tokenAddress.value;
      var decimal = controller.decimal.value.toInt();
      value = (sendAmount * (Decimal.ten.pow(decimal).toDecimal())).toBigInt();
      var mainCoinBalance = await onFetchMainCoinBalance(selfWalletAddress);
      var needTotal = gasFee;

      /// 转账+gasFee超出了总资产
      if (mainCoinBalance < needTotal) {
        controller.amountErrorMsg.value =
            context.l10n().web3_gas_fee_insufficient;
        return;
      }
    }

    MSXWeb3EventsTrackUtil.trackTransferConfirmPage(
        chainId: chainInfo.chainId.toString(),
        assetType: isMainCoin ? MSXWeb3AssetType.native : MSXWeb3AssetType.token);

    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXWeb3AccountService.ins
          .getPrivateKey(pwd: psw, type: chainInfo.chainType)
          .then((privateKey) {
        setState(() {
          isCanSend = false;
        });

        sendTronTransactionAndtoastContent(
                signFunc: (txHash) async {
                  final decimal = controller.decimal.value.toInt();
                  final amount = value.toDecimal().shift(-decimal).toString();
                  String? value_usdt;
                  if (controller.tokenPrice.value.isNotEmpty) {
                    value_usdt = (Decimal.parse(amount) *
                            Decimal.parse(controller.tokenPrice.value))
                        .toStringAsFixed(2);
                  }
                  MSXWeb3EventsTrackUtil.trackTransferSignRequest(
                      chainId: chainInfo.chainId.toString(),
                      txHash: txHash,
                      assetType: isMainCoin
                          ? MSXWeb3AssetType.native
                          : MSXWeb3AssetType.token,
                      amount: amount,
                      tokenSymbol: controller.symbol.value,
                      value_usdt:
                          value_usdt != null ? value_usdt.toDouble() : null,
                      tokenContractAddress: isMainCoin ? null : contractAddress,
                      from_address: selfWalletAddress,
                      to_address: toWalletAddress,
                      estimated_gas_fee: getDisplayGasFeeString(),
                      transactionType: MSXWeb3TransactionType.send,
                      entry_point: widget.entryPointString != null
                          ? MSXWeb3TransferEntryPoint.from(
                              widget.entryPointString!)
                          : null);
                  try {
                    await controller.trackTransferTxCommit(
                        chainId: chainInfo.chainId,
                        txhash: txHash,
                        fromAddress: selfWalletAddress,
                        toAddress: toWalletAddress,
                        amount: value.toString(),
                        token: contractAddress,
                        tokenSymbol: controller.symbol.value,
                        tokenDecimals: decimal,
                        assetType: isMainCoin
                            ? MSXWeb3AssetType.native.value
                            : MSXWeb3AssetType.token.value);
                    return true;
                  } catch (e) {
                    return false;
                  }
                },
                privateKey: privateKey,
                toAddress: toWalletAddress,
                amount: value.toString(),
                fromAddress: selfWalletAddress,
                contract: contractAddress)
            .then((txId) {
          setState(() {
            isCanSend = true;
          });
          if (txId.isEmpty) {
            return;
          }
          Navigator.pop(context, SignResult()..txId = txId);
        }).catchError((e) {
          setState(() {
            isCanSend = true;
          });
          if (e is TimeoutException) {
            XCMToast.error(context.l10n().c2c_time_out);
            return;
          }
          XCMToast.error(context.l10n().failed);
        });
      }).catchError((err) {
        XCMToast.error(context.l10n().error_psw);
      });
    });
  }

  void _onTapSendSolTransaction() async {
    String _address = receverAddressController.text;
    //检验地址
    if (!validateSolanaAddress(_address)) {
      controller.addressErrorMsg.value =
          context.l10n().web3_error_address_input;
      return;
    }

    Decimal totalAmount = Decimal.parse(controller.totalAmount.value);
    Decimal sendAmount = Decimal.parse(controller.sendAmount.value);
    if (totalAmount < sendAmount) {
      controller.amountErrorMsg.value = context.l10n().balance_insufficient;
      return;
    }

    controller.addressErrorMsg.value = "";
    controller.amountErrorMsg.value = "";

    var selfWalletAddress = controller.senderAddress.value;
    var toWalletAddress = receverAddressController.text;
    var contractAddress = controller.tokenAddress.value;
    var isMainCoin = controller.isMainCoin;

    /// gas
    var gasFee = fee ?? BigInt.zero;

    /// 如果gasFee+ 转账的数量大于总数量，则自动较少发送数量，以满足交易
    if (isMainCoin) {
      BigInt value = SolanaUtils.toLamports(controller.sendAmount.value);
      var mainCoinBalance =
          SolanaUtils.toLamports(controller.totalAmount.value);
      var needTotal = value + gasFee;

      /// 转账+gasFee超出了总资产
      if (mainCoinBalance < needTotal) {
        /// 从输入量内部扣除
        var canTransferValue = mainCoinBalance - gasFee;
        value = canTransferValue;
        if (canTransferValue < BigInt.zero) {
          controller.amountErrorMsg.value =
              context.l10n().web3_gas_fee_insufficient;
          return;
        }
      }

      MSXWeb3EventsTrackUtil.trackTransferConfirmPage(
          chainId: chainInfo.chainId.toString(),
          assetType: isMainCoin ? MSXWeb3AssetType.native : MSXWeb3AssetType.token);
      MSXWeb3AccountService.ins.getPwd(context).then((psw) {
        MSXWeb3AccountService.ins
            .getPrivateKey(pwd: psw, type: chainInfo.chainType)
            .then((privateKey) {
          setState(() {
            isCanSend = false;
          });

          sendSolTransactionAndtoastContent(
                  signFunc: (txHash) async {
                    final decimalNum = controller.decimal.value.toInt();
                    final amount =
                        value.toDecimal().shift(-decimalNum).toString();
                    String? value_usdt;
                    if (controller.tokenPrice.value.isNotEmpty) {
                      value_usdt = (Decimal.parse(amount) *
                              Decimal.parse(controller.tokenPrice.value))
                          .toStringAsFixed(2);
                    }
                    MSXWeb3EventsTrackUtil.trackTransferSignRequest(
                        chainId: chainInfo.chainId.toString(),
                        txHash: txHash,
                        assetType: isMainCoin
                            ? MSXWeb3AssetType.native
                            : MSXWeb3AssetType.token,
                        amount: amount,
                        tokenSymbol: controller.symbol.value,
                        value_usdt:
                            value_usdt != null ? value_usdt.toDouble() : null,
                        tokenContractAddress:
                            isMainCoin ? null : contractAddress,
                        from_address: selfWalletAddress,
                        to_address: toWalletAddress,
                        estimated_gas_fee: getDisplayGasFeeString(),
                        transactionType: MSXWeb3TransactionType.send,
                        entry_point: widget.entryPointString != null
                            ? MSXWeb3TransferEntryPoint.from(
                                widget.entryPointString!)
                            : null);
                    try {
                      await controller.trackTransferTxCommit(
                          chainId: chainInfo.chainId,
                          txhash: txHash,
                          fromAddress: selfWalletAddress,
                          toAddress: toWalletAddress,
                          amount: value.toString(),
                          token: contractAddress,
                          tokenSymbol: controller.symbol.value,
                          tokenDecimals: decimalNum,
                          assetType: isMainCoin
                              ? MSXWeb3AssetType.native.value
                              : MSXWeb3AssetType.token.value);
                      return true;
                    } catch (e) {
                      return false;
                    }
                  },
                  privateKey: privateKey,
                  toAddress: toWalletAddress,
                  amount: value.toString())
              .then((txId) {
            setState(() {
              isCanSend = true;
            });
            if (txId.isEmpty) {
              return;
            }
            Navigator.pop(context, SignResult()..txId = txId);
          }).catchError((e) {
            setState(() {
              isCanSend = true;
            });
            if (e is TimeoutException) {
              XCMToast.error(context.l10n().c2c_time_out);
              return;
            }
            XCMToast.error(context.l10n().failed);
          });
        }).catchError((err) {
          XCMToast.error(context.l10n().error_psw);
        });
      });
    } else {
      var decimal = controller.decimal.value.toInt();
      BigInt value =
          (sendAmount * (Decimal.ten.pow(decimal).toDecimal())).toBigInt();
      var mainCoinBalance = await onFetchMainCoinBalance(selfWalletAddress);
      var recipientTokenAddress = await MSXOnChainSolana()
          .getTokenAccountByOwner(toWalletAddress, contractAddress);
      var needTotal = gasFee;

      /// 转账+gasFee超出了总资产
      if (mainCoinBalance < needTotal) {
        controller.amountErrorMsg.value =
            context.l10n().web3_gas_fee_insufficient;
        return;
      }

      MSXWeb3EventsTrackUtil.trackTransferConfirmPage(
          chainId: chainInfo.chainId.toString(),
          assetType: isMainCoin ? MSXWeb3AssetType.native : MSXWeb3AssetType.token);
      MSXWeb3AccountService.ins.getPwd(context).then((psw) {
        MSXWeb3AccountService.ins
            .getPrivateKey(pwd: psw, type: chainInfo.chainType)
            .then((privateKey) {
          setState(() {
            isCanSend = false;
          });

          sendSolTokenTransactionAndtoastContent(
                  signFunc: (txHash) async {
                    final decimalNum = controller.decimal.value.toInt();
                    final amount =
                        value.toDecimal().shift(-decimalNum).toString();
                    String? value_usdt;
                    if (controller.tokenPrice.value.isNotEmpty) {
                      value_usdt = (Decimal.parse(amount) *
                              Decimal.parse(controller.tokenPrice.value))
                          .toStringAsFixed(2);
                    }
                    MSXWeb3EventsTrackUtil.trackTransferSignRequest(
                        chainId: chainInfo.chainId.toString(),
                        txHash: txHash,
                        assetType: isMainCoin
                            ? MSXWeb3AssetType.native
                            : MSXWeb3AssetType.token,
                        amount: amount,
                        tokenSymbol: controller.symbol.value,
                        value_usdt:
                            value_usdt != null ? value_usdt.toDouble() : null,
                        tokenContractAddress:
                            isMainCoin ? null : contractAddress,
                        from_address: selfWalletAddress,
                        to_address: toWalletAddress,
                        estimated_gas_fee: getDisplayGasFeeString(),
                        transactionType: MSXWeb3TransactionType.send,
                        entry_point: widget.entryPointString != null
                            ? MSXWeb3TransferEntryPoint.from(
                                widget.entryPointString!)
                            : null);

                    try {
                      await controller.trackTransferTxCommit(
                          chainId: chainInfo.chainId,
                          txhash: txHash,
                          fromAddress: selfWalletAddress,
                          toAddress: toWalletAddress,
                          amount: value.toString(),
                          token: contractAddress,
                          tokenSymbol: controller.symbol.value,
                          tokenDecimals: decimalNum,
                          assetType: isMainCoin
                              ? MSXWeb3AssetType.native.value
                              : MSXWeb3AssetType.token.value);
                      return true;
                    } catch (e) {
                      return false;
                    }
                  },
                  privateKey: privateKey,
                  toAddress: toWalletAddress,
                  amount: value.toString(),
                  fromAddress: selfWalletAddress,
                  mintAddress: contractAddress,
                  recipientTokenAddress: recipientTokenAddress)
              .then((txId) {
            setState(() {
              isCanSend = true;
            });
            if (txId.isEmpty) {
              return;
            }
            Navigator.pop(context, SignResult()..txId = txId);
          }).catchError((e) {
            setState(() {
              isCanSend = true;
            });
            if (e is TimeoutException) {
              XCMToast.error(context.l10n().c2c_time_out);
              return;
            }
            XCMToast.error(context.l10n().failed);
          });
        }).catchError((err) {
          XCMToast.error(context.l10n().error_psw);
        });
      });
    }
  }

  void _onTapSendTransaction() async {
    String _address = receverAddressController.text.toLowerCase();
    //检验地址
    if (!isValidEthereumAddress(_address)) {
      controller.addressErrorMsg.value =
          context.l10n().web3_error_address_input;
      return;
    }

    if (evmSelectFee?.gasPrice != null &&
        evmSelectFee!.gasPrice < chainInfo.minimumGasPrice) {
      EtherAmount etherAmount = EtherAmount.inWei(chainInfo.minimumGasPrice);
      String gWei =
          etherAmount.getValueInUnit(EtherUnit.gwei).toStringAsFixed(4);
      XCMToast.error(context.l10n().gas_fee_slow_toast.format([gWei]));
      return;
    }

    Decimal totalAmount = Decimal.parse(controller.totalAmount.value);
    Decimal sendAmount = Decimal.parse(controller.sendAmount.value);
    if (totalAmount < sendAmount) {
      controller.amountErrorMsg.value = context.l10n().balance_insufficient;
      return;
    }

    controller.addressErrorMsg.value = "";
    controller.amountErrorMsg.value = "";

    int decimalNum = controller.decimal.value.toInt();
    var value =
        covertEtherToWei(controller.sendAmount.value, powNum: decimalNum);
    var selfWalletAddress = controller.senderAddress.value.toLowerCase();
    var toWalletAddress = receverAddressController.text.toLowerCase();
    var contractAddress = controller.tokenAddress.value.toLowerCase();
    var isMainCoin = controller.isMainCoin;

    /// gas
    var gasFee = getMaxGasFeeBigint();

    /// 如果gasFee+ 转账的数量大于总数量，则自动较少发送数量，以满足交易
    if (isMainCoin) {
      var mainCoinBalance = BigInt.parse(
          covertEtherToWei(controller.totalAmount.value, powNum: decimalNum));
      var needTotal = BigInt.parse(value) + gasFee;

      /// 转账+gasFee超出了总资产
      if (mainCoinBalance < needTotal) {
        /// 从输入量内部扣除
        var canTransferValue = mainCoinBalance - gasFee;
        value = canTransferValue.toString();
        if (canTransferValue < BigInt.zero) {
          controller.amountErrorMsg.value =
              context.l10n().web3_gas_fee_insufficient;
          return;
        }
      }
    } else {
      try {
        var mainCoinBalance = await onFetchMainCoinBalance(selfWalletAddress);

        /// 代币，如果需要的矿工费用大于主币的余额，弹窗提示
        if (gasFee > mainCoinBalance) {
          controller.amountErrorMsg.value =
              context.l10n().web3_gas_fee_insufficient;
          return;
        }
      } catch (err) {
        setState(() {
          isCanSend = true;
        });
        XCMToast.error(context.l10n().http_server_error_toast);
        return;
      }
    }

    var inputData = isMainCoin
        ? null
        : MSXErc20.transferToData(
            EthereumAddress.fromHex(toWalletAddress),
            BigInt.parse(value),
          );

    var toAddress = isMainCoin ? toWalletAddress : contractAddress;

    MSXWeb3EventsTrackUtil.trackTransferConfirmPage(
        chainId: chainInfo.chainId.toString(),
        assetType: isMainCoin ? MSXWeb3AssetType.native : MSXWeb3AssetType.token);
    MSXWeb3AccountService.ins.getPwd(context).then((psw) {
      MSXWeb3AccountService.ins.getPrivateKey(pwd: psw).then((privateKey) {
        setState(() {
          isCanSend = false;
        });

        sendTransactionAndtoastContent(
                signFunc: (txHash, nonce) async {
                  final amount =
                      Decimal.parse(value).shift(-decimalNum).toString();
                  String? value_usdt;
                  if (controller.tokenPrice.value.isNotEmpty) {
                    value_usdt = (Decimal.parse(amount) *
                            Decimal.parse(controller.tokenPrice.value))
                        .toStringAsFixed(2);
                  }
                  MSXWeb3EventsTrackUtil.trackTransferSignRequest(
                      chainId: chainInfo.chainId.toString(),
                      txHash: txHash,
                      assetType: isMainCoin
                          ? MSXWeb3AssetType.native
                          : MSXWeb3AssetType.token,
                      amount: amount,
                      tokenSymbol: controller.symbol.value,
                      value_usdt:
                          value_usdt != null ? value_usdt.toDouble() : null,
                      tokenContractAddress: isMainCoin ? null : contractAddress,
                      from_address: selfWalletAddress,
                      to_address: toWalletAddress,
                      estimated_gas_fee: getDisplayGasFeeString(),
                      nonce: nonce,
                      transactionType: MSXWeb3TransactionType.send,
                      entry_point: widget.entryPointString != null
                          ? MSXWeb3TransferEntryPoint.from(
                              widget.entryPointString!)
                          : null);
                  try {
                    await controller.trackTransferTxCommit(
                        chainId: chainInfo.chainId,
                        txhash: txHash,
                        fromAddress: selfWalletAddress,
                        toAddress: toWalletAddress,
                        amount: value.toString(),
                        token: contractAddress,
                        tokenSymbol: controller.symbol.value,
                        tokenDecimals: decimalNum,
                        assetType: isMainCoin
                            ? MSXWeb3AssetType.native.value
                            : MSXWeb3AssetType.token.value);
                    return true;
                  } catch (e) {
                    return false;
                  }
                },
                privateKey: privateKey,
                chainId: chainInfo.chainId,
                senderAddress: selfWalletAddress,
                toAddress: toAddress,
                gasFee: evmSelectFee,
                nonce: evmNonce,
                value: isMainCoin ? BigInt.parse(value) : BigInt.zero,
                data: inputData)
            .then((res) {
          if (res.item1.isEmpty) {
            return;
          }
          setTransferFinish(
                  txHash: res.item1,
                  gasFee: evmSelectFee!,
                  nonce: res.item2,
                  senderAddress: selfWalletAddress,
                  chainId: chainInfo.chainId.toString(),
                  toAddress: toAddress,
                  value: isMainCoin ? value : "0",
                  data: inputData != null
                      ? bytesToHex(inputData, include0x: true)
                      : "",
                  symbol: controller.symbol.value,
                  decimal: controller.decimal.value,
                  tokenAddress: controller.tokenAddress.value,
                  amount: controller.sendAmount.value)
              .then((_) {
            setState(() {
              isCanSend = true;
            });
            Navigator.pop(context, SignResult()..txId = res.item1);
          });
        }).catchError((e) {
          setState(() {
            isCanSend = true;
          });
          if (e is TimeoutException) {
            XCMToast.error(context.l10n().c2c_time_out);
            return;
          }
          XCMToast.error(context.l10n().failed);
        });
      }).catchError((err) {
        XCMToast.error(context.l10n().error_psw);
      });
    });
  }

  @override
  ChainInfo get chainInfo => MSXWeb3AccountService.ins.getCurrentChain();

  @override
  Future<BigInt> onFetchTronFee() async {
    var to = receverAddressController.text;
    var contractAddress = controller.tokenAddress.value;
    var from = controller.senderAddress.value;
    var isMainCoin = controller.isMainCoin;
    TransactionRaw rawTr;
    int? energyUsed;
    if (isMainCoin) {
      rawTr = await MSXOnChainTron()
          .buildTransaction(from: from, to: to, amount: BigInt.one);
    } else {
      var res = await MSXOnChainTron().buildTokenTransaction(
          from: from, to: to, amount: BigInt.one, contract: contractAddress);
      rawTr = res.item1;
      energyUsed = res.item2;
    }
    return await MSXOnChainTron()
        .getFeeLimit(rawTr: rawTr, from: from, to: to, energyUsed: energyUsed);
  }

  @override
  Future<BigInt> onFetchSolFee() async {
    var toWalletAddress = receverAddressController.text;
    var contractAddress = controller.tokenAddress.value;
    var isMainCoin = controller.isMainCoin;

    /// gas
    var gasFee = BigInt.from(5000);

    if (!isMainCoin) {
      var recipientTokenAddress = await MSXOnChainSolana()
          .getTokenAccountByOwner(toWalletAddress, contractAddress);
      //如果对方没有账户 需要计算租金费用
      var rentFee = BigInt.from(0);
      if (recipientTokenAddress == null) {
        rentFee = await MSXOnChainSolana().getRentExemptionForToken();
      }
      gasFee = gasFee + rentFee;
    }
    return gasFee;
  }

  @override
  Future<Tuple2<BigInt, BigInt>> onFetchGasLimit() {
    var senderAddress = controller.senderAddress.value.toLowerCase();
    var toAddress = receverAddressController.text.toLowerCase();
    var contractAddress = controller.tokenAddress.value..toLowerCase();
    if (controller.isMainCoin) {
      return estimateGas(
          sender: senderAddress, toAddress: toAddress, value: BigInt.zero);
    }
    return estimateGas(
        sender: senderAddress,
        toAddress: contractAddress,
        data: bytesToHex(
            MSXErc20.transferToData(
              EthereumAddress.fromHex(toAddress),
              BigInt.one,
            ),
            include0x: true));
  }

  @override
  void onGasFeeChange() {
    //修改最大数量 = totalAmount - gas
    Decimal totalAmount = Decimal.parse(controller.totalAmount.value)
        .floor(scale: min(controller.decimal.value.toInt(), 8));
    Decimal sendAmount = Decimal.parse(controller.sendAmount.value);
    setState(() {
      isCanSend = hasFee;
    });
    if (controller.isMainCoin && totalAmount == sendAmount) {
      if (chainInfo.isEvm) {
        if (evmSelectFee != null) {
          Decimal gas = Decimal.parse(evmSelectFee!.uiFeeEtherAmount);
          if (totalAmount - gas <= Decimal.zero) {
            controller.amountErrorMsg.value =
                context.l10n().web3_gas_fee_insufficient;
            isCanSend = false;
            setState(() {});
            return;
          }
          sendAmount = (totalAmount - gas)
              .floor(scale: min(controller.decimal.value.toInt(), 8));
          numController.text = sendAmount
              .toStringAsFixed(min(controller.decimal.value.toInt(), 8));
        }
      } else if (chainInfo.isSol) {
        if (fee != null) {
          Decimal gas = fee!.toDecimal();
          Decimal feeSol = (gas / (Decimal.fromInt(SolanaUtils.lamportsPerSol)))
              .toDecimal(scaleOnInfinitePrecision: SolanaUtils.decimal);
          if (totalAmount - feeSol <= Decimal.zero) {
            controller.amountErrorMsg.value =
                context.l10n().web3_gas_fee_insufficient;
            isCanSend = false;
            setState(() {});
            return;
          }
          sendAmount = (totalAmount - feeSol)
              .floor(scale: min(controller.decimal.value.toInt(), 8));
          numController.text = sendAmount
              .toStringAsFixed(min(controller.decimal.value.toInt(), 8));
        }
      } else if (chainInfo.isTron) {
        if (fee != null) {
          Decimal feeSol = Decimal.parse(TronHelper.fromSun(fee!));
          if (totalAmount - feeSol <= Decimal.zero) {
            controller.amountErrorMsg.value =
                context.l10n().web3_gas_fee_insufficient;
            isCanSend = false;
            setState(() {});
            return;
          }
          sendAmount = (totalAmount - feeSol)
              .floor(scale: min(controller.decimal.value.toInt(), 8));
          numController.text = sendAmount
              .toStringAsFixed(min(controller.decimal.value.toInt(), 8));
        }
      }
    }
    super.onGasFeeChange();
  }

  @override
  bool get fetchGasPriceWhenInit => false;
}
