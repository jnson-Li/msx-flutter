import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_swap/msx_swap_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_wallet_home_tab_wallet_page_new.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_dapp_page_new.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_dapp_page_new2.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_web3_wallet/msx_event_track/msx_constant/msx_web3_constant.dart';

///首页的钱包页面容器
class MSXWeb3WalletsHomePage extends StatefulWidget {
  const MSXWeb3WalletsHomePage({super.key});

  @override
  State<MSXWeb3WalletsHomePage> createState() => MSX_Web3WalletsHomePageState();
}

class MSX_Web3WalletsHomePageState
    extends MSXWalletBaseState<MSXWeb3WalletsHomePage, MSXWalletController> {
  Widget? buildBottomNavigationBar(BuildContext context) {
    // return Obx(() => BottomNavigationBar(
    //       currentIndex: controller.currentTabIndex.value,
    //       onTap: controller.changeTab,
    //       items: [
    //         BottomNavigationBarItem(
    //             icon: _buildCustomTabItem(context.l10n().wallet, MsximageAsset.assetSvgMsxWalletsWeb3TabWallet, 0), label: ''),
    //         BottomNavigationBarItem(
    //             icon: _buildCustomTabItem("DApp", MsximageAsset.assetSvgMsxWalletsWeb3TabDapp, 1), label: ''),
    //       ],
    //     ));
    return Obx(() {
      return BottomNavigationBar(
        items: [
          _buildNavigationBottomBarItem(context,
              iconSvgPath: MsximageAsset.assetSvgMsxWalletsWeb3TabWallet,
              selectIconSvgPath: MsximageAsset.assetSvgMsxWalletsWeb3TabWalletSelect,
              label: context.l10n().wallet),
          _buildNavigationBottomBarItem(context,
              iconSvgPath: MsximageAsset.assetSvgMsxWalletsWeb3TabTransaction,
              selectIconSvgPath: MsximageAsset.assetSvgMsxWalletsWeb3TabTransaction,
              label: context.l10n().web3_transaction),
          _buildNavigationBottomBarItem(context,
              iconSvgPath: MsximageAsset.assetSvgMsxWalletsWeb3TabDapp,
              selectIconSvgPath: MsximageAsset.assetSvgMsxWalletsWeb3TabDappSelect,
              label: "DApp"),
        ],
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle:
            const TextStyle(fontSize: 10, fontWeight: MSXFontWeightXT.w500),
        unselectedLabelStyle:
            const TextStyle(fontSize: 10, fontWeight: MSXFontWeightXT.w500),
        currentIndex: controller.currentTabIndex.value,
        onTap: controller.changeTab,
      );
    });
  }

  BottomNavigationBarItem _buildNavigationBottomBarItem(BuildContext context,
      {required String iconSvgPath,
      required String selectIconSvgPath,
      required String label}) {
    return BottomNavigationBarItem(
      icon: Padding(
        padding: const EdgeInsets.only(bottom: 2.0),
        child: SvgPicture.asset(
          context.asset(iconSvgPath, noDark: true),
          width: 20,
          height: 20,
          colorFilter: ColorFilter.mode(
              context.cvColors().textThird, BlendMode.srcIn),
        ),
      ),
      activeIcon: Padding(
        padding: const EdgeInsets.only(bottom: 2.0),
        child: SvgPicture.asset(
          context.asset(selectIconSvgPath, noDark: true),
          width: 20,
          height: 20,
          colorFilter:
              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
        ),
      ),
      label: label,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return PopScope(
      //如果和交易所融合，就跳转到/home，如果不是就直接退出
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true));
        context.go(MSXRouterManifest.mainPage);
      },
      child: Obx(() {
        if (controller.currentTabIndex.value == 2) {
          MSXWeb3EventsTrackUtil.track(MSXConstants.WEB3_PAGE_DAPP_BROWSER);
        }
        return IndexedStack(
          index: controller.currentTabIndex.value,
          children: [
            const MSXWalletHomeTabWalletPageNew(),
            MSXSwapHomePage(),
            // MSXWeb3DappPageNew(),
            const MSXWeb3DappPageNew2(),
          ],
        );
      }),
    );
  }

  Widget _buildCustomTabItem(String label, String imgPath, int index) {
    bool isSelected = controller.currentTabIndex.value == index;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            child: SvgPicture.asset(imgPath,
                colorFilter: isSelected
                    ? ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcATop)
                    : ColorFilter.mode(
                        context.cvColors().textDisable, BlendMode.srcATop))),
        Text(
          label,
          style: context.font14().copyWith(
                color: isSelected
                    ? context.cvColors().textFirst
                    : context.cvColors().textIconRebateHints,
                fontWeight: isSelected ? FontWeight.w500 : MSXFontWeightXT.regular,
              ),
        ),
      ],
    );
  }

  @override
  MSXWalletController createController() {
    return MSXWalletController();
  }
}
