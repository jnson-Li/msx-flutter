import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';

import 'package:msx/generated/jc_assets.dart';

class MSXWeb3SwitchButton extends StatelessWidget {
  final bool fromWeb3;
  final bool isWeb3MainPage;
  final Function()? callback;
  const MSXWeb3SwitchButton({required this.fromWeb3, super.key,this.callback,this.isWeb3MainPage = false});

  @override
  Widget build(BuildContext context) {
    if (fromWeb3) {
      return Container(
        height: 44,
        alignment: Alignment.center,
        margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        child:
        Row(
          children: [
            Visibility(
                visible: isWeb3MainPage,
                child: InkWell(
                  onTap: callback,
                  child:SvgPicture.asset(
                    width: 18,
                    height: 18,
                    context.asset(MsximageAsset.assetSvgMsxWeb3NewSetting, noDark: true),
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop)
                  ),
                )
            ),
              Flexible(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.cvColors().bgThird,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 30,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 15),
                            child: Text(
                              context.l10n().web3_switch_exchange,
                              style: context.font14().bold().copyWith(
                                color: context.cvColors().textThird,
                              ),
                            ),
                          ),
                          Container(
                            height: 30,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 15),
                            margin: const EdgeInsets.only(right: 2),
                            decoration: BoxDecoration(
                              color: context.cvColors().whiteBlack,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              context.l10n().web3_switch_wallet,
                              style: context.font14().bold().copyWith(
                                color: context.cvColors().textFirst,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    onTap: () {
                      eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: fromWeb3));
                      context.go(MSXRouterManifest.mainPage);
                    },
                  ),
                ],
              ),
            ),
          ],
        )
      );
    }
    return Container(
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Row(
        children: [
          const Expanded(child: SizedBox()),
          GestureDetector(
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 34,
                alignment: Alignment.center,
                decoration:
                    BoxDecoration(color: context.cvColors().bgThird, borderRadius: BorderRadius.circular(17)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 30,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      margin: const EdgeInsets.only(left: 2),
                      decoration:
                          BoxDecoration(color: context.cvColors().whiteBlack, borderRadius: BorderRadius.circular(15)),
                      child: Text(context.l10n().web3_switch_exchange,
                          style: context.font14().bold().copyWith(color: context.cvColors().textFirst)),
                    ),
                    Container(
                      height: 30,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: Text(context.l10n().web3_switch_wallet,
                          style: context.font14().bold().copyWith(color: context.cvColors().textDisable)),
                    )
                  ],
                ),
              ),
              onTap: () async {
                eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: fromWeb3));
                context.go(MSXWeb3WalletsRouters.web3WalletContainer);
              }),
          const Expanded(child: SizedBox()),
        ],
      ),
    );
  }
}
