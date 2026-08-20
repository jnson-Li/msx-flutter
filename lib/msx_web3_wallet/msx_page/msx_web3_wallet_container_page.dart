import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_entry_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_wallet_container_controller.dart';

class MSXWeb3WalletContainerPage extends StatefulWidget {
  const MSXWeb3WalletContainerPage({super.key});

  @override
  State<MSXWeb3WalletContainerPage> createState() => MSX_Web3WalletContainerPageState();
}

class MSX_Web3WalletContainerPageState extends MSXWalletBaseState<MSXWeb3WalletContainerPage, MSXWeb3ContainerController> with WidgetsBindingObserver {
  @override
  bool get safeAreaTop => false;
  @override
  bool get safeAreaBottom => false;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  @override
  void onInit() {
    super.onInit();
    controller.checkWalletExists();
    // 添加生命周期监听
    WidgetsBinding.instance.addObserver(this);
    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
  }

  @override
  void dispose() {
    // 页面销毁时上报停留时长
    _trackStayTime();
    // 移除生命周期监听
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        // 应用恢复到前台，记录可见时间
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case AppLifecycleState.hidden:
        // 应用进入后台或不可见，上报停留时长
        _trackStayTime();
        break;
      case AppLifecycleState.detached:
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        break;
    }
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXHomeEventsTracker.trackHomeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Web3',
      );
      _visibleTimestamp = null;
    }
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(children: [
      Expanded(child: Obx(() {
        //测试逻辑
        // if (controller.hasWallet.value) {
        // return MSXWeb3WalletsHomePage();
        // }
        // return MSXWeb3WalletsEntryPage();

        //这是正常逻辑
        return controller.hasWallet.value ? MSXWeb3WalletsHomePage() : MSXWeb3WalletsEntryPage();
      }))
    ],);
  }

  @override
  MSXWeb3ContainerController createController() {
    return MSXWeb3ContainerController();
  }
}
