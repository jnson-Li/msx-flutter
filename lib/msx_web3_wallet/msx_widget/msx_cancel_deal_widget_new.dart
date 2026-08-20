import 'dart:async';
import 'dart:typed_data';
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
import 'package:msx/msx_web3_wallet/webview/dialog/sign_transaction.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_accelerate_cancel_widget.dart';

typedef DataResult = Object?;

class MSXCancelDealWidgetNew extends StatefulWidget {
  const MSXCancelDealWidgetNew(
      {super.key,
      required this.title,

      required this.selectData,
      required this.errorCallback,
      this.cancelCallback});

  final String title;

  final TxEntity selectData;


  final VoidCallback? cancelCallback;

  final VoidCallback errorCallback;

  @override
  State<MSXCancelDealWidgetNew> createState() => MSX_CancelDealWidgetNewState();
}

class MSX_CancelDealWidgetNewState extends MSXWalletBaseState<MSXCancelDealWidgetNew, MSXAccelerateCancelController>
    with SingleTickerProviderStateMixin, MSXWeb3SendTx {
  
  late Uint8List? sendValue;
  late String? sendValueStr;

  @override
  void onInit() {
    super.onInit();
    controller.txEntity.value = widget.selectData;
    sendValue = controller.getSendValue(MSXOperateType.cancel, widget.selectData);
    sendValueStr = controller.getSendValueStr(MSXOperateType.cancel, widget.selectData);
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
                color: controller.enabled.value ? context.cvColors().textFirst : context.cvColors().buttonDisabledColor,
                borderRadius: BorderRadius.circular(1000)),
            child: Center(
              child: Text(
                context.l10n().confirm,
                style: context.font15().copyWith(color: context.cvColors().textInverseMain),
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
      padding: const EdgeInsets.only(left: 20, right: 20, top: 5, bottom: 0),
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
            const SizedBox(
              height: 16,
            ),
            Center(
              child: Text(
                widget.title,
                style: context.font18().copyWith(
                    fontWeight: FontWeight.w600
                ),
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              context.l10n().cancel_deal_title,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond, fontWeight: MSXFontWeightXT.w500),
            ),
            const SizedBox(
              height: 16,
            ),

            itemWidget(),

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
    return Container(
      width: double.infinity,
        padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
          color: context.cvColors().divideFirstLine, // 边框颜色
          width: 0.5, // 边框宽度
        ),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().network_fee,
                  style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w600,),
                ),
                const SizedBox(height: 12,),
                Text(
                  '-${controller.customFee.value?.uiFeeEtherAmount ?? "--"} ${controller.customFee.value?.uiSymbol ?? "--"}',
                  style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500,color: context.cvColors().main),
                ),
              ],
            ),
          ),
          SvgPicture.asset(MsximageAsset.assetSvgMsxWeb3CancelFeeImg,width: 57,height: 55,),
        ],
      )
    );
  }



  void sendAndNext(String psw) {
    MSXLoading.show();
    MSXWeb3AccountService.ins.getPrivateKey(pwd: psw).then((privateKey) {
      sendTransactionAndtoastContent(
              privateKey: privateKey,
              chainId: chainInfo.chainId,
              senderAddress: widget.selectData.senderAddress,
              toAddress: widget.selectData.senderAddress,
              value: BigInt.parse("0"),
              data: sendValue)
          .then((res) {
        MSXWeb3AccountService.ins.delTxByNonce(widget.selectData.chain, widget.selectData.nonce).then((_) {
          setTransferFinish(
                  txHash: res.item1,
                  gasFee: controller.customFee.value!,
                  nonce: res.item2,
                  senderAddress: widget.selectData.senderAddress,
                  chainId: chainInfo.chainId.toString(),
                  toAddress: widget.selectData.senderAddress,
                  value: "0",
                  data: sendValueStr ?? "",
                  symbol: widget.selectData.symbol,
                  decimal: widget.selectData.decimal,
                  tokenAddress: controller.tokenAddress.value,
                  amount:"0")
              .then((_) {

            widget.cancelCallback?.call();
            Navigator.pop(context, SignResult()..txId = res.item1);
          });
        });
      }).catchError((e) {
        if (e is TimeoutException) {
          XCMToast.error(context.l10n().c2c_time_out);
          return;
        }
        XCMToast.error("${widget.title}${context.l10n().failed}");
        widget.errorCallback.call();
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
  }

  @override
  ChainInfo get chainInfo => controller.getChainInfo();

  @override
  Future<Tuple2<BigInt, BigInt>> onFetchGasLimit() {
    return controller.getEstimateGas(
      context: context,
      sender: widget.selectData.senderAddress,
      toAddress: widget.selectData.senderAddress,
      value: BigInt.parse("0"),
      data: sendValueStr,
    );
  }

  @override
  void onGasFeeChange() {
    var fee = evmFeeConfig[2].copyWith(feeType: MSXFeeType.custom);
    controller.customFee.value = fee;
    controller.enabled.value = controller.customFee.value!=null;
    super.onGasFeeChange();
  }
}
