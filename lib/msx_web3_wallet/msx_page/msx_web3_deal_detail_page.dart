import 'package:flutter/services.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_string_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_deal_detail_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';

class MSXWeb3DealDetailPage extends StatefulWidget {
  const MSXWeb3DealDetailPage({
    super.key,
    required this.data,
    required this.chainInfo,
  });

  final Web3DealRecordDataList data;
  final ChainInfo chainInfo;

  @override
  State<MSXWeb3DealDetailPage> createState() => MSX_Web3DealDetailPageState();
}

class MSX_Web3DealDetailPageState
    extends MSXWalletBaseState<MSXWeb3DealDetailPage, MSXDealDetailController> {
  late ChainInfo chainInfo;

  @override
  void onInit() {
    super.onInit();
    chainInfo = MSXWeb3AccountService.ins.getCurrentChain();

    final txType = MSXCommonUtils.getWeb3TxType(widget.data.txType);
    MSXWeb3EventsTrackUtil.trackTransactionDetail(
      chainId: chainInfo.chainId.toString(),
      txType: txType,
      amount: widget.data.amount ?? "",
      tokenSymbol: widget.data.tokenSymbol ?? "",
      transactionHash: widget.data.txHash ?? "",
    );
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().had_complete,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    final dealTypeSplit = MSXCommonUtils.dealTypeSplit(widget.data.txType);
    return Column(
      children: [
        Expanded(
            child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 20),
            child: Column(
              children: [
                const SizedBox(
                  height: 40,
                ),
                MSXRoundedNetworkImage(
                  context: context,
                  imageUrl: widget.data.icon,
                  width: 48,
                  height: 48,
                ),
                const SizedBox(
                  height: 20,
                ),
                Center(
                  child: Text(
                    "$dealTypeSplit"
                    "${MSXNumberUtils.commonAmountFormatNumber(input: widget.data.amount, decimalDigits: 8)} "
                    "${widget.data.tokenSymbol ?? ""}",
                    style: context.font18().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: MSXCommonUtils.limitPriceStrColor(
                            context, dealTypeSplit)),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                item(context.l10n().time,
                    MSXTimeUtils.formatTimestamp(widget.data.txTime)),
                item(context.l10n().network, chainInfo.chain),
                item(context.l10n().miner_fee,
                        widget.data.txFee?.toString() ?? "--")
                    .onVisible(() => widget.data.txFee?.isNotEmpty == true),
                item(
                  context.l10n().jc_type,
                  MSXCommonUtils.dealTypeStr(context, widget.data.txType),
                ),
                item(
                  context.l10n().wallet_transaction_hashing,
                  MSXCommonUtils.formatLongString(widget.data.txHash ?? "--"),
                  wholeContent: widget.data.txHash,
                  visImg: widget.data.txHash?.isNotEmpty ?? false,
                ),
                item(context.l10n().send_address,
                    widget.data.fromAddress?.hideMiddle() ?? "--",
                    wholeContent: widget.data.fromAddress,
                    visImg: widget.data.fromAddress?.isNotEmpty ?? false),
                item(context.l10n().receive_address,
                    widget.data.toAddress?.hideMiddle() ?? "--",
                    wholeContent: widget.data.toAddress,
                    visImg: widget.data.toAddress?.isNotEmpty ?? false),
              ],
            ),
          ),
        )),
        Center(
          child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 18,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: context.cvColors().textThird,
                  width: 1.0,
                ),
              ),
              child: InkWell(
                onTap: () {
                  if (widget.chainInfo.chain.isNotEmpty) {
                    MSXChainService.ins.openChainBrowser(
                        txId: widget.data.txHash ?? "",
                        chain: widget.chainInfo.chain,
                        context: context);
                  } else {
                    XCMToast.error(context.l10n().error_address);
                  }
                },
                child: Text(
                  context.l10n().go_to_browser,
                  style: context.font14(),
                ),
              )),
        ),
      ],
    );
  }

  Widget item(String title, String? content,
      {bool visImg = false, String? wholeContent}) {
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      // height: 62,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                      color: context.cvColors().textThird,
                    ),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              if (visImg) {
                final textToCopy = wholeContent ?? content;
                if (textToCopy?.isNotEmpty ?? false) {
                  Clipboard.setData(ClipboardData(text: textToCopy!));
                  XCMToast.success(context.l10n().copy_success);
                }
              }
            },
            child: (content != null && content.isNotEmpty)
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.6,
                        ),
                        child: Text(
                          content,
                          style: context.font18().copyWith(
                                fontWeight: MSXFontWeightXT.w500,
                              ),
                        ),
                      ),
                      if (visImg) ...[
                        const SizedBox(width: 2),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: SvgPicture.asset(
                            width: 18,
                            height: 18,
                            context.asset(MsximageAsset.assetSvgMsxWeb3Copy,
                                noDark: true),
                            colorFilter: ColorFilter.mode(
                              context.cvColors().iconFillColor,
                              BlendMode.srcATop,
                            ),
                          ),
                        ),
                      ],
                    ],
                  )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }

  @override
  MSXDealDetailController createController() {
    return MSXDealDetailController();
  }
}
