import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';

class MSXWeb3SwitchButtonNew extends StatelessWidget {
  final bool fromWeb3;
  final bool isWeb3MainPage;
  final Function()? callback;

  const MSXWeb3SwitchButtonNew(
      {required this.fromWeb3, super.key, this.callback, this.isWeb3MainPage = false});

  @override
  Widget build(BuildContext context) {
    if (fromWeb3) {
      return Container(
          height: 44,
          alignment: Alignment.center,
          margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          child: Stack(
            children: [
              Row(
                children: [
                  Visibility(
                      visible: isWeb3MainPage,
                      child: InkWell(
                        onTap: callback,
                        child: SvgPicture.asset(
                          width: 18,
                          height: 18,
                          context.asset(MsximageAsset.assetSvgMsxWeb3NewSetting, noDark: true),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn,
                          ),
                        ),
                      )),
                  Expanded(
                    child: Center(
                      child: InkWell(
                        onTap: () {
                          try {
                            showHomeModeSelectionBottomSheet(
                                context, MSXHomeModeSelectionType.web3wallet, (type) {
                              handleNavigationChangedMode(context, type);
                            });
                          } catch (e) {
                          }
                        },
                        child: Container(
                          height: 32,
                          margin: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
                          padding: const EdgeInsets.only(
                            left: MSXUIConstants.px_15 + 16,
                            right: 16,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
                            color: context.cvColors().bgSecond,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  context.l10n().web3_switch_wallet,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: context.cvColors().textFirst,
                                    fontSize: 14,
                                    height: 20 / 14,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              SvgPicture.asset(
                                context.asset(MsximageAsset.assetSvgMsxHomeNavigationDropdown,
                                    noDark: true),
                                height: 24,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Visibility(
                  visible: isWeb3MainPage,
                  child: Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          InkWell(
                            onTap: () {
                              context.push(MSXWeb3WalletsRouters.WEB3_CONNECTED_DAPP_PAGE);
                              Get.find<MSXWalletHomeTabWalletController>()
                                  .setIsConnectedDappPageRoute(value: true);
                            },
                            child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxWeb3LinkWalletImg, noDark: true),
                              colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcIn,
                              ),
                              height: 20,
                              width: 20,
                            ),
                          ),
                          const SizedBox(
                            width: 21,
                          ),
                          InkWell(
                            onTap: () {
                              context.push(MSXWeb3WalletsRouters.WEB3_QR_PAGE);
                              Get.find<MSXWalletHomeTabWalletController>()
                                  .setIsConnectedDappPageRoute(value: false);
                            },
                            child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxWeb3ScanQrImg, noDark: true),
                              colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcIn,
                              ),
                              height: 20,
                              width: 20,
                            ),
                          )
                        ],
                      )))
            ],
          ));
    }
    return Container(
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Center(
        // 使用Center替代Row，使内容居中
        child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: context.cvColors().bgThird, borderRadius: BorderRadius.circular(17)),
              child: Row(
                mainAxisSize: MainAxisSize.min, // 使用min确保Row不会扩展
                children: [
                  Container(
                    height: 30,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    margin: const EdgeInsets.only(left: 2),
                    decoration: BoxDecoration(
                        color: context.cvColors().whiteBlack,
                        borderRadius: BorderRadius.circular(15)),
                    child: Text(context.l10n().web3_switch_exchange,
                        style: context
                            .font14()
                            .bold()
                            .copyWith(color: context.cvColors().textFirst)),
                  ),
                  Container(
                    height: 30,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    child: Text(context.l10n().web3_switch_wallet,
                        style: context
                            .font14()
                            .bold()
                            .copyWith(color: context.cvColors().textDisable)),
                  )
                ],
              ),
            ),
            onTap: () async {
              eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: fromWeb3));
              context.go(MSXWeb3WalletsRouters.web3WalletContainer);
            }),
      ),
    );
  }

  void handleNavigationChangedMode(
    BuildContext context,
    MSXHomeModeSelectionType type,
  ) {
    if (type == MSXHomeModeSelectionType.web3wallet) return;

    switch (type) {
      case MSXHomeModeSelectionType.exchange:
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true));
        context.go(MSXRouterManifest.mainPage);
        break;
      case MSXHomeModeSelectionType.pay:
        if (MSXUserInfoManager().isLogin() == false) {
          pushToLogin();
          return;
        }
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true, goMSXPay: true));
        context.go(MSXRouterManifest.msxPayHome);
        break;
    }
  }
}
