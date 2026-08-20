import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallets_create_mnemonic_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

class MSXWeb3WalletsCreateMnemonicPage extends StatefulWidget {
  const MSXWeb3WalletsCreateMnemonicPage(
      {super.key, required this.psw, this.createWalletError, this.isVault});

  final String psw;
  final bool? createWalletError;
  final bool? isVault;

  @override
  State<MSXWeb3WalletsCreateMnemonicPage> createState() =>
      MSX_Web3WalletsCreateMnemonicPageState();
}

class MSX_Web3WalletsCreateMnemonicPageState extends MSXWalletBaseState<
    MSXWeb3WalletsCreateMnemonicPage, MSXWeb3WalletsCreateMnemonicController> {
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      backIconShow: false,
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    // return _buildButton();
    return MSXEditOneButtonWidget(
      btnBgColor: context.cvColors().bgInversePrimary,
      btnTextColor: context.cvColors().textInverseMain,
      btnTxt: context.l10n().view_mnemonic,
      onClickCallback: () {
        context.push(MSXWeb3WalletsRouters.web3WalletViewMnemonic,
            extra: {MSXWeb3WalletsRouters.PSW_KEY: widget.psw,MSXWeb3WalletsRouters.IS_VAULT: widget.isVault});
      },
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    if (widget.createWalletError == true) {
      return Container();
    }
    return WillPopScope(
      onWillPop: () async {
        return true;
      },
      child: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(
                  height: 40,
                ),
                _buildBody(),
              ],
            )),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().create_mnemonic_title,
          style: context.boldNumber(),
        ),
        const SizedBox(height: 8),
        Wrap(
          runSpacing: 10,
          children: [
            _headerItem(true, context.l10n().create_mnemonic_tip1),
            const SizedBox(
              width: 19,
            ),
            _headerItem(false, context.l10n().create_mnemonic_tip2),
            const SizedBox(
              width: 19,
            ),
            _headerItem(false, context.l10n().create_mnemonic_tip3),
          ],
        )
      ],
    );
  }

  Widget _headerItem(bool isRight, String txt) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
          isRight
              ? MsximageAsset.assetSvgMsxWalletsRightImg
              : MsximageAsset.assetSvgMsxWalletsWrongImg,
          // colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
        ),
        Text(
          txt,
          style: context.font13().copyWith(fontSize: 12),
        )
      ],
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        _bodyItem(MsximageAsset.assetSvgMsxWalletsMnemonicWarn1Img,
            context.l10n().create_mnemonic_warn1),
        const SizedBox(
          height: 28,
        ),
        _bodyItem(MsximageAsset.assetSvgMsxWalletsMnemonicWarn2Img,
            context.l10n().create_mnemonic_warn2),
        const SizedBox(
          height: 28,
        ),
        _bodyItem(MsximageAsset.assetSvgMsxWalletsMnemonicWarn3Img,
            context.l10n().create_mnemonic_warn3),
        const SizedBox(
          height: 28,
        ),
        _bodyItem(MsximageAsset.assetSvgMsxWalletsMnemonicWarn4Img,
            context.l10n().create_mnemonic_warn4),
      ],
    );
  }

  Widget _bodyItem(String imgPath, String txt) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        // Container(
        //   height: 36,
        //   width: 36,
        //   decoration: BoxDecoration(
        //     color: Colors.grey,
        //     borderRadius: BorderRadius.circular(8),
        //   ),
        // ),
        SvgPicture.asset(
          context.asset(imgPath, noDark: true),
          width: 36,
          height: 36,
        ),
        const SizedBox(
          width: 20,
        ),
        Flexible(
            child: Text(
          txt,
          style: context.font14().medium(),
        ))
      ],
    );
  }

  Widget _buildButton() {
    return InkWell(
      onTap: () {
        context.push(MSXWeb3WalletsRouters.web3WalletViewMnemonic,
            extra: {MSXWeb3WalletsRouters.PSW_KEY: widget.psw});
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        alignment: Alignment.center,
        height: 48,
        decoration: BoxDecoration(
            color: context.cvColors().bgInversePrimary,
            borderRadius: BorderRadius.circular(24)),
        child: Text(context.l10n().view_mnemonic,
            style: context.h2().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: context.cvColors().textInverseMain)),
      ),
    );
  }

  @override
  MSXWeb3WalletsCreateMnemonicController createController() {
    return MSXWeb3WalletsCreateMnemonicController();
  }
}
