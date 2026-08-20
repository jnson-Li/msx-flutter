import 'dart:io';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_change_chain_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_input_crpyto_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_custom_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';
import 'package:msx/generated/jc_assets.dart';

/**
 * 自定义代币
 */
class MSXCustomCrypto extends StatefulWidget {
  const MSXCustomCrypto({
    super.key,
  });
  @override
  State<StatefulWidget> createState() {
    return MSXCustomCryptoState();
  }
}

class MSXCustomCryptoState
    extends MSXWalletBaseState<MSXCustomCrypto, MSXWeb3CustomCryptoController> {
  @override
  MSXWeb3CustomCryptoController createController() {
    return MSXWeb3CustomCryptoController();
  }

  @override
  void onInit() {
    super.onInit();
    controller.loadData();
    controller.textFieldController.addListener(() {
      if (controller.textFieldController.text.isNotEmpty) {
        if (controller.chainInfo.value != null) {
          bool isAddressValid = controller.checkBtnEnable(
              context, controller.textFieldController.text, chainType: controller.chainInfo.value!.chainType);
          if (isAddressValid) {
              controller.getTokenInfo2(context, controller.chainInfo.value!);
          }
        }
      } else {
        controller.canNext.value = false;
      }
    });
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().add_self_coin,
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return Obx(() {
      return MSXEditOneButtonWidget(
        btnTxt: context.l10n().confirm,
        isEnable: controller.canNext.value,
        onClickCallback: () {
          controller.addCoin(context).then((value) {
            if (value) {
              Get.find<MSXWalletHomeTabWalletController>().getAllChainList();
              context.popUntil(MSXWeb3WalletsRouters.web3WalletContainer);
              XCMToast.success(context.l10n().add_coin_success);
            } else {
              // XCMToast.error(context.l10n().add_error);
              XCMToast.error(controller.errorMsg.value);
            }
          });
        },
      );
    });
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      children: [
        Expanded(
            child: SingleChildScrollView(
          child: Column(children: [
            Obx(() {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  showChangeChainWidget(context, selectChainId: controller.chainInfo.value?.chainId ?? 1
                  ).then((chainId) async {
                    if (chainId != null)  {
                      var injectChainInfo = MSXChainService.ins
                          .findChainInfoById(chainId: chainId);
                      controller.chainInfo.value = injectChainInfo;
                    }
                  });
                },
                child: MSXInputTextWidget(
                  title: context.l10n().network,
                  leftIconWidget: Image.asset(
                      controller.chainInfo.value?.icon ?? "",
                      width: 16,
                      height: 16),
                  leftText: controller.chainInfo.value?.name ?? "",
                  rightIcon: MsximageAsset.assetSvgMsxC2cTriangleDown,
                  marginTop: 12,
                ),
              );
            }),
            Obx(() {
              return MSXInputTextWidget(
                title: context.l10n().on_chain_kline_contract_address,
                hint: context.l10n().enter_contract_address,
                canInput: true,
                inputRightClick: () {
                  controller.textFieldController.text = "";
                  controller.errorMsg.value = "";
                  controller.address.value = "";
                },
                rightIcon: controller.address.value.isNotEmpty
                    ? MsximageAsset.assetSvgMsxIconsSearchCleanIcon
                    : '',
                errorMsg: controller.errorMsg.value,
                mController: controller.textFieldController,
              );
            }),
            Obx(() => MSXInputTextWidget(
                  title: context.l10n().coin_symbol,
                  leftText: controller.symbol.value
                ).onVisible(() => controller.canNext.value)),
            Obx(() => MSXInputTextWidget(
                  title: context.l10n().coin_decimal,
                  leftText: controller.rxDecimal.value,
                ).onVisible(() => controller.canNext.value)),
          ]),
        )),
        SizedBox(
          height: 12,
        ),
        Text(
          context.l10n().web3_custom_crypto_tips,
          style: context.cvColors().red.s14W400,
        )
      ],
    ).intoPadding(padding: EdgeInsets.only(left: 20, right: 20, bottom: 0));
  }
}
