import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart';
import 'package:reown_walletkit/reown_walletkit.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_decimal_ext.dart' as logger;
import 'package:msx/main.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3ConnectedDappController extends MSXBaseController {
  final RxList<PairingInfo> pairings = <PairingInfo>[].obs;
  final RxList<SessionData> sessions = <SessionData>[].obs;
  final RxMap<String, String?> sessionWalletNames = <String, String?>{}.obs;

  Future getAllPairing() async {

    pairings.value = MSXWalletConnectService.ins.reownWalletKit!.pairings.getAll();
    pairings.value = pairings.where((p) => p.active).toList();
  }

  Future getAllSessions() async {

    WidgetsBinding.instance.addPostFrameCallback((_) {
      sessions.value =
          MSXWalletConnectService.ins.reownWalletKit!.sessions.getAll();
    });

    await findWalletNamesFromSessions(sessions);

  }

  Future<void> disconnectPairingAndSessions(String pairingTopic) async {
    MSXLoading.show();
    final userDisconnected =
        Errors.getSdkError(Errors.USER_DISCONNECTED).toSignError();

    // copy toList to avoid concurrent modification while disconnecting
    final relatedSessions =
        sessions.where((s) => s.topic == pairingTopic).toList();

    for (final session in relatedSessions) {
      try {
        await MSXWalletConnectService.ins.reownWalletKit!.disconnectSession(
          topic: session.topic,
          reason: userDisconnected,
        );
      } catch (e, st) {
      }
    }

    // use indexWhere to check existence (avoids returning null from orElse)
    final pairingIndex = pairings.indexWhere((p) => p.topic == pairingTopic);
    if (pairingIndex != -1) {
      try {
        await MSXWalletConnectService.ins.reownWalletKit!.core.pairing.disconnect(
          topic: pairingTopic,
        );
      } catch (e, st) {
      }
    }
    await getAllSessions();
    MSXLoading.dismiss();
  }

  Future<void> disconnectAllPairingsAndSessions() async {
    MSXLoading.show();
    final userDisconnected =
        Errors.getSdkError(Errors.USER_DISCONNECTED).toSignError();

    // 1. Disconnect ALL sessions
    final allSessions = sessions.toList(); // copy for safe iteration
    for (final session in allSessions) {
      try {
        await MSXWalletConnectService.ins.reownWalletKit!.disconnectSession(
          topic: session.topic,
          reason: userDisconnected,
        );
      } catch (e, st) {
        logger.d('disconnectSession error for ${session.topic}: $e\n$st');
      }
    }

    // 2. Disconnect ALL pairings
    final allPairings = pairings.toList(); // copy for safe iteration
    for (final pairing in allPairings) {
      try {
        await MSXWalletConnectService.ins.reownWalletKit!.core.pairing.disconnect(
          topic: pairing.topic,
        );
      } catch (e, st) {
        logger.d('pairing.disconnect error for ${pairing.topic}: $e\n$st');
      }
    }

    // 3. Refresh local state
    await getAllSessions();
    //await getAllPairing();
    MSXLoading.dismiss();
  }

  Future<void> findWalletNamesFromSessions(List<SessionData> sessions) async {
    var walletList = await MSXWeb3AccountService.ins.getWalletList();
    BuildContext? context = Global.navigatorKey.currentState?.context;
    final Map<String, String?> result = {};
    for (final session in sessions) {
      var chain;
      final connectedAddresses =
          session.namespaces.values.expand((ns) => ns.accounts).map((acc) {
        final parts = acc.split(":");
        chain = parts[0].toLowerCase();
        if ((chain == "solana" || chain == "tron") && parts.length == 3) {
          return parts[2]; // case-sensitive Solana address
        } else {
          return parts.last.toLowerCase(); // EVM/Tron
        }
      }).toList();

      String? matchedWalletName;
      for (final wallet in walletList) {
        var walletAddress = chain == "solana"
            ? wallet.solAddress
            : chain == "tron"
                ? wallet.tronAddress
                : wallet.address.toLowerCase();
        if (connectedAddresses.contains(walletAddress)) {
          matchedWalletName = wallet.displayName(context!);
          break;
        }
      }
      result[session.topic] = matchedWalletName;
    }
    sessionWalletNames.value = result;
  }
}
