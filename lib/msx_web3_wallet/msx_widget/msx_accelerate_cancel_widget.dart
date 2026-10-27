import 'dart:async';
import 'dart:typed_data';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_debounce_widget.dart';
import 'package:tuple/tuple.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_accelerate_cancel_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_decimal_text_input_formatter.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_transaction.dart';

enum MSXOperateType {
  Accelerate,
  cancel;
}

typedef DataResult = Object?;

class MSXAccelerateCancelWidget extends StatefulWidget {
  const MSXAccelerateCancelWidget(
      {super.key,
      required this.title,
      required this.type,
      required this.selectData,
      this.accelerateCallback,
      this.cancelCallback});

  final String title;

  final TxEntity selectData;

  final MSXOperateType type;

  final VoidCallback? accelerateCallback;

  final VoidCallback? cancelCallback;

  @override
  State<MSXAccelerateCancelWidget> createState() => MSX_AccelerateCancelWidgetState();
}

class MSX_AccelerateCancelWidgetState extends MSXWalletBaseState<MSXAccelerateCancelWidget, MSXAccelerateCancelController>
    with SingleTickerProviderStateMixin, MSXWeb3SendTx {
  TextEditingController editController = TextEditingController();
  late AnimationController _controller;
  bool _isRotated = false;
  // MSXEvmFeeConfig? customFee;

  late Uint8List? sendValue;
  late String? sendValueStr;

  @override
  void onInit() {
    super.onInit();

    controller.txEntity.value = widget.selectData;
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    sendValue = controller.getSendValue(widget.type, widget.selectData);
    sendValueStr = controller.getSendValueStr(widget.type, widget.selectData);

    editController.addListener(() {
      if (editController.text.isEmpty || Decimal.parse(editController.text) <= Decimal.zero) {
        controller.errorMsg.value = context.l10n().web3_gassfee_input_error;
        controller.enabled.value = false;
        return;
      }

      BigInt gasPriceAmount = (Decimal.parse(editController.text) * Decimal.ten.pow(9).toDecimal()).toBigInt();
      controller.errorMsg.value = "";
      controller.enabled.value = true;
      controller.customFee.value = controller.customFee.value?.copyWith(feeType: MSXFeeType.custom);
      controller.customFee.value?.gasPrice = gasPriceAmount;
      // setState(() {});
    });
  }

  Widget buildBottom(BuildContext context) {
    return Obx(() {
      return MSXDebounceWidget(
          onPressed: () {
            if (controller.enabled.value) {
              MSXWeb3AccountService.ins.getPwd(context).then((psw) {
                sendAndNext(psw);
              });
            }
          },
          child: Container(
            height: 48,
            width: double.infinity,
            decoration: BoxDecoration(
                color: controller.enabled.value ? context.cvColors().main : context.cvColors().buttonDisabledColor,
                borderRadius: BorderRadius.circular(1000)),
            child: Center(
              child: Text(
                context.l10n().confirm,
                style: context.font15().copyWith(color: context.cvColors().white),
              ),
            ),
          )).marginSymmetric(horizontal: 0, vertical: 12);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (wantKeepAlive) {
      super.build(context);
    }
    return SafeArea(child: buildBody(context), top: false);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 0),
      margin: EdgeInsets.fromLTRB(0, 0, 0, MediaQuery.of(context).viewInsets.bottom),
      child: Obx(() {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: SizedBox(
                height: 16.0,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            Center(
              child: Text(
                widget.title,
                style: context.font18(),
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              context.l10n().web3_gasfee_set_title,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond, fontWeight: MSXFontWeightXT.w500),
            ),
            const SizedBox(
              height: 8,
            ),
            itemWidget(),
            const SizedBox(
              height: 8,
            ),
            InkWell(
              onTap: () {
                controller.showCusSet.value = !controller.showCusSet.value;
                _toggleRotation();
              },
              child: SizedBox(
                height: 44.0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(context.l10n().web3_gasfee_set_custom),
                    const SizedBox(
                      width: 5,
                    ),
                    AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Transform.rotate(
                            angle: _controller.value * 3.14159, // 180度(π弧度)
                            child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeGasArrowDown)),
                          );
                        })
                  ],
                ),
              ),
            ),
            Visibility(
              visible: controller.showCusSet.value,
              child: _cusPriceWidget(context),
            ),
            const SizedBox(
              height: 16,
            ),
            buildBottom(context)
          ],
        );
      }),
    );
  }

  Widget itemWidget() {
    return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: context.cvColors().divideSecondLine, // 边框颜色
              width: 1.0, // 边框宽度
            ),
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.customFee.value?.uiSpeedTitle ?? "",
                      style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      '${controller.customFee.value?.uiGasPriceGWeiAmount ?? '--'} GWei',
                      style: context
                          .font12()
                          .copyWith(color: context.cvColors().textDisable, fontWeight: MSXFontWeightXT.w500),
                    ),
                  ],
                ).intoPadding(padding: const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 12)),
              ),
              Text(
                '-${controller.customFee.value?.uiFeeEtherAmount ?? "--"}${controller.customFee.value?.uiSymbol ?? "--"}',
                style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
              ).intoPadding(padding: const EdgeInsets.only(left: 0, top: 0, right: 16, bottom: 0))
            ],
          ),
        ));
  }

  /**
   * 自定义价格
   */
  Widget _cusPriceWidget(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          height: 8,
        ),
        Text(
          context.l10n().web3_gassfee_set_custom_price,
          style: context.font13().copyWith(fontWeight: MSXFontWeightXT.w500),
        ),
        const SizedBox(
          height: 8,
        ),
        Container(
          padding: const EdgeInsets.only(left: 16, top: 14, bottom: 14, right: 16),
          height: 48,
          decoration:
              BoxDecoration(color: context.cvColors().bgSecond, borderRadius: BorderRadius.circular(12.0)),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.start,
                  inputFormatters: [MSXWeb3DecimalTextInputFormatter()],
                  controller: editController,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: context.l10n().web3_gassfee_input_hint,
                    hintStyle: context.font14().copyWith(
                          color: context.cvColors().textDisable,
                          fontWeight: MSXFontWeightXT.w500,
                        ),
                  ),
                ),
              ),
              Text(
                'GWEI',
                style: context
                    .font14()
                    .copyWith(color: context.cvColors().textDisable, fontWeight: MSXFontWeightXT.w500),
              )
            ],
          ),
        ),
        Visibility(
            visible: controller.errorMsg.value.isNotEmpty == true,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                controller.errorMsg.value,
                style: context.font12().copyWith(color: context.cvColors().negative),
              ),
            ))
      ],
    );
  }

  void _toggleRotation() {
    setState(() {
      _isRotated = !_isRotated;
      if (_isRotated) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  void sendAndNext(String psw) {
    MSXLoading.show();
    MSXWeb3AccountService.ins.getPrivateKey(pwd: psw).then((privateKey) {
      sendTransactionAndtoastContent(
              privateKey: privateKey,
              chainId: chainInfo.chainId,
              senderAddress: widget.selectData.senderAddress,
              toAddress:
                  widget.type == MSXOperateType.Accelerate ? widget.selectData.toAddress : widget.selectData.senderAddress,
              gasFee: controller.customFee.value,
              nonce: widget.selectData.nonce,
              value: widget.type == MSXOperateType.Accelerate ? BigInt.parse(widget.selectData.value) : BigInt.parse("0"),
              data: sendValue)
          .then((res) {
        MSXWeb3AccountService.ins.delTxByNonce(widget.selectData.chain, widget.selectData.nonce).then((_) {
          setTransferFinish(
                  txHash: res.item1,
                  gasFee: controller.customFee.value!,
                  nonce: res.item2,
                  senderAddress: widget.selectData.senderAddress,
                  chainId: chainInfo.chainId.toString(),
                  toAddress: widget.type == MSXOperateType.Accelerate
                      ? widget.selectData.toAddress
                      : widget.selectData.senderAddress,
                  value: widget.type == MSXOperateType.Accelerate ? widget.selectData.value : "0",
                  data: sendValueStr ?? "",
                  symbol: widget.selectData.symbol,
                  decimal: widget.selectData.decimal,
                  tokenAddress: controller.tokenAddress.value,
                  amount: widget.type == MSXOperateType.Accelerate ? widget.selectData.amount : "0")
              .then((_) {
            if (widget.type == MSXOperateType.Accelerate) {
              widget.accelerateCallback?.call();
            } else {
              widget.cancelCallback?.call();
            }
            Navigator.pop(context, SignResult()..txId = res.item1);
          });
        });
      }).catchError((e) {
        if (e is TimeoutException) {
          XCMToast.error(context.l10n().c2c_time_out);
          return;
        }
        XCMToast.error("${widget.title}${context.l10n().failed}");
      });
    }).catchError((err) {
      XCMToast.error(context.l10n().error_psw);
    }).whenComplete(() {
      MSXLoading.dismiss();
    });
  }

  @override
  MSXAccelerateCancelController createController() {
    return MSXAccelerateCancelController();
  }

  @protected
  void onClose() {
    super.onClose();
    editController.dispose();
    _controller.dispose();
  }

  @override
  ChainInfo get chainInfo => controller.getChainInfo();

  @override
  Future<Tuple2<BigInt, BigInt>> onFetchGasLimit() {
    return controller.getEstimateGas(
      context: context,
      sender: widget.selectData.senderAddress,
      toAddress: widget.type == MSXOperateType.Accelerate ? widget.selectData.toAddress : widget.selectData.senderAddress,
      value: widget.type == MSXOperateType.Accelerate ? BigInt.parse(widget.selectData.value) : BigInt.parse("0"),
      data: sendValueStr,
    );
  }

  @override
  void onGasFeeChange() {
    var fee = evmFeeConfig[2].copyWith(feeType: MSXFeeType.custom);
    controller.customFee.value = fee;
    editController.text = controller.customFee.value?.uiGasPriceGWeiAmount ?? "--";
    super.onGasFeeChange();
  }
}
