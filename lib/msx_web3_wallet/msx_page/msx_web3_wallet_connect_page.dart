import 'dart:convert';
import 'dart:typed_data';

import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:reown_walletkit/reown_walletkit.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_connect_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_wallet_connect_account.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_display_wallet_connect_supported_chains.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_wallet_connect_loading_widget.dart';

class MSXWeb3WalletConnectPage extends StatefulWidget {
  const MSXWeb3WalletConnectPage(
      {super.key,
      this.sessionAuthData,
      this.pairingData,
      required this.isSessionAuth});

  final SessionAuthRequest? sessionAuthData;
  final SessionProposalEvent? pairingData;
  final bool isSessionAuth;

  @override
  State<MSXWeb3WalletConnectPage> createState() => MSX_Web3WalletConnectPageState();
}

class MSX_Web3WalletConnectPageState extends MSXWalletBaseState<MSXWeb3WalletConnectPage,
    MSXWeb3WalletConnectController> {
  String dappName = "";
  String dappURL = "";

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().wallet_connect_en,
    );
  }

  @override
  void initState() {
    dappName = widget.isSessionAuth
        ? widget.sessionAuthData!.requester.metadata.name
        : widget.pairingData!.params.proposer.metadata.name;
    dappURL = widget.isSessionAuth
        ? widget.sessionAuthData!.requester.metadata.url
        : widget.pairingData!.params.proposer.metadata.url;
    controller.getChainListFromProposalOrAuth(
        sessionAuth: widget.sessionAuthData,
        sessionProposal: widget.pairingData);
    controller.getWalletList();
    super.initState();
  }

  @override
  void onReady() {
    super.onReady();
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return SafeArea(
      bottom: true,
      minimum: EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: MSXRowTwoButtonWidget2(
          rightBtnEnable: true,
          leftClick: () {
            controller.cancelSessionConnection(
                pairingData: widget.pairingData!,
                isSessionAuth: widget.isSessionAuth,
                context: context);
          },
          rightTxt: context.l10n().connect_wallet,
          rightClick: () {
            if (widget.isSessionAuth) {
              controller.approveSessionAuthConnection(
                  sessionAuthData: widget.sessionAuthData!, context: context);
            } else {
              controller.approveSessionProposalConnection(
                  pairingData: widget.pairingData!, context: context);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: SmartRefresher(
        controller: controller.refreshController,
        enablePullUp: false,
        enablePullDown: true,
        child: Column(
          children: [
            const SizedBox(
              height: 40,
            ),
            SvgPicture.asset(
              width: 62,
              height: 62,
              context.asset(MsximageAsset.assetSvgMsxWeb3IcWalletConnect, noDark: true),
            ),
            const SizedBox(
              height: 8,
            ),
            Text(
              dappName,
              textAlign: TextAlign.center,
              style: context.font22().copyWith(fontWeight: MSXFontWeightXT.w700),
            ),
            const SizedBox(
              height: 5,
            ),
            Text(
              dappURL,
              style: context.font13(),
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              context.l10n().request_connect_wallet,
              style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
            ),
            const SizedBox(
              height: 32,
            ),
            InkWell(onTap: () {
              showAccountSheet();
            }, child: roundItem(childWidget: Obx(() {
              return Row(
                children: [
                  Container(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          controller.selectedWallet.value == null
                              ? "--"
                              : controller.selectedWallet.value!
                              .displayName(context)
                              .length >
                              10
                              ? controller.selectedWallet.value!
                              .displayName(context)
                              .substring(0, 10) +
                              '...'
                              : controller.selectedWallet.value!
                              .displayName(context),
                          style: context
                              .font16()
                              .copyWith(fontWeight: MSXFontWeightXT.w500),
                        ),
                        Text(
                          controller.selectedWallet.value == null
                              ? "--"
                              : MSXCommonUtils.formatLongString(
                                  controller.selectedAddress.value),
                          maxLines: 2,
                          style: context.font13(),
                        )
                      ],
                    ),
                  ),
                  Spacer(),
                  Text(
                    "\$${controller.selectedBalance.value}",
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.w500),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight,
                    width: 16,
                    height: 16,
                  )
                ],
              );
            }))),
            const SizedBox(
              height: 12,
            ),
            InkWell(
              onTap: () {
                showChainsSheet();
              },
              child: roundItem(
                  childWidget: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${context.l10n().supported_chains} (${controller.chainInfoList.length})",
                        style: context
                            .font16()
                            .copyWith(fontWeight: MSXFontWeightXT.w500),
                      ),
                      const SizedBox(
                        height: 8,
                      ),
                      Container(
                        height: 30,
                        child: ListView.builder(
                          shrinkWrap: true,
                          scrollDirection: Axis.horizontal,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: chainItem(
                                  controller.chainInfoList[index].icon),
                            );
                          },
                          itemCount: controller.chainInfoList.length,
                        ),
                      )
                    ],
                  ),
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight,
                    width: 16,
                    height: 16,
                  )
                ],
              )),
            ),
            const SizedBox(
              height: 40,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                context.l10n().dapp_permissions_title,
                style: context.font17(),
              ),
            ),
            SizedBox(
              height: 15,
            ),
            InkWell(
              onTap: () {},
              child: Row(
                children: [
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWeb3DappPermissionOneImg,
                    width: 24,
                    height: 24,
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    context.l10n().dapp_permission_wallet_balance,
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 13,
            ),
            InkWell(
              onTap: () {},
              child: Row(
                children: [
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWeb3DappPermissionTwoImg,
                    width: 24,
                    height: 24,
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    context.l10n().dapp_permission_sign_request,
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget roundItem({required Widget childWidget}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: context.cvColors().divideSecondLine, width: 0.5),
      ),
      child: childWidget,
    );
  }

  Widget chainItem(String chainPath) {
    return MSXRoundedNetworkImage(
      context: context,
      imageUrl: chainPath,
      width: 24,
      height: 24,
    );
  }

  void showAccountSheet() {
    showCommonSelfWidgetDialog(
      context,
      MSXChangeWalletConnectAccount(),
      maxHeightPercent: 0.35,
      isInputWidget: false,
    );
  }

  void showChainsSheet() {
    showCommonSelfWidgetDialog(
      context,
      MSXDisplayWalletConnectSupportedChains(
        title: context.l10n().authorize_networks,
        chainList: controller.chainInfoList,
        walletData: controller.selectedWallet.value!,
      ),
      maxHeightPercent: 0.45,
      isInputWidget: false,
    );
  }

  @override
  MSXWeb3WalletConnectController createController() {
    return MSXWeb3WalletConnectController();
  }
}
