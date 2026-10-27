import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_string_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_private_key_dialog_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_clipboard_service.dart';
import 'package:msx/generated/jc_assets.dart';
import 'dart:math' as math;

///备份私钥
class MSXWeb3ShowPrivateKeyPage extends StatefulWidget {
  const MSXWeb3ShowPrivateKeyPage(
      {super.key, required this.psw, required this.walletData});
  final String psw;
  final WalletEntity walletData;

  @override
  State<MSXWeb3ShowPrivateKeyPage> createState() =>
      MSX_Web3ShowPrivateKeyPageState();
}

class MSXWeb3PriKeyData {
  ChainInfo chainInfo;
  List<Widget> iconList;
  String address;
  bool isFold;
  bool isShow;
  String key;
  MSXWeb3PriKeyData(
      {required this.chainInfo,
      required this.iconList,
      required this.address,
      required this.isFold,
      required this.isShow,
      required this.key});
}

class MSX_Web3ShowPrivateKeyPageState extends MSXWalletBaseState<
    MSXWeb3ShowPrivateKeyPage, MSXWeb3ShowPrivateKeyPageController> {
  @override
  void onInit() {
    super.onInit();
    controller.getPrivateKey(widget.psw, widget.walletData);
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(title: context.l10n().view_private);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() => Container(
          margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: ListView.builder(
              itemCount: controller.chainList.length,
              itemBuilder: (BuildContext context, int index) {
                MSXWeb3PriKeyData priKeyData = controller.chainList[index];
                return _getBox(priKeyData);
              }),
        ));
  }

  Widget _getBox(MSXWeb3PriKeyData priKeyData) {
    return Visibility(
        visible: priKeyData.key.isNotEmpty,
        child: Column(
          children: [
            _getChainCard(priKeyData),
            _getPrivateKey(priKeyData)
          ],
        ));
  }

  Widget _getChainCard(MSXWeb3PriKeyData priKeyData) {
    ChainInfo chainInfo = priKeyData.chainInfo;
    List<Widget> iconList = priKeyData.iconList;
    String address = priKeyData.address;
    bool isFold = priKeyData.isFold;
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      // height: 64,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            chainInfo.icon,
            width: 32,
            height: 32,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                chainInfo.name,
                style: context.cvColors().textFirst.s16W500,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(address.hideMiddle(),
                      style: context.cvColors().textThird.s12W500),
                  const SizedBox(width: 5),
                  Visibility(
                    visible: chainInfo.isEvm,
                      child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(4)),
                      child: Text("EVM",
                          style:
                              context.cvColors().textSecond.s11W500))),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: iconList,
              )
            ],
          ),
          const Expanded(child: SizedBox()),
          Transform.rotate(
              angle: isFold ? 0 : math.pi,
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxWeb3IcWeb3ArrowDown,
                width: 12,
                height: 12,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ))
        ],
      ),
    ).onTap(() {
      controller.onClickFold(priKeyData);
    });
  }

  Widget _getPrivateKey(MSXWeb3PriKeyData priKeyData) {
    bool isFold = priKeyData.isFold;
    bool isShow = priKeyData.isShow;
    String key = priKeyData.key;
    return Offstage(
        offstage: isFold,
        child: Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          child: Column(
            children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Container(
                    height: 120,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    color: context.cvColors().bgSecond,
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            Text(
                              key,
                              style:
                                  context.cvColors().textFirst.s14W500,
                            ),
                            const Expanded(child: SizedBox()),
                            Row(
                              children: [
                                const Expanded(child: SizedBox()),
                                SvgPicture.asset(
                                  MsximageAsset.assetSvgMsxSecurityEyeOpen,
                                  width: 20,
                                  height: 20,
                                  colorFilter: ColorFilter.mode(
                                      context.cvColors().textFirst,
                                      BlendMode.srcIn),
                                ).onTap(() {
                                  controller.onClickHide(priKeyData);
                                })
                              ],
                            )
                          ],
                        ),
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          color: context.cvColors().bgSecond,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                MsximageAsset.assetSvgMsxSecurityEyeClose,
                                width: 20,
                                height: 20,
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcIn),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                context
                                    .l10n()
                                    .view_private_or_mnemonic_warn,
                                style:
                                    context.cvColors().textFirst.s12W500,
                              ),
                            ],
                          ),
                        ).onTap(() {
                          controller.onClickShow(priKeyData);
                        }).onOffstage(() => isShow)
                      ],
                    ),
                  )),
              const SizedBox(height: 16),
              Row(children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 7),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: context.cvColors().borderStrong, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SvgPicture.asset(
                        MsximageAsset.assetSvgMsxWeb3Copy,
                        width: 18,
                        height: 18,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.l10n().jc_copy,
                        style: context.cvColors().textFirst.s12W500,
                      )
                    ],
                  ),
                ).onTap(() {
                  controller.onClickCopy(priKeyData);
                }),
              ]),
            ],
          ),
        ));
  }

  @override
  MSXWeb3ShowPrivateKeyPageController createController() {
    return MSXWeb3ShowPrivateKeyPageController(context);
  }
}

class MSXWeb3ShowPrivateKeyPageController extends MSXBaseController {
  BuildContext context;

  RxList<MSXWeb3PriKeyData> chainList = RxList();

  MSXWeb3ShowPrivateKeyPageController(this.context);

  Future<bool> getPrivateKey(String psw, WalletEntity walletData) async {
    MSXLoading.show();
    try {
      var encryptPriKey = walletData.priKey;
      var encryptSolPriKey = walletData.solPriKey;
      var encryptTronPriKey = walletData.tronPriKey;
      var priKey =
          await MSXWeb3AccountService.ins.decrypt(encryptPriKey, psw);
      var solPriKey =
          await MSXWeb3AccountService.ins.decrypt(encryptSolPriKey, psw);
      var tronPriKey =
          await MSXWeb3AccountService.ins.decrypt(encryptTronPriKey, psw);
      if (priKey?.isNotEmpty == true) {
        chainList.add(_parsePriKeyData("0x${priKey!}", walletData, MSXChainType.evm));
      }
      if (solPriKey?.isNotEmpty == true) {
        chainList.add(_parsePriKeyData(solPriKey!, walletData, MSXChainType.sol));
      }
      if (tronPriKey?.isNotEmpty == true) {
        chainList.add(_parsePriKeyData(tronPriKey!, walletData, MSXChainType.tron));
      }
      MSXLoading.dismiss();
      return true;
    } catch (e) {}
    MSXLoading.dismiss();
    return false;
  }

  MSXWeb3PriKeyData _parsePriKeyData(
      String key, WalletEntity walletData, MSXChainType type) {
    ChainInfo chainInfo;
    List<Widget> iconList = [];
    String address;
    switch (type) {
      case MSXChainType.evm:
        {
          chainInfo = MSXWeb3AccountService.ins.getCurrentChain();
          address = walletData.address;
          if (!chainInfo.isEvm) {
            chainInfo = gEthChainInfo;
          }
          List<ChainInfo> list = List.from(MSXChainService.ins.allChainInfo);
          list.removeWhere((c) => c.chainType != MSXChainType.evm);
          list.removeWhere((c) => c.chain == chainInfo.chain);
          for (int i = 0; i < list.length; i++) {
            ChainInfo c = list[i];
            if (i > 0) {
              iconList.add(const SizedBox(width: 6));
            }
            iconList.add(Image.asset(
              c.icon,
              width: 16,
              height: 16,
            ));
          }
        }
        break;
      case MSXChainType.sol:
        chainInfo = gSolanaChainInfo;
        address = walletData.solAddress;
        break;
      case MSXChainType.tron:
        chainInfo = gTronChainInfo;
        address = walletData.tronAddress;
        break;
    }
    return MSXWeb3PriKeyData(
        chainInfo: chainInfo,
        iconList: iconList,
        address: address,
        isFold: true,
        isShow: false,
        key: key);
  }

  onClickCopy(MSXWeb3PriKeyData priKeyData) {
    MSXCommonDialogWidget.show(
            context: context,
            child: const MSXPrivateKeyDialogWidget(
                type: MSXPrivateKeyDialogWidgetType.copyPrivateKey))
        .then((value) {
      if (value == true) {
        if (priKeyData.key.isNotEmpty) {
          MSXClipboardService()
              .copyWithAutoClear(context, priKeyData.key, seconds: 30);
          XCMToast.success(context.l10n().copy_success);
        }
      }
    });
  }

  onClickShow(MSXWeb3PriKeyData priKeyData) {
    MSXCommonDialogWidget.show(
            context: context,
            child: const MSXPrivateKeyDialogWidget(
                type: MSXPrivateKeyDialogWidgetType.showPrivateKey))
        .then((value) {
      if (value == true) {
        priKeyData.isShow = true;
        int index = chainList.indexOf(priKeyData);
        chainList.replaceRange(index, index+1, [priKeyData]);
      }
    });
  }

  onClickHide(MSXWeb3PriKeyData priKeyData) {
    priKeyData.isShow = false;
    int index = chainList.indexOf(priKeyData);
    chainList.replaceRange(index, index+1, [priKeyData]);
  }

  onClickFold(MSXWeb3PriKeyData priKeyData) {
    priKeyData.isFold = !priKeyData.isFold;
    int index = chainList.indexOf(priKeyData);
    chainList.replaceRange(index, index+1, [priKeyData]);
  }
}
