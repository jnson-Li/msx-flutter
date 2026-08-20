import 'dart:async';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:get/get.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_wallet_info.dart';

class MSXWalletController extends MSXBaseController {
  final Rx<MSXWalletInfo?> walletInfo = Rx<MSXWalletInfo?>(null);
  final RxInt currentTabIndex = 0.obs;
  final RxBool isVPNActive = false.obs;
  StreamSubscription? _subscription;
  // RxBool hasWallet = false.obs;

  @override
  void onInit() {
    super.onInit();
    _checkVPNStatus();
    _startListening();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _checkVPNStatus() async {
    final isVPN = await MSXVPNChecker.isVPNActive();
    isVPNActive.value = isVPN;
  }

  void _startListening() {
    _subscription = MSXVPNChecker().vpnStatusStream.listen((isVPN) {
      isVPNActive.value = isVPN;
    });
  }

  void changeTab(int index) {
    currentTabIndex.value = index;
  }

  void walletCreated(MSXWalletInfo info) {
    walletInfo.value = info;
  }
}
