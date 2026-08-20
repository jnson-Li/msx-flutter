import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_utils/msx_vault_number_utils.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_deal_detail_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_withdraw_list_model.dart';

class MSXSafetyDealDetailPage extends StatefulWidget {
  final SafetyWithdrawListItemModel recordModel;


  const MSXSafetyDealDetailPage(
      {super.key, required this.recordModel});

  @override
  State<MSXSafetyDealDetailPage> createState() => MSX_SafetyDealDetailPageState();
}

class MSX_SafetyDealDetailPageState
    extends MSXWalletBaseState<MSXSafetyDealDetailPage, MSXSafetyDealDetailController> {
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().safety_wallet_details,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(
          height: 24,
        ),
        diffTypeImg(),
        const SizedBox(
          height: 8,
        ),
        Text(
          "${context.l10n().safety_wallet_withdraw}  ${diffTxt()}",
          style: context.cvColors().textFirst.s14W400,
        ),
        const SizedBox(
          height: 16,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20,),
          child: amountTxt(),

        ),
        const SizedBox(
          height: 24,
        ),
        Container(
          height: 0.5,
          color: context.cvColors().borderGutter,
        ),
        const SizedBox(
          height: 24,
        ),
        rowItemWidget(title: "Gas", content:
        // "${widget.recordModel.amount} ${widget.recordModel.currency}")
    "${MSXNumberUtils.commonAmountFormatNumber(input: "${widget.recordModel.tx_fee}", decimalDigits:widget.recordModel.token_decimal ?? 8)} JU",),

        rowItemWidget(title: context.l10n().time, content: "${MSXTimeUtils.formatTimestamp(widget.recordModel.tx_time)}"),
        rowItemWidget(
            title: context.l10n().safety_wallet_hash_value,
            content: widget.recordModel.tx_hash ?? "--",
            hasImg: true,
            showUnderLine: true,
            contentOnTap: () {
              var mChainInfo = isTestEnv ? gJuTestNetChainInfo : gJuChainInfo;
              var url = '${mChainInfo.browser}${widget.recordModel.tx_hash}';
              pushToWebView(url: url, title: widget.recordModel.token_symbol);
            }),
        Visibility(
            visible: false,
            child: InkWell(
              onTap: () async {
                var mChainInfo = isTestEnv ? gJuTestNetChainInfo : gJuChainInfo;
                var url = '${mChainInfo.browser}${widget.recordModel.tx_hash}';
                pushToWebView(url:url,title: widget.recordModel.token_symbol);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20,vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(6),
                  ),
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxSpotDealNotSucccessTipsIcon, noDark: true),
                      width: MSXUIConstants.px_16,
                      height: MSXUIConstants.px_16,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcATop)),
                    const SizedBox(width: 8,),
                    Text(
                      context.l10n().safety_wallet_withdraw_unarrive_tip,
                      style: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.w400
                      ),
                    ),
                    const Spacer(),
                    SvgPicture.asset(
                      width: 12,
                      height: 12,
                      context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight,noDark: true),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  String diffTxt() {
    if (widget.recordModel.status == "1") {
      return context.l10n().safety_wallet_progressing;
    } else if (widget.recordModel.status =="2") {
      return context.l10n().safety_wallet_successfully;
    } else if (widget.recordModel.status == "3") {
      return context.l10n().safety_wallet_failed;
    } else {
      return "";
    }
  }

  Widget amountTxt() {
    return Text(
        "${MSXNumberUtils.commonAmountFormatNumber(input: "-${widget.recordModel.amount}", decimalDigits: widget.recordModel.token_decimal??8)} ${widget.recordModel.token_symbol}",
        textAlign: TextAlign.center,
        style: context.cvColors().textFirst.s32W600);
  }

  Widget diffTypeImg() {
    if (widget.recordModel.status == "1") {
      return SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxSpotDealProcessIcon, noDark: true),
        width: MSXUIConstants.px_40,
        height: MSXUIConstants.px_40,
      );
    } else if (widget.recordModel.status == "2") {
      return SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxSpotDealSuccessIcon, noDark: true),
        width: MSXUIConstants.px_40,
        height: MSXUIConstants.px_40,
      );
    } else if (widget.recordModel.status == "3") {
      return SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxSpotDealFailIcon, noDark: true),
        width: MSXUIConstants.px_40,
        height: MSXUIConstants.px_40,
      );
    } else {
      return SizedBox(
        width: MSXUIConstants.px_40,
        height: MSXUIConstants.px_40,
      );
    }
  }

  Widget rowItemWidget(
      {required String title, required String content, bool hasImg = false,bool showUnderLine = false,VoidCallback? contentOnTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Text(
            "$title",
            style: context.cvColors().textThird.s14W400,
          ),
          const Spacer(),
          GestureDetector(
            onTap: contentOnTap,
            child: Text(
              hasImg ? MSXCommonUtils.formatLongString(content) : "$content",
              style: context.cvColors().textFirst.s14W500.copyWith(
                  decoration:
                  showUnderLine ? TextDecoration.underline : null
              ),
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          Visibility(
              visible: hasImg,
              child: InkWell(
                onTap: () {
                  if (widget.recordModel.tx_hash != null &&
                      widget.recordModel.tx_hash!.isNotEmpty) {
                    Clipboard.setData(
                        ClipboardData(text: widget.recordModel.tx_hash!));
                    XCMToast.success(context.l10n().copy_success);
                  }
                },
                child:Row(
                  children: [
                    SvgPicture.asset(
                      width: MSXUIConstants.px_16,
                      height: MSXUIConstants.px_16,
                      context.asset(MsximageAsset.assetSvgMsxSpotCopyIcon,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 5,),
                  ],
                )

              ))
        ],
      ),
    );
  }

  @override
  MSXSafetyDealDetailController createController() {
    return MSXSafetyDealDetailController();
  }
}
