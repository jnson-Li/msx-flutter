import 'package:flutter/services.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_dialog_utils.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_setups_wallet_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_input_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_my_wallet_address_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';

class MSXWeb3MyWalletAddressPage extends StatefulWidget {
  const MSXWeb3MyWalletAddressPage({super.key, required this.walletData});

  final WalletEntity walletData;

  @override
  State<MSXWeb3MyWalletAddressPage> createState() => MSX_Web3MyWalletAddressPageState();
}

class MSX_Web3MyWalletAddressPageState extends MSXWalletBaseState<MSXWeb3MyWalletAddressPage, MSXWeb3MyWalletAddressController> {
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().my_wallet_address,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() {
      return ListView.builder(
          itemCount: controller.chainList.length,
          itemBuilder: (context, index) {
            return item(index);
          });
    });
  }

  Widget item(int index) {
    var chain = controller.chainList[index];
    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 16 : 0),
      padding: EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 12),
      child: Row(
        children: [
          Image.asset(
            chain.icon,
            width: 32,
            height: 32,
          ),
          const SizedBox(
            width: 12,
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                chain.chain,
                style: context.font16().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                    ),
              ),
              Text(
                MSXCommonUtils.formatLongString(controller.getAddress(chain.chainType, widget.walletData)),
                style: context.font12().copyWith(
                      color: context.cvColors().textThird,
                      fontWeight: MSXFontWeightXT.regular,
                    ),
              )
            ],
          ),
          const Spacer(),
          InkWell(
            onTap: () {
              MSXWeb3AccountService.ins.isBackUp().then((value) {
                if (!value) {
                  showUnSetUpProcess();
                } else {
                  var address = controller.getAddress(chain.chainType, widget.walletData);
                  Clipboard.setData(ClipboardData(text: address));
                  XCMToast.success(context.l10n().copy_success);
                }
              });
            },
            child: SvgPicture.asset(
              width: 18,
              height: 18,
              context.asset(MsximageAsset.assetSvgMsxWeb3Copy, noDark: true),
              colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
            ),
          )
        ],
      ),
    );
  }

  //没备份展示备份逻辑
  void showUnSetUpProcess() async {
    await showBackupWalletWidget(context, toBackup: () {
      Navigator.pop(context);
      inputPswAndNext();
    });
  }

  //输入密码，和进入下一步
  void inputPswAndNext() {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXSingleInputWidget(confirmCallback: (psw) {
          MSXCommonUtils.checkPsw(context, widget.walletData.source, psw).then((value) {
            if (value) {
              MSXCommonUtils.toNext(context, widget.walletData.source, psw, isBackups: true);
            }
          });
        }));
  }

  @override
  createController() {
    return MSXWeb3MyWalletAddressController();
  }
}
