import 'package:flutter/services.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_constant_enum/msx_web3_swap_enum.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_swap_detail_entity.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap/msx_web3_swap_detail_item_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_deal_detail_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';

class MSXWeb3SwapDetailPage extends StatefulWidget {
  const MSXWeb3SwapDetailPage({
    super.key,
    required this.data,
  });

  final Web3SwapDetailEntity data;

  @override
  State<MSXWeb3SwapDetailPage> createState() => MSX_Web3SwapDetailPageState();
}

class MSX_Web3SwapDetailPageState
    extends MSXWalletBaseState<MSXWeb3SwapDetailPage, MSXDealDetailController> {

  @override
  void onInit(){
    super.onInit();

    getMainTokenPrice();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    Color titleColor = context.cvColors().textFirst;
    if(widget.data.swapStatus != MSXSwapDetailStatus.succeed) {
      titleColor = widget.data.statusTextColor(context);
    }

    return MSXJCAppBar(
      titleWidget: Text(
        widget.data.statusText(context),
        style: context.font18().copyWith(
          fontWeight: FontWeight.w600,
        color: titleColor),
      ),
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    Web3SwapDetailEntity entity = widget.data;
    bool succeed = entity.swapStatus == MSXSwapDetailStatus.succeed;
    final String duration = entity.swapDuration;

    return Column(
      children: [
        Expanded(
            child:SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: Column(
                  children: [
                    const SizedBox(
                      height: 16,
                    ),
                    MSXRoundedNetworkImage(
                      context: context,
                      imageUrl: entity.toTokenLogo,
                      width: 48,
                      height: 48,
                    ),
                    const SizedBox(
                      height: 18,
                    ),
                    Center(
                      child: Text(entity.displayToAmount,
                        style: context.font18().copyWith(
                            fontWeight: MSXFontWeightXT.w500),),
                    ),
                    const SizedBox(
                      height: 2,
                ),
                if (succeed && duration.isNotEmpty)
                  Center(
                    child: Text(
                        context.l10n().swap_time_spent.format([duration]),
                        style: context.color3Size12()),
                  ),
                const SizedBox(
                      height: 15,
                    ),
                    item(context.l10n().swap_pay_token, entity.displayFromAmountNoPrefix),
                    if(succeed)
                      item(context.l10n().swap_slippage, showDefaultIfNullOrEmpty(entity.slippage)),

                    item(context.l10n().miner_fee, showDefaultIfNullOrEmpty(entity.txFee)),
                    if(succeed)
                      item(context.l10n().swap_executed_exchange_rate, showDefaultIfNullOrEmpty(entity.swapPrice)),

                    item(context.l10n().swap_receive_address,
                        MSXCommonUtils.formatLongString(showDefaultIfNullOrEmpty(entity.toAddress)),
                        wholeContent: entity.toAddress,
                        showCopyImg:entity.toAddress?.isNotEmpty ?? false),
                    item(
                      context.l10n().swap_trade_hash,
                      MSXCommonUtils.formatLongString(showDefaultIfNullOrEmpty(entity.txhash)),
                      wholeContent: entity.txhash,
                      showCopyImg: entity.txhash?.isNotEmpty ?? false,
                    ),
                    item(context.l10n().swap_create_time, MSXTimeUtils.formatTimestamp(entity.createAt)),
                  ],
                ),
              ),
            )
        ),
        SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.only(left: 16, right: 16),
          height: 48,
          child: Row(
            children: [
              Expanded(
                  child: Material(
                      borderRadius: BorderRadius.circular(24),
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          viewInBrowser(entity);
                        },
                        child: Container(
                          padding: const EdgeInsets.only(left: 6, right: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: context.cvColors().bgSecond,
                          ),
                          child: Center(
                            child: Text(
                              context.l10n().go_to_browser,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              style: context.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.w500,
                                  color: context.cvColors().textFirst),
                            ),
                          ),
                        ),
                      ))),
              SizedBox(width: 16),
              Expanded(
                  child: Material(
                      borderRadius: BorderRadius.circular(24),
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          createNewSwap();
                        },
                        child: Container(
                          padding: const EdgeInsets.only(left: 6, right: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: context.cvColors().bgInversePrimary,
                          ),
                          child: Center(
                            child: Text(
                              context.l10n().swap_create_new_deal,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: context.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.w500,
                                  color: context.cvColors().textInverseMain),
                            ),
                          ),
                        ),
                      ))),
            ],
          ),
        ),
        SizedBox(height: 8),
      ],
    );
  }

  Widget item(String title, String? content,
      {bool showCopyImg = false, String? wholeContent}) {
    return MSXWeb3SwapDetailItemWidget(
      title: title,
      content: content ?? "",
      showCopyImg: showCopyImg,
      wholeContent: wholeContent,
    );
  }

  void viewInBrowser(Web3SwapDetailEntity entity) {
    if (entity.chainId != null) {
      MSXChainService.ins.openChainBrowserById(
          txId: entity.txhash ?? "",
          chainId: entity.chainId!,
          context: context,
          hideDappBarIcon: true);
    } else {
      XCMToast.error(context.l10n().error_address);
    }
}

  void createNewSwap() {
    context.popToRoot();
  }

  String showDefaultIfNullOrEmpty(String? str) {
    if(str == null || str.isEmpty) {
      return '--';
    }

    return str;
  }

  // 每次进入刷新所在链主币价格
  void getMainTokenPrice() async {
    try {
      if (widget.data.chainId == null) {
        return;
      }
      var address = await MSXWeb3AccountService.ins.getAddress();
      String tokenAddress = mainToken;

      MSXWeb3WalletRepository().getTokenBalances(
          chainId: widget.data.chainId!.toString(),
          address: address,
          tokenAddressesList: [tokenAddress]).then((res) {
        TokenModel model = res.first.assetDetail
            .firstWhere((e) => e.tokenAddress == tokenAddress);
        if(model.tokenPrice != null && model.tokenPrice!.isNotEmpty) {
          widget.data.txFeeDollar = model.tokenPrice;
          setState((){});
        }

      }).onError((e, s) {
      });
    } catch (e) {}
  }

  @override
  MSXDealDetailController createController() {
    return MSXDealDetailController();
  }
}
