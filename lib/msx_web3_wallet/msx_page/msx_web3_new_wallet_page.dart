import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_input_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_all_account_controller.dart';

class MSXWeb3NewWalletPage extends StatelessWidget {
  final bool? isWeb3Push;
  const MSXWeb3NewWalletPage({super.key, this.isWeb3Push = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context),
      body: buildBody(context),
    );
  }

  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().add_conncet_wallet,
    );
  }

  Widget buildBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 8),
        buildItem(context,
            title: context.l10n().create_new_account,
            icon: MsximageAsset.assetSvgMsxWeb3IcWeb3Create,
            subTitle: context.l10n().create_new_chains_account, onTap: () {
          onTapCreate(context);
        }),
        buildItem(context,
            title: context.l10n().import_account,
            icon: MsximageAsset.assetSvgMsxWeb3IcWeb3Import,
            subTitle: context.l10n().import_wallet_by_private_mnemonic,
            onTap: () {
          onTapImport(context);
        }),
        
      ],
    );
  }

  Widget buildItem(BuildContext context,
      {required String title,
      required String icon,
      required String subTitle,
      required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
      child: Row(
        children: [
          SvgPicture.asset(icon,
              width: 32,
              height: 32,
              colorFilter:
                  ColorFilter.mode(context.cvColors().main, BlendMode.srcATop)),
          SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                softWrap: true,
                style: context
                    .font18()
                    .medium()
                    .copyWith(color: context.cvColors().textFirst),
              ),
              Text(
                subTitle,
                softWrap: true,
                style: context
                    .font14()
                    .copyWith(color: context.cvColors().textThird),
              )
            ],
          )),
          SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcATop)),
        ],
      ),
    ).onTap(() {
      onTap.call();
    });
  }

  void onTapCreate(BuildContext context) async {
    final type = await showJuSelectCreateWalletTypeDialog(context, MSXWalletAddType.create);
    if (type != null) {
      // 确保 MSXWeb3AllAccountController 已经注册
      if (!Get.isRegistered<MSXWeb3AllAccountController>()) {
        Get.put(MSXWeb3AllAccountController());
      }
      MSXWeb3AccountService.ins.getPwd(context).then((psw) {
        if (type.name == 'normal') {
          MSXWeb3AccountService.ins.getPrivateKey(pwd: psw).then((privateKey) {
            context.push(MSXWeb3WalletsRouters.WEB3_NEW_ACCOUNT,
                extra: {MSXWeb3WalletsRouters.PSW_KEY: psw});
          }).catchError((err) {
            XCMToast.error(context
                .l10n()
                .error_psw);
          });
        }else {
          MSXWeb3AccountService.ins.addUser(true, psw, isVault: true).then((value){
            context.push(MSXWeb3WalletsRouters.web3WalletCreateMnemonic,
                extra: {MSXWeb3WalletsRouters.PSW_KEY: psw, MSXWeb3WalletsRouters.IS_VAULT: true}); //todo是否来自保险库
          }); //这个方法可以创建不同助记词
        }
      });
    }
  }

  void onTapImport(BuildContext context) async {
    final type = await showJuSelectCreateWalletTypeDialog(context, MSXWalletAddType.import);
    if (type != null) {
      MSXWeb3AccountService.ins.getPwd(context).then((psw) {

          context.push(MSXWeb3WalletsRouters.web3WalletImport,
              extra: {
                MSXWeb3WalletsRouters.PSW_KEY: psw,
                MSXWeb3WalletsRouters.IS_VAULT: type.name == 'vault' ? true : false,
              });
        });
    }
  }
}
