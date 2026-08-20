import 'dart:convert';
import 'dart:typed_data';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:reown_walletkit/reown_walletkit.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_model/all_address_chain_asset_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_wallet_connect_loading_widget.dart';

class MSXWeb3WalletConnectController extends MSXBaseController {
  RefreshController refreshController = RefreshController();
  RxList<ChainInfo> chainInfoList = <ChainInfo>[].obs;
  final RxList<WalletEntity> walletList = <WalletEntity>[].obs;
  final RxList<MSXWalletView> walletViews = <MSXWalletView>[].obs;
  final selectedWallet = Rxn<WalletEntity>();
  final RxString walletName = "--".obs;
  final selectedIndex = (-1).obs;
  final selectedAddress = "--".obs;
  final selectedBalance = "0.0".obs;

  Future<List<ChainInfo>> getChainListFromProposalOrAuth({
    SessionProposalEvent? sessionProposal,
    SessionAuthRequest? sessionAuth,
  }) async {
    final allChains = MSXChainService.ins.allChainInfo;

    // mapping from Reown chain key to your local numeric ID
    final chainMapping = {
      "solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp": 501,
      "tron:0x2b6653dc": 195,
    };

    final requestedChainIds = <int>{};

    void collectChains(Map<String, dynamic> namespaces) {
      namespaces.forEach((_, ns) {
        for (final chain in ns.chains ?? []) {
          if (chain.contains(":")) {
            final parts = chain.split(":");

            if (parts[0] == "eip155" && parts.length == 2) {
              final chainId = int.tryParse(parts[1]);
              if (chainId != null) requestedChainIds.add(chainId);
            }

            if (chainMapping.containsKey(chain)) {
              requestedChainIds.add(chainMapping[chain]!);
            }
          }
        }
      });
    }

    // --- Handle SessionProposalEvent ---
    if (sessionProposal != null) {
      collectChains(sessionProposal.params.requiredNamespaces);
      collectChains(sessionProposal.params.optionalNamespaces);
    }

    // --- Handle SessionAuthRequest ---
    if (sessionAuth != null) {
      for (final chain in sessionAuth.authPayload.chains) {
        if (chain.contains(":")) {
          final parts = chain.split(":");

          if (parts[0] == "eip155" && parts.length == 2) {
            final chainId = int.tryParse(parts[1]);
            if (chainId != null) requestedChainIds.add(chainId);
          }

          if (chainMapping.containsKey(chain)) {
            requestedChainIds.add(chainMapping[chain]!);
          }
        }
      }
    }

    chainInfoList.value =
        allChains.where((c) => requestedChainIds.contains(c.chainId)).toList();
    return chainInfoList;
  }

  Future<void> getWalletList() async {
    WalletEntity? currentSelectWallet =
        await MSXWeb3AccountService.ins.getWallet();
    final currentChain = await MSXWeb3AccountService.ins.getCurrentChain();

    walletList.value = await MSXWeb3AccountService.ins.getWalletList();

    // Build walletViews without balances
    walletViews.value = walletList.map((w) {
      return MSXWalletView(
        wallet: w,
        displayAddress: getAddressForWallet(w, currentChain.chainType),
      );
    }).toList();

    // Load balances for all wallets on current chain(s)
    await fetchBalances([currentChain.chainId.toString()]);

    // Maintain selection
    final index = walletList.indexWhere((wallet) =>
        wallet.userId == currentSelectWallet.userId &&
        wallet.account == currentSelectWallet.account);

    if (index != -1) {
      selectedIndex.value = index;
      selectedWallet.value = walletList[index];
      selectedAddress.value = walletViews[index].displayAddress;
      selectedBalance.value = walletViews[index].balance;
    } else if (walletList.isNotEmpty) {
      selectedIndex.value = 0;
      selectedWallet.value = walletList[0];
      selectedAddress.value = walletViews[0].displayAddress;
      selectedBalance.value = walletViews[0].balance;
    } else {
      selectedWallet.value = null;
      selectedAddress.value = "--";
    }
  }

  String getAddressForWallet(WalletEntity wallet, MSXChainType type) {
    switch (type) {
      case MSXChainType.evm:
        return wallet.address;
      case MSXChainType.sol:
        return wallet.solAddress;
      case MSXChainType.tron:
        return wallet.tronAddress;
      default:
        return "--";
    }
  }

  Future<void> selectWallet(int index) async {
    selectedIndex.value = index;
    selectedWallet.value = walletList[index];
    selectedAddress.value = walletViews[index].displayAddress;
    selectedBalance.value = walletViews[index].balance;
  }

  Future<void> fetchBalances(List<String> chainIds) async {
    try {
      final results = await MSXWeb3WalletRepository()
          .getAssetTotalNewMap(chainId: chainIds, addresses: walletList);

      if (results != null && results.isNotEmpty) {
        final Map<String, String> balanceMap = {};

        for (final r in results) {
          final addr = r.address ?? "";
          if (addr.isNotEmpty) {
            balanceMap[addr] = calcTotalBalance(r);
          }
        }

        // update walletViews
        walletViews.value = walletViews.map((v) {
          final bal = balanceMap[v.displayAddress] ?? "0.0";
          return v.copyWith(balance: bal);
        }).toList();

        // ✅ re-sync selectedBalance if one is already selected
        if (selectedIndex.value >= 0 &&
            selectedIndex.value < walletViews.length) {
          selectedBalance.value = walletViews[selectedIndex.value].balance;
        }
      }
    } catch (e) {
      // handle error gracefully
    }
  }

  String calcTotalBalance(AllAddressChainAssetResult result) {
    double total = 0.0;
    if (result.asset != null) {
      for (var assetItem in result.asset!) {
        if (assetItem.usdtAmount != null) {
          total += double.tryParse(assetItem.usdtAmount!) ?? 0.0;
        }
      }
    }
    return total.toStringAsFixed(2);
  }

  Future<void> cancelSessionConnection(
      {required SessionProposalEvent pairingData,
      required bool isSessionAuth,
      required BuildContext context}) async {
    if (!isSessionAuth) {
      MSXWalletConnectService.ins.reownWalletKit!.core.pairing.disconnect(
        topic: pairingData.params.pairingTopic,
      );
    }
    XCMToast.error(context.l10n().wallet_connection_approval_reject);
    context.pop();
  }

  Future<void> approveSessionProposalConnection(
      {required SessionProposalEvent pairingData,
      required BuildContext context}) async {
    MSXWalletConnectLoading.show(text: context.l10n().wallet_connecting);
    try {
      // Ensure we're using the CURRENT selected wallet
      final selectedChain = await MSXWeb3AccountService.ins.getCurrentChain();
      await MSXWalletConnectService.ins
          .registerWalletAddress(selectedWallet.value!, selectedChain);

      // Generate namespaces dynamically based on CURRENT wallet and dApp requirements
      final namespaces = MSXWalletConnectService.ins.generateNamespacesForSession(
          pairingData, selectedWallet.value!, selectedChain);

      await MSXWalletConnectService.ins.reownWalletKit!.approveSession(
        id: pairingData.id,
        namespaces: namespaces, // Use dynamically generated namespaces
        sessionProperties: pairingData.params.sessionProperties,
      );
      MSXWalletConnectLoading.dismiss();
    } on ReownSignError catch (error) {
      MSXWalletConnectLoading.dismiss();
      context.pushReplacementNamed(MSXWeb3WalletsRouters.web3WalletHome);
    } catch (err) {
      MSXWalletConnectLoading.dismiss();
    }
  }

  //for session Auth MSXRequest
  Future<void> approveSessionAuthConnection(
      {required SessionAuthRequest sessionAuthData,
      required BuildContext context}) async {
    final psw = await MSXWeb3AccountService.ins.getPwd(context);
    final privateKey = await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw);

    final SessionAuthPayload authPayload = sessionAuthData.authPayload;
    final jsonPayload = jsonEncode(authPayload.toJson());

    // dApp requested chains
    final requestedChains = authPayload.chains;
    // wallet supported chains
    final supportedChains = MSXWalletConnectService.ins.supportedChains;

    // ✅ Only keep the overlap
    final allowedChains =
        requestedChains.where((c) => supportedChains.contains(c)).toList();

    if (allowedChains.isEmpty) {
      // reject if no overlap
      final error = Errors.getSdkError(Errors.USER_REJECTED_AUTH);

      await MSXWalletConnectService.ins.reownWalletKit!.rejectSessionAuthenticate(
        id: sessionAuthData.id,
        reason: error.toSignError(),
      );
      return;
    }

    // allowed methods
    final supportedMethods = MSXSupportedEVMMethods.values.map((e) => e.name);

    final newAuthPayload = AuthSignature.populateAuthPayload(
      authPayload: authPayload,
      chains: allowedChains,
      methods: supportedMethods.toList(),
    );

    final cacaoRequestPayload = CacaoRequestPayload.fromSessionAuthPayload(
      newAuthPayload,
    );

    final List<Cacao> cacaos = [];

    for (var chain in allowedChains) {
      final iss = 'did:pkh:$chain:${selectedWallet.value!.address}';

      // ✅ formatAuthMessage now works since chain is valid
      final message =
          MSXWalletConnectService.ins.reownWalletKit!.formatAuthMessage(
        iss: iss,
        cacaoPayload: cacaoRequestPayload,
      );

      // sign
      final credentials = EthPrivateKey.fromHex(privateKey);
      final signature = credentials.signPersonalMessageToUint8List(
        Uint8List.fromList(message.codeUnits),
      );
      final hexSignature = bytesToHex(signature, include0x: true);

      final cacao = AuthSignature.buildAuthObject(
        requestPayload: cacaoRequestPayload,
        signature: CacaoSignature(
          t: CacaoSignature.EIP191,
          s: hexSignature,
        ),
        iss: iss,
      );

      cacaos.add(cacao);
    }

    await MSXWalletConnectService.ins.reownWalletKit!.approveSessionAuthenticate(
      id: sessionAuthData.id,
      auths: cacaos,
    );
    context.pushReplacement(MSXWeb3WalletsRouters.WEB3_CONNECTED_DAPP_PAGE);
  }
}

class MSXWalletView {
  final WalletEntity wallet;
  final String displayAddress;
  final String balance; // aggregated USDT balance for this wallet

  MSXWalletView({
    required this.wallet,
    required this.displayAddress,
    this.balance = "0.0",
  });

  MSXWalletView copyWith({String? balance}) {
    return MSXWalletView(
      wallet: wallet,
      displayAddress: displayAddress,
      balance: balance ?? this.balance,
    );
  }
}
