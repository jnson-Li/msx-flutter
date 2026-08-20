import 'dart:async';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart';
import 'package:reown_walletkit/reown_walletkit.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_change_crypto_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_wallet_connect_loading_widget.dart';

class MSXWeb3QrController extends MSXBaseController {
  MSXScanResult? parseWalletAddress(String value) {
    return MSXQrScanHelper.parseHomeQrData(value);
  }

  Future<void> onPushToSend(String? address, BuildContext context) async {
    var controller = Get.find<MSXWalletHomeTabWalletController>();
    if (controller.newTokenList.isNotEmpty) {
      MSXWeb3EventsTrackUtil.trackTransferStart(
          entry_point: MSXWeb3TransferEntryPoint.home_quick_send);
      showChangeCryptoist(context,
          tokenList: controller.newTokenList,
          chainInfo: controller.selectChainInfo.value,
              (tokenAddress, tokenPrice) {
            context.pushReplacement(MSXWeb3WalletsRouters.WEB3_SEND_CRYPTO, extra: {
              MSXWeb3WalletsRouters.TOKEN_INFO: tokenAddress,
              MSXWeb3WalletsRouters.WALLET_ADDRESS:address,
              MSXWeb3WalletsRouters.ENTRY_POINT:
              MSXWeb3TransferEntryPoint.home_quick_send.value,
              MSXWeb3WalletsRouters.TOKEN_PRICE: tokenPrice
            });
          }, walletAddress: controller.walletAddress.value);
    } else {
      XCMToast.error(context.l10n().web3_without_assets);
    }
  }

  Future<void> onFoundUri(String uri, BuildContext context) async {

    MSXWalletConnectLoading.show(text: context.l10n().wallet_connecting);
    try {
      //Ensure MSXWalletConnectService is ready
      if (MSXWalletConnectService.ins.reownWalletKit == null ||
          !MSXWalletConnectService.ins.isWalletConnectInitialized) {
        await MSXWalletConnectService.ins.initializeWalletConnectService();
      }

      // Now it's safe to use reownWalletKit
      await MSXWalletConnectService.ins.reownWalletKit!
          .pair(uri: Uri.parse(uri))
          .timeout(const Duration(seconds: 10));

    } on ReownSignError catch (e) {
      MSXWalletConnectLoading.dismiss();
      XCMToast.error(e.message);

    } on TimeoutException {
      MSXWalletConnectLoading.dismiss();
      XCMToast.error(context.l10n().poor_internet_connection);

    } on ReownCoreError catch (e) {
      MSXWalletConnectLoading.dismiss();
      XCMToast.error(context.l10n().failed_dapp_connection);

    } catch (e, s) {
      MSXWalletConnectLoading.dismiss();
      XCMToast.error(context.l10n().failed_dapp_connection);
    }
  }
}
