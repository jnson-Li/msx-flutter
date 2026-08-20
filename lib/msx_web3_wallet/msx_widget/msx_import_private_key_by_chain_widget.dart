import 'package:dartx/dartx.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_render_img_widget.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_import_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

enum MSXImportChainType { evm, tron }

typedef ConfirmCallback = Function(MSXImportChainType);

Future<MSXImportChainType?> showImportPriKeyByChainWidget(
    BuildContext context) {
  return MSXCommonDialogWidget.show<MSXImportChainType>(
      context: context, child: const MSXImportPriKeyByChainWidget());
}

class MSXImportPriKeyByChainWidget extends StatelessWidget {
  const MSXImportPriKeyByChainWidget({super.key});

  MSXWeb3WalletsImportController get importController =>
      Get.find<MSXWeb3WalletsImportController>();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Column(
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
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Text(
              context.l10n().web3_import_add_account,
              style: context.font18().semiBold(),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(
                top: 16, bottom: 16, left: 20, right: 20),
            child: Text(
              context.l10n().web3_import_add_account_content,
              style: context.font14().regular(),
            ),
          ),
        ),
        Obx(() {
          return Column(
            children: [
              item(context, MSXImportChainType.evm),
              item(context, MSXImportChainType.tron)
            ],
          );
        }),
        MSXEditOneButtonWidget(
          btnTxt: context.l10n().confirm,
          onClickCallback: () {
            onTapConfirm(context);
          },
        )
      ],
    ));
  }

  onTapConfirm(BuildContext context) async {
    var value = importController.inputTxt.value;
    var importType = importController.importType.value;
    WalletEntity? walletData;
    //这里需要判断私钥格式
    Wallet? wallet;
    switch (importType) {
      case MSXImportChainType.evm:
        {
          wallet =
              await WalletCoreApi().importWalletByPrivateKey("evm", value);
          walletData = await MSXDao.ins.wallet
              .getWalletsByAddress(wallet.address.toLowerCase());
          if (walletData != null) {
            XCMToast.error(context.l10n().web3_import_error_address_repeat);
            return;
          }
        }
        break;
      case MSXImportChainType.tron:
        {
          wallet = await WalletCoreApi()
              .importWalletByPrivateKey("tron", value);
          walletData =
              await MSXDao.ins.wallet.getTronWalletsByAddress(wallet.address);
          if (walletData != null) {
            XCMToast.error(context.l10n().web3_import_error_address_repeat);
            return;
          }
        }
        break;
    }
    context.popHybrid(importType);
  }

  Widget item(BuildContext context, MSXImportChainType type) {
    String title;
    List<String> icons;
    switch (type) {
      case MSXImportChainType.evm:
        title = "EVM";
        icons = MSXChainService()
            .allChainInfo
            .filter((e) => e.isEvm)
            .map((e) => e.icon)
            .toList();
        break;
      case MSXImportChainType.tron:
        title = gTronChainInfo.name;
        icons = [gTronChainInfo.icon];
        break;
    }

    return Container(
      height: 67,
      color: type == importController.importType.value
          ? context.cvColors().bgSecond
          : context.cvColors().bgFirst,
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: InkWell(
        onTap: () async {
          importController.importType.value = type;
        },
        child: Center(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: context.cvColors().textFirst.s14W500,
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Row(
                    children: icons.map((e) {
                      return MSXRenderImgWidget(
                          imgPath: e, width: 20, height: 20).extStyle(margin: const EdgeInsets.only(right: 20));
                    }).toList(),
                  ),
                ],
              )),
              const Spacer(),
              Visibility(
                  visible: importController.importType.value == type,
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxWalletsWeb3CheckImg,
                          noDark: true),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().iconFillColor,
                          BlendMode.srcIn))),
            ],
          ),
        ),
      ),
    );
  }
}
