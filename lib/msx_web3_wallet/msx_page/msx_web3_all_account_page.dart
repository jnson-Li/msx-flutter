import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_all_account_controller.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

class MSXWeb3AllAccountPage extends StatefulWidget {
  const MSXWeb3AllAccountPage({
    super.key,
    required this.totalAsset,
    required this.uni,
    required this.walletAssetMap,
  });

  final String totalAsset;
  final String uni;
  final Map<dynamic, dynamic> walletAssetMap;

  @override
  State<MSXWeb3AllAccountPage> createState() => MSX_Web3AllAccountPageState();
}

class MSX_Web3AllAccountPageState
    extends MSXWalletBaseState<MSXWeb3AllAccountPage, MSXWeb3AllAccountController> {
  @override
  void onInit() {
    controller.totalAsset.value = widget.totalAsset;
    controller.uni.value = widget.uni;
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return const MSXJCAppBar();
  }

  @override
  Widget? buildBottomNavigationBar(BuildContext context) {
    return MSXEditOneButtonWidget(
      btnTxt: context.l10n().add_wallets,
      onClickCallback: () {
        if (controller.walletList.length >= 20) {
          XCMToast.error(context.l10n().web3_account_limit);
          return;
        }
        context.push(MSXWeb3WalletsRouters.WEB3_NEW_WALLET, extra: true);
      },
      isEnable: true,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() {
      return Padding(
        padding: const EdgeInsets.only(left: 20, right: 20, top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Visibility(
                visible: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n().total_asset_amount,
                      style: context
                          .font14()
                          .copyWith(fontWeight: MSXUIConstants.fontWeight500),
                    ),
                    const SizedBox(
                      height: 8,
                    ),
                    // Text("\$${MSXNumberUtils.commonFormatNumber(input:controller.totalAsset.value)}", style: context.font30().copyWith(fontWeight: MSXUIConstants.fontWeight500),),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                              text:
                                  "${MSXNumberUtils.visSymbol(controller.totalAsset.value) ? "\$" : ""}"
                                  "${MSXNumberUtils.totalAsset(controller.totalAsset.value)}",
                              style: context
                                  .font30()
                                  .copyWith(fontWeight: FontWeight.w700)),
                          // WidgetSpan(
                          //   child: SizedBox(
                          //     width: 5,
                          //   ),
                          // ),
                          // TextSpan(
                          //     text: controller.uni.value, style: context.h3().copyWith(fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Divider(
                      height: 1,
                      color: context.cvColors().borderGutter,
                    ),
                  ],
                )),
            Expanded(
                child: ListView.builder(
              itemCount: controller.walletList.length,
              itemBuilder: (context, index) {
                return item(index);
              },
            )),
          ],
        ),
      );
    });
  }

  Widget item(int index) {
    return Obx(() {
      return InkWell(
          onTap: () async {
            MSXLoading.show();
            try {
              await controller.setSelectWallet(
                  account: controller.walletList[index].account,
                  userId: controller.walletList[index].userId);
              await controller.getWalletList();
              Get.find<MSXWalletHomeTabWalletController>().switchAccount(context);
              context.pop(true);
            } catch (e) {
            } finally {
              MSXLoading.dismiss();
            }

            controller.walletList.refresh();
            // context.pop();
          },
          child: Stack(
            children: [
              Visibility(
                  visible: controller.selectIndex.value == index,
                  child: Positioned(
                    right: 0,
                    top: 22,
                    child: SvgPicture.asset(
                      MsximageAsset.assetSvgMsxWeb3ItemSelectImg,
                      width: 30,
                      height: 30,
                    ),
                  )),
              Container(
                height: 60,
                padding: const EdgeInsets.only(left: 16, right: 16),
                margin: const EdgeInsets.only(top: 22),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                        color: controller.selectIndex.value == index
                            ? context.cvColors().main
                            : context.cvColors().borderSubtle,
                        width: controller.selectIndex.value == index ? 2 : 1)),
                child: Row(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              "${controller.walletList[index].displayName(context).length > 10 ? controller.walletList[index].displayName(context).substring(0, 10) + '...' : controller.walletList[index].displayName(context)}",
                              style: context.font16().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                            ),
                            const SizedBox(width: 8,),
                            if (controller.walletList[index].isVault.toLowerCase() == 'true')
                              Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff00c080).withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  child: Text(context.l10n().safewallet_vault_title,
                                    style: context.font12().copyWith(
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xff00c080)

                                    ),
                                  )
                              ),
                          ],
                        ),
                        Visibility(
                          visible: false,
                          child: Text(
                            "${MSXNumberUtils.visSymbol(getItemAssets(index)) ? "\$" : ""}"
                            "${MSXNumberUtils.totalAsset(getItemAssets(index))}",
                            style: context.font12().copyWith(
                                  color: context.cvColors().textThird,
                                  fontWeight: MSXFontWeightXT.regular,
                                ),
                          ),
                        )
                      ],
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        context.push(MSXWeb3WalletsRouters.WEB3_WALLET_EDIT,
                            extra: {
                              MSXWeb3WalletsRouters.WALLET_INFO:
                                  controller.walletList[index],
                            });
                                            },
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: SvgPicture.asset(
                          width: 12,
                          height: 12,
                          context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3More,
                              noDark: true),
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcATop),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ],
          ));
    });
  }

  String getItemAssets(int index) {
    var itemAssets = "0";
    if (widget.walletAssetMap.isNotEmpty) {
      Decimal total = Decimal.zero;
      for (var entry in widget.walletAssetMap.entries) {
        if (entry.key != null &&
            entry.key == controller.walletList[index].address &&
            entry.value != null &&
            entry.value.isNotEmpty) {
          total = Decimal.parse(entry.value.toString());
          itemAssets = total.toString();
          break;
        }
      }
    }
    return itemAssets;
  }

  @override
  MSXWeb3AllAccountController createController() {
    return MSXWeb3AllAccountController();
  }
}
