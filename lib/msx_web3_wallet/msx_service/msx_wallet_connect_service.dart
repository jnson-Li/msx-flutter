import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_wallet_connect_alert.dart';
import 'package:reown_walletkit/reown_walletkit.dart';
import 'package:solana/base58.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_eth_utils.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_message.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_transaction.dart' as evmSign;
import 'package:msx/msx_web3_wallet/webview/dialog/sol_sign_transation.dart' as solSign;
import 'package:msx/msx_web3_wallet/webview/dialog/tron_sign_transation.dart' as tronSign;
import 'package:msx/msx_web3_wallet/msx_widget/msx_wallet_connect_loading_widget.dart';

enum MSXSupportedEVMMethods {
  ethSign,
  ethSignTransaction,
  ethSignTypedData,
  ethSignTypedDataV4,
  switchChain,
  addChain,
  personalSign,
  ethSendTransaction;

  String get name {
    switch (this) {
      case ethSign:
        return 'eth_sign';
      case ethSignTransaction:
        return 'eth_signTransaction';
      case ethSignTypedData:
        return 'eth_signTypedData';
      case ethSignTypedDataV4:
        return 'eth_signTypedData_v4';
      case switchChain:
        return 'wallet_switchEthereumChain';
      case addChain:
        return 'wallet_addEthereumChain';
      case personalSign:
        return 'personal_sign';
      case ethSendTransaction:
        return 'eth_sendTransaction';
    }
  }
}

enum MSXSupportedSolanaMethods {
  solanaSignMessage,
  solanaSignTransaction,
  solanaSignAndSendTransaction,
  solanaSignAllTransactions;

  String get name {
    switch (this) {
      case solanaSignMessage:
        return 'solana_signMessage';
      case solanaSignTransaction:
        return 'solana_signTransaction';
      case solanaSignAndSendTransaction:
        return 'solana_signAndSendTransaction';
      case solanaSignAllTransactions:
        return 'solana_signAllTransactions';
    }
  }
}

enum MSXSupportedTronMethods {
  tronSignMessage,
  tronSignTransaction;

  String get name {
    switch (this) {
      case tronSignMessage:
        return 'tron_signMessage';
      case tronSignTransaction:
        return 'tron_signTransaction';
    }
  }
}

class MSXWalletConnectService {
  ReownWalletKit? reownWalletKit;
  final Set<String> activeTopics = {};
  bool _isWalletConnectInitialized = false;

  bool get isWalletConnectInitialized => _isWalletConnectInitialized;

  // Supported chains for all ecosystems
  final List<String> supportedChains = [
    // EVM Chains
    'eip155:1', // Ethereum Mainnet
    'eip155:56', // BSC
    'eip155:21000', // Your custom EVM chain
    // Solana Chains
    'solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp', // Solana Mainnet
    // Tron Chains
    'tron:0x2b6653dc', // Tron Mainnet (chainId: 0x2b6653dc = 728126428)
  ];

  // Common events for all ecosystems
  final List<String> supportedEvents = [
    "chainChanged",
    "accountsChanged",
    "message",
    "disconnect",
    "connect",
  ];

  Map<String, dynamic Function(String, dynamic)>
      get evmSessionRequestHandlers => {
            MSXSupportedEVMMethods.ethSign.name: _ethSignHandler,
            MSXSupportedEVMMethods.ethSignTransaction.name:
                _ethSignTransactionHandler,
            MSXSupportedEVMMethods.ethSignTypedData.name: _ethSignTypedDataHandler,
            MSXSupportedEVMMethods.ethSignTypedDataV4.name:
                _ethSignTypedDataV4Handler,
            MSXSupportedEVMMethods.switchChain.name: _switchChainHandler,
            MSXSupportedEVMMethods.addChain.name: _addChainHandler,
          };

  // Method handlers for all ecosystems
  Map<String, dynamic Function(String, dynamic)> get methodRequestHandlers => {
        // EVM Methods
        MSXSupportedEVMMethods.personalSign.name: _personalSignHandler,
        MSXSupportedEVMMethods.ethSendTransaction.name: _ethSendTransactionHandler,

        // Solana Methods
        MSXSupportedSolanaMethods.solanaSignMessage.name:
            _solanaSignMessageHandler,
        MSXSupportedSolanaMethods.solanaSignTransaction.name:
            _solanaSignTransactionHandler,
        MSXSupportedSolanaMethods.solanaSignAndSendTransaction.name:
            _solanaSignAndSendTransactionHandler,
        MSXSupportedSolanaMethods.solanaSignAllTransactions.name:
            _solanaSignAllTransactionsHandler,

        // Tron Methods
        MSXSupportedTronMethods.tronSignMessage.name: _tronSignMessageHandler,
        MSXSupportedTronMethods.tronSignTransaction.name:
            _tronSignTransactionHandler,
      };

  MSXWalletConnectService._() {
    initializeWalletConnectService();
  }

  static MSXWalletConnectService ins = MSXWalletConnectService._();

  factory MSXWalletConnectService() => ins;

  String evmSignedTxID = '';
  final Map<String, bool> pairingConfirmed = {};
  final Map<String, Timer> pairingTimeoutTimers = {};
  Completer<void>? _initCompleter;

  Future<void> initializeWalletConnectService() async {
    // If already initialized, skip
    if (_isWalletConnectInitialized && reownWalletKit != null) {
      return;
    }

    // If initialization is already in progress, wait for it
    if (_initCompleter != null) {
      return _initCompleter!.future;
    }

    _initCompleter = Completer<void>();

    try {
      // var projectId = 'ad6cecae20bfb850a54225a1b84c3aa8';
      var reownProjectId = 'ff00a59f1de91afd254f2772b6a11fe8';
      reownWalletKit = ReownWalletKit(
        core: ReownCore(projectId: reownProjectId),
        metadata: PairingMetadata(
          name: 'Ju MSXWallet',
          description: 'Ju MSXWallet',
          url: 'https://www.ju.com/en',
          icons: ['cdn'],
          redirect: Redirect(
            native: 'examplewallet://',
            universal: 'https://reown.com/examplewallet',
          ),
        ),
      );

      reownWalletKit!.core.addLogListener(_logListener);

      // Register listeners once
      reownWalletKit!.core.pairing.onPairingCreate.subscribe(_onPairingCreate);
      reownWalletKit!.onSessionProposal.subscribe(_onSessionProposal);
      reownWalletKit!.onSessionConnect.subscribe(_onSessionConnect);

      await reownWalletKit!.init();
      await registerWalletConnect();

      _isWalletConnectInitialized = true;
      _initCompleter?.complete();
    } catch (e, s) {
      _initCompleter?.completeError(e);
      reownWalletKit = null;
      _isWalletConnectInitialized = false;
    } finally {
      _initCompleter = null;
    }
  }

  void _logListener(String event) {
  }


  void _onSessionProposal(SessionProposalEvent? args) async {
    if (args != null) {
      final topic = args.params.pairingTopic;
      pairingTimeoutTimers[topic]?.cancel();
      pairingTimeoutTimers.remove(topic);
      pairingConfirmed[topic] = true;

      MSXWalletConnectLoading.dismiss();
      BuildContext? context = Global.navigatorKey.currentState?.context;
      ChainInfo? currentChain = await MSXWeb3AccountService.ins.getCurrentChain();
      final int selectedChainId = currentChain.chainId;

// Get namespaces from dApp
      final requiredChains = args.params.requiredNamespaces.keys
          .map((e) => e.toLowerCase())
          .toSet();
      final optionalChains = args.params.optionalNamespaces.keys
          .map((e) => e.toLowerCase())
          .toSet();
      final supportedChains = {...requiredChains, ...optionalChains};
      String selectedNamespace;
      if (selectedChainId == 1 ||
          selectedChainId == 56 ||
          selectedChainId == 210000) {
        selectedNamespace = 'eip155';
      } else if (selectedChainId == 501) {
        selectedNamespace = 'solana';
      } else if (selectedChainId == 195) {
        selectedNamespace = 'tron';
      } else {
        selectedNamespace = '';
      }

      bool mismatch = !supportedChains.contains(selectedNamespace);
      bool isChainSupported = false;
      if (selectedNamespace == "tron") {
        MSXWalletConnectAlert.show(
          context!,
          message: context.l10n().tron_not_supported,
        );
        return; // stop further handling
      }
      if (mismatch) {
        MSXWalletConnectAlert.show(
          context!,
          message: context.l10n().selected_network_not_supported,
        );
        return; // stop further handling
      }
      if (selectedNamespace == 'eip155') {
        // Check eip155 chains in both required and optional namespaces
        isChainSupported = args
                .params.optionalNamespaces[selectedNamespace]?.chains!
                .contains('eip155:$selectedChainId') ??
            false ||
                args.params.requiredNamespaces[selectedNamespace]!.chains!
                    .contains('eip155:$selectedChainId') ??
            false;
        if (!isChainSupported) {
          MSXWalletConnectAlert.show(
            context!,
            message: context.l10n().selected_network_not_supported,
          );
          return; // stop further handling
        }
      }
      context!.pushReplacement(MSXWeb3WalletsRouters.WEB3_WALLET_CONNECT, extra: {
        MSXWeb3WalletsRouters.CONNECTION_META_DATA: args,
        MSXWeb3WalletsRouters.IS_SESSION_AUTH: false
      });
    }
  }

  void _onSessionConnect(SessionConnect? args) {
    if (args != null) {
      final session = jsonEncode(args.session.toJson());
      activeTopics.add(args.session.topic);
      pairingConfirmed[args.session.topic] = true;
      pairingTimeoutTimers[args.session.topic]?.cancel();
      pairingTimeoutTimers.remove(args.session.topic);
    }
    if (args!.session.peer.metadata.url != "https://www.juchain.org/en") {
      BuildContext? context = Global.navigatorKey.currentState?.context;
      if (Get.find<MSXWalletHomeTabWalletController>().isConnectedDappPage.value ==
          false) {
        context!.pushReplacement(MSXWeb3WalletsRouters.WEB3_CONNECTED_DAPP_PAGE);
      } else {
        context!.popUntil(MSXWeb3WalletsRouters.WEB3_CONNECTED_DAPP_PAGE);
      }
    }
  }

  void _onPairingCreate(PairingEvent? args) {

    final topic = args?.topic;
    if (topic == null) return;

    BuildContext? context = Global.navigatorKey.currentState?.context;
    if (context == null) return;

    pairingConfirmed[topic] = false;
    pairingTimeoutTimers[topic]?.cancel();

    pairingTimeoutTimers[topic] = Timer(const Duration(seconds: 15), () {
      final confirmed = pairingConfirmed[topic] ?? false;
      if (!confirmed) {
        MSXWalletConnectLoading.dismiss();

        if (context.mounted) {
          MSXWalletConnectAlert.show(
            context,
            message: context.l10n().failed_dapp_connection,
          ).then((_) {
            pairingTimeoutTimers[topic]?.cancel();
            pairingTimeoutTimers.remove(topic);
            pairingConfirmed.remove(topic);
            context.pop();
          });
        }

        disconnectCurrent(topic);
      }
    });

    if (activeTopics.contains(topic)) {
      MSXWalletConnectAlert.show(
        context,
        message: context.l10n().failed_dapp_connection,
      ).then((_) {
        pairingTimeoutTimers[topic]?.cancel();
        pairingTimeoutTimers.remove(topic);
        pairingConfirmed.remove(topic);
        context.pop();
      });
      disconnectCurrent(topic);
    } else {
      activeTopics.add(topic);
    }
  }

  Future<void> registerWalletConnect() async {
    for (final chainId in supportedChains) {
      // Register method handlers once
      for (var handler in methodRequestHandlers.entries) {
        if (_isMethodSupportedForChain(handler.key, chainId)) {
          reownWalletKit!.registerRequestHandler(
            chainId: chainId,
            method: handler.key,
            handler: handler.value,
          );
        }
      }

      for (var handler in evmSessionRequestHandlers.entries) {
        if (_isMethodSupportedForChain(handler.key, chainId)) {
          reownWalletKit!.registerRequestHandler(
            chainId: chainId,
            method: handler.key,
            handler: handler.value,
          );
        }
      }

      // Register events once
      for (final event in supportedEvents) {
        reownWalletKit!.registerEventEmitter(
          chainId: chainId,
          event: event,
        );
      }
    }

    // Register all wallet addresses for each chain
    final walletList = await MSXWeb3AccountService.ins.getWalletList();
    if (walletList.isNotEmpty) {
      for (var wallet in walletList) {
        for (final chainId in supportedChains) {
          final address = _getAddressForChain(chainId, wallet);
          reownWalletKit!.registerAccount(
            chainId: chainId,
            accountAddress: address,
          );
        }
      }
    }
  }

  Future<void> registerWalletAddress(
      WalletEntity wallet, ChainInfo selectedChain) async {
    final caipChainId = formatChainId(selectedChain.chainId);

    // pick address depending on chain type
    String address;
    switch (selectedChain.chainType) {
      case MSXChainType.evm:
        address = wallet.address;
        break;
      case MSXChainType.sol:
        address = wallet.solAddress;
        break;
      case MSXChainType.tron:
        address = wallet.tronAddress;
        break;
      default:
        throw Exception("Unsupported chain type");
    }

    // Register only for the selected chain
    reownWalletKit!.registerAccount(
      chainId: caipChainId,
      accountAddress: address,
    );

    // Register handlers only for that chain
    for (var handler in methodRequestHandlers.entries) {
      if (_isMethodSupportedForChain(handler.key, caipChainId)) {
        reownWalletKit!.registerRequestHandler(
          chainId: caipChainId,
          method: handler.key,
          handler: handler.value,
        );
      }
    }
  }

  List<String> getSupportedMethodsForChain(String chainId) {
    final List<String> supportedMethods = [];

    for (var handler in methodRequestHandlers.entries) {
      if (_isMethodSupportedForChain(handler.key, chainId)) {
        supportedMethods.add(handler.key);
      }
    }

    return supportedMethods;
  }

  String formatChainId(int id) {
    // EVM chains
    if (id > 0) {
      return "eip155:$id";
    }
    // Solana mainnet
    if (id == 501) {
      return "solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp";
    }
    // Tron mainnet
    if (id == 195) {
      return "tron:0x2b6653dc";
    }

    throw Exception("Unsupported chain id: $id");
  }

  String _getAddressForChain(String chainId, WalletEntity wallet) {
    if (chainId.startsWith('eip155:')) {
      return wallet.address;
    } else if (chainId.startsWith('solana:')) {
      return wallet.solAddress;
    } else if (chainId.startsWith('tron:')) {
      return wallet.tronAddress;
    }
    return wallet.address; // Default fallback
  }

  bool _isMethodSupportedForChain(String method, String chainId) {
    if (chainId.startsWith('eip155:')) {
      return MSXSupportedEVMMethods.values.any((m) => m.name == method);
    } else if (chainId.startsWith('solana:')) {
      return MSXSupportedSolanaMethods.values.any((m) => m.name == method);
    } else if (chainId.startsWith('tron:')) {
      return MSXSupportedTronMethods.values.any((m) => m.name == method);
    }
    return false;
  }

  // EVM Method Handlers
  Future<void> _personalSignHandler(String topic, dynamic params) async {
    BuildContext? context = Global.navigatorKey.currentState?.context;
    MSXWalletConnectLoading.dismiss();
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pendingRequest.id;
    final pRequestChainId = pendingRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    if (context == null) return;
    try {
      final result = await Global.navigatorKey.currentState!
          .push<SignMessageResult>(MaterialPageRoute(builder: (context) {
        return SignMessage(
          hexData: params.first,
          isSignPersonal: true,
          signType: SignMessageType.SMSignPersonalMessageType,
          chainInfo: MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
          dappUrlHost: pendingRequest.verifyContext.origin,
          closeCallBack: () => Navigator.pop(context, null),
        );
      }));

      if (result != null) {
        // ensure "0x" prefix
        final responseData = result.signedHexData.startsWith("0x")
            ? result.signedHexData
            : "0x${result.signedHexData}";

        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            result: responseData,
          ),
        );
        if (pendingRequest.verifyContext.origin
            .contains("https://www.juchain.org")) {
          context.pushReplacement(MSXWeb3WalletsRouters.WEB3_CONNECTED_DAPP_PAGE);
        }
      } else {
        XCMToast.error("Signing canceled by user");
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: 5001,
              message: "MSXUser canceled signing",
            ),
          ),
        );
        if (pendingRequest.verifyContext.origin
            .contains("https://www.juchain.org")) {
          context.pop();
        }
      }
    } catch (exception) {
    }
  }

  Future<void> _ethSendTransactionHandler(String topic, dynamic params) async {
    final SessionRequest pRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pRequest.id;

    try {
      final data = MSXEthUtils.getTransactionFromSessionRequest(pRequest);
      final chainId = normalizeChainId(pRequest.chainId);
      if (data == null) return;
      final result = await Navigator.push(
        Global.navigatorKey.currentContext!,
        MaterialPageRoute(
            builder: (context) => evmSign.SignTransactionDialog(
                  dappUrlHost: pRequest.verifyContext.origin,
                  data: data,
                  chainInfo:
                      MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
                  closeCallBack: () => Navigator.pop(context, null),
                )),
      );
      if (result != null) {
        evmSignedTxID = result.txId;
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            result: evmSignedTxID,
          ),
        );
      } else {
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            error:
                const JsonRpcError(code: 5002, message: 'MSXUser rejected method'),
          ),
        );
      }
    } catch (e) {
      await reownWalletKit!.respondSessionRequest(
        topic: topic,
        response: JsonRpcResponse(
          id: requestId,
          jsonrpc: '2.0',
          error: JsonRpcError(code: 5000, message: e.toString()),
        ),
      );
    }
  }

  Future<void> _ethSignHandler(String topic, dynamic params) async {
    await _handleSigningRequest(topic, params, 'eth_sign');
  }

  Future<void> _ethSignTransactionHandler(String topic, dynamic params) async {
    final SessionRequest pRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pRequest.id;
    final pRequestChainId = pRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    final data = MSXEthUtils.getTransactionFromSessionRequest(pRequest);
    if (data == null) return;

    final result = await Navigator.push(
      Global.navigatorKey.currentContext!,
      MaterialPageRoute(
          builder: (context) => evmSign.SignTransactionDialog(
                dappUrlHost: pRequest.verifyContext.origin,
                data: data,
                chainInfo:
                    MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
                closeCallBack: () => Navigator.pop(context, null),
              )),
    );

    if (result != null) {
      evmSignedTxID = result.txId;
      await reownWalletKit!.respondSessionRequest(
        topic: topic,
        response: JsonRpcResponse(
          id: requestId,
          result: result.txId,
        ),
      );
    } else {
      await reownWalletKit!.respondSessionRequest(
        topic: topic,
        response: JsonRpcResponse(
          id: requestId,
          error: const JsonRpcError(code: 5000, message: "MSXUser rejected"),
        ),
      );
    }
  }

  Future<void> _ethSignTypedDataHandler(String topic, dynamic params) async {
    BuildContext? context = Global.navigatorKey.currentState?.context;
    MSXWalletConnectLoading.dismiss();
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pendingRequest.id;
    final pRequestChainId = pendingRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    final data = MSXEthUtils.getDataFromSessionRequest(pendingRequest);

    if (context == null) return;
    try {
      final result = await Global.navigatorKey.currentState!
          .push<SignMessageResult>(MaterialPageRoute(builder: (context) {
        return SignMessage(
          hexData: jsonEncode(data),
          rawData: data,
          isSignPersonal: false,
          signType: SignMessageType.SMSignTypedMessageType_V4,
          chainInfo: MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
          dappUrlHost: pendingRequest.verifyContext.origin,
          closeCallBack: () => Navigator.pop(context, null),
        );
      }));

      if (result != null) {
        // ensure "0x" prefix
        final responseData = result.signedHexData;

        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            result: responseData,
          ),
        );
      } else {
        XCMToast.error("Signing canceled by user");
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: 5001,
              message: "MSXUser canceled signing",
            ),
          ),
        );
        if (pendingRequest.verifyContext.origin
            .contains("https://www.juchain.org")) {
          context.pop();
        }
      }
    } catch (exception) {
    }
  }

  Future<void> _ethSignTypedDataV4Handler(String topic, dynamic params) async {
    BuildContext? context = Global.navigatorKey.currentState?.context;
    MSXWalletConnectLoading.dismiss();
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pendingRequest.id;
    final pRequestChainId = pendingRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    final data = MSXEthUtils.getDataFromSessionRequest(pendingRequest);

    if (context == null) return;
    try {
      final result = await Global.navigatorKey.currentState!
          .push<SignMessageResult>(MaterialPageRoute(builder: (context) {
        return SignMessage(
          hexData: jsonEncode(data),
          rawData: data,
          isSignPersonal: false,
          signType: SignMessageType.SMSignTypedMessageType_V4,
          chainInfo: MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
          dappUrlHost: pendingRequest.verifyContext.origin,
          closeCallBack: () => Navigator.pop(context, null),
        );
      }));

      if (result != null) {
        // ensure "0x" prefix
        final responseData = result.signedHexData;
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            result: responseData,
          ),
        );
      } else {
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: 5001,
              message: "MSXUser canceled signing",
            ),
          ),
        );
        if (pendingRequest.verifyContext.origin
            .contains("https://www.juchain.org")) {
          context.pop();
        }
      }
    } catch (exception) {
    }
  }

  Future<void> _switchChainHandler(String topic, dynamic params) async {
  }

  Future<void> _addChainHandler(String topic, dynamic params) async {
  }

  // SOL Method Handlers
  Future<void> _solanaSignMessageHandler(
      String topic, dynamic parameters) async {
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pendingRequest.id;
    final pRequestChainId = pendingRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    final params = parameters as Map<String, dynamic>;
    final message = params['message'].toString();

    try {
      final result = await Global.navigatorKey.currentState!
          .push<SignMessageResult>(MaterialPageRoute(builder: (context) {
        return SignMessage(
          hexData: message,
          isSignPersonal: false,
          signType: SignMessageType.SMSignSolMessageType,
          chainInfo: MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
          dappUrlHost: pendingRequest.verifyContext.origin,
          rawData: message,
          closeCallBack: () => Navigator.pop(context, null),
        );
      }));
      if (result != null) {
        String responseData;
        final bytes = hexToBytes(result.signedHexData);
        responseData = base58encode(bytes);

        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            result: {'signature': responseData},
          ),
        );
      } else {
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: 5001,
              message: "MSXUser canceled signing",
            ),
          ),
        );
      }
    } catch (exception) {
    }
  }

  Future<void> _solanaSignTransactionHandler(
      String topic, dynamic params) async {
    BuildContext? context = Global.navigatorKey.currentState?.context;
    final pRequest = reownWalletKit!.pendingRequests.getAll().last;
    try {
      var transaction = params['transaction'];
      var txMap = {"raw": transaction};
      final result = await Global.navigatorKey.currentState!
          .push(MaterialPageRoute(builder: (context) {
        return solSign.SolSignTransactionDialog(
          dappUrlHost: pRequest.verifyContext.origin,
          data: txMap,
          isReown: true,
          chainInfo: gSolanaChainInfo,
          closeCallBack: () {},
        );
      }));
      if (result != null) {
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: pRequest.id,
            jsonrpc: '2.0',
            result: {
              'signature': result,
            }, // return THIS, not payload
          ),
        );
        XCMToast.success(context!.l10n().web3_send_success);
      } else {
        final error = Errors.getSdkError(Errors.USER_REJECTED);
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: pRequest.id,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: error.code,
              message: error.message,
            ),
          ),
        );
      }
    } catch (exception) {
    }
  }

  Future<void> _solanaSignAndSendTransactionHandler(
      String topic, dynamic params) async {
  }

  Future<void> _solanaSignAllTransactionsHandler(
      String topic, dynamic params) async {
    final pRequest = reownWalletKit!.pendingRequests.getAll().last;
    try {
      final txParams = params['transactions']; // array
      List<Map<String, dynamic>> dialogDataList = [];

      for (var tx in txParams) {
        if (tx is String) {
          dialogDataList.add({"raw": tx});
        } else if (tx is Map<String, dynamic>) {
          dialogDataList.add({
            "rawMessage": jsonEncode(tx["data"]),
            "data": tx,
          });
        }
      }

      final resultList = await Global.navigatorKey.currentState!
          .push<List<String>>(MaterialPageRoute(builder: (context) {
        return solSign.SolSignTransactionDialog(
          dappUrlHost: pRequest.verifyContext.origin,
          dataList: dialogDataList,
          chainInfo: gSolanaChainInfo,
          closeCallBack: () {},
        );
      }));

      if (resultList != null) {
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: pRequest.id,
            jsonrpc: '2.0',
            result: resultList, // array of signed base64 transactions
          ),
        );
      }
    } catch (e) {
    }
  }

  // Tron Method Handlers
  Future<void> _tronSignMessageHandler(String topic, dynamic params) async {
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pendingRequest.id;
    final pRequestChainId = pendingRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    final message = params['message'].toString();

    try {
      final result = await Global.navigatorKey.currentState!
          .push<SignMessageResult>(MaterialPageRoute(builder: (context) {
        return SignMessage(
          hexData: message,
          isSignPersonal: false,
          signType: SignMessageType.SMSignTronMessageType,
          chainInfo: MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
          dappUrlHost: pendingRequest.verifyContext.origin,
          rawData: message,
          closeCallBack: () => Navigator.pop(context, null),
        );
      }));
      if (result != null) {
        String responseData = result.signedHexData;

        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            result: {'signature': responseData},
          ),
        );
      } else {
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: 5001,
              message: "MSXUser canceled signing",
            ),
          ),
        );
      }
    } catch (exception) {
    }
  }

  Future<void> _tronSignTransactionHandler(
      String topic, dynamic parameters) async {
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final pRequestId = pendingRequest.id;
    final payload = parameters['transaction'] as Map<String, dynamic>;
    final transaction = payload['transaction'] as Map<String, dynamic>;

    final signatureHex = await Global.navigatorKey.currentState!
        .push<tronSign.SignResult>(MaterialPageRoute(builder: (context) {
      return tronSign.TronSignTransactionDialog(
        dappUrlHost: pendingRequest.verifyContext.origin,
        data: payload,
        chainInfo: gTronChainInfo,
        closeCallBack: () {},
      );
    }));
    if (signatureHex != null) {
      try {
        final signedTx = {
          "txID": transaction['txID'],
          "signature": [
            signatureHex.txId.startsWith("0x")
                ? signatureHex.txId.substring(2)
                : signatureHex.txId
          ],
          "raw_data": transaction['raw_data'],
          "raw_data_hex": transaction['raw_data_hex'],
          "visible": transaction['visible'] ?? true,
        };
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response:
              JsonRpcResponse(id: pRequestId, jsonrpc: '2.0', result: signedTx),
        );
      } catch (exception) {
        final error = Errors.getSdkError(Errors.MALFORMED_REQUEST_PARAMS);
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: pRequestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: error.code,
              message: error.message,
            ),
          ),
        );
      }
    } else {
      final error = Errors.getSdkError(Errors.USER_REJECTED);
      await reownWalletKit!.respondSessionRequest(
        topic: topic,
        response: JsonRpcResponse(
          id: pRequestId,
          jsonrpc: '2.0',
          error: JsonRpcError(
            code: error.code,
            message: error.message,
          ),
        ),
      );
      XCMToast.error("${error.message}");
    }
  }

  String computeTronTxId(String rawDataHex) {
    final rawBytes = Uint8List.fromList(hex.decode(rawDataHex));
    final hash = crypto.sha256.convert(rawBytes).bytes;
    return hex.encode(hash);
  }


  Future<void> _handleSigningRequest(
      String topic, dynamic params, String method) async {
    BuildContext? context = Global.navigatorKey.currentState?.context;
    MSXWalletConnectLoading.dismiss();
    final SessionRequest pendingRequest =
        reownWalletKit!.pendingRequests.getAll().last;
    final int requestId = pendingRequest.id;
    final pRequestChainId = pendingRequest.chainId;
    final chainId = normalizeChainId(pRequestChainId);
    final data = MSXEthUtils.getDataFromSessionRequest(pendingRequest);
    late SignMessageType signTypeMethod;
    switch (method) {
      case "personal_sign":
        signTypeMethod = SignMessageType.SMSignPersonalMessageType;
        break;
      case "eth_sign":
        signTypeMethod = SignMessageType.SMSignMessageType;
        break;
      case "eth_signTypedData":
        signTypeMethod = SignMessageType.SMSignTypedMessageType_V1;
        break;
      case "eth_signTypedData_v4":
        signTypeMethod = SignMessageType.SMSignTypedMessageType_V4;
        break;
    }
    if (context == null) return;
    try {
      final result = await Global.navigatorKey.currentState!
          .push<SignMessageResult>(MaterialPageRoute(builder: (context) {
        return SignMessage(
          hexData: method == "personal_sign" ? params.first : data,
          isSignPersonal: method == "personal_sign" ? true : false,
          signType: signTypeMethod,
          chainInfo: MSXChainService.ins.findChainInfoById(chainId: chainId!)!,
          dappUrlHost: pendingRequest.verifyContext.origin,
          closeCallBack: () => Navigator.pop(context, null),
        );
      }));

      if (result != null) {
        // ensure "0x" prefix
        final responseData = result.signedHexData.startsWith("0x")
            ? result.signedHexData
            : "0x${result.signedHexData}";

        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            result: responseData,
          ),
        );
        if (pendingRequest.verifyContext.origin
            .contains("https://www.juchain.org")) {
          context.pushReplacement(MSXWeb3WalletsRouters.WEB3_CONNECTED_DAPP_PAGE);
        }
      } else {
        XCMToast.error("Signing canceled by user");
        await reownWalletKit!.respondSessionRequest(
          topic: topic,
          response: JsonRpcResponse(
            id: requestId,
            jsonrpc: '2.0',
            error: JsonRpcError(
              code: 5001,
              message: "MSXUser canceled signing",
            ),
          ),
        );
        if (pendingRequest.verifyContext.origin
            .contains("https://www.juchain.org")) {
          context.pop();
        }
      }
    } catch (exception) {
    }
  }

  String extractNonce(List<dynamic> params) {
    if (params.isEmpty) return '';

    try {
      // Decode hex -> UTF8 string
      final decoded = utf8.decode(hexToBytes(params.first.substring(2)));

      // Try to parse JSON
      final jsonData = json.decode(decoded);
      if (jsonData is Map && jsonData.containsKey('nonce')) {
        return jsonData['nonce'].toString();
      }
    } catch (_) {
      // If decoding or parsing fails, return empty
    }

    return '';
  }

  int? normalizeChainId(String? chainId) {
    if (chainId == null) return null;

    if (chainId.startsWith("eip155:")) {
      return int.tryParse(chainId.split(":").last);
    }

    if (chainId.startsWith("solana:")) {
      return 501;
    }

    if (chainId.startsWith("tron:")) {
      return 195;
    }

    return null;
  }

  Future<void> disconnectCurrent(String topic) async {
    try {
      // Disconnect last session if exists
      MSXWalletConnectLoading.dismiss();
      var userDisconnected;

      userDisconnected =
          Errors.getSdkError(Errors.USER_DISCONNECTED).toSignError();
      await reownWalletKit!
          .disconnectSession(topic: topic, reason: userDisconnected);
      await reownWalletKit!.core.pairing.disconnect(topic: topic);
      activeTopics.remove(topic);
      if (userDisconnected != null) XCMToast.error(userDisconnected.message);
    } catch (e) {
    }
  }

  Map<String, Namespace> generateNamespacesForSession(
      SessionProposalEvent proposal,
      WalletEntity wallet,
      ChainInfo selectedChain) {
    final namespaces = <String, Namespace>{};

    final allDappNamespaces = {
      ...proposal.params.requiredNamespaces,
      ...proposal.params.optionalNamespaces,
    };

    final selectedNamespace = getNamespaceForChainId(selectedChain.chainId);
    if (selectedNamespace.isEmpty) return namespaces;

    final dappNamespace = allDappNamespaces[selectedNamespace.split(':').first];
    if (dappNamespace == null) return namespaces;

    // Pick correct wallet address for selected chain
    String address;
    switch (selectedChain.chainType) {
      case MSXChainType.evm:
        address = wallet.address;
        break;
      case MSXChainType.sol:
        address = wallet.solAddress;
        break;
      case MSXChainType.tron:
        address = wallet.tronAddress;
        break;
      default:
        return namespaces;
    }

    // Only include selected chain account
    final accounts = ['$selectedNamespace:$address'];

    namespaces[selectedNamespace.split(':').first] = Namespace(
      accounts: accounts,
      methods: dappNamespace.methods,
      events: dappNamespace.events ?? supportedEvents,
    );
    // methods: {
    // ...dappNamespace.methods, // keep what dApp asked for
    // 'eth_signTransaction', // add explicitly
    // 'eth_sendTransaction', // ensure send is there
    // 'personal_sign',
    // 'eth_signTypedData',
    // 'eth_signTypedData_v4',
    // }.toList(),
    return namespaces;
  }

  // Map<String, Namespace> generateNamespacesForSession(
  //   SessionProposalEvent proposal,
  //   String? currentWalletAddress,
  //   List<ChainInfo>? currentChainInfoList,
  // ) {
  //   final namespaces = <String, Namespace>{};
  //
  //   if (currentWalletAddress == null || currentChainInfoList == null) {
  //     return namespaces;
  //   }
  //
  //   // Merge required and optional namespaces from dApp
  //   final allDappNamespaces = {
  //     ...proposal.params.requiredNamespaces,
  //     ...proposal.params.optionalNamespaces,
  //   };
  //
  //   for (final namespaceKey in allDappNamespaces.keys) {
  //     final dappNamespace = allDappNamespaces[namespaceKey]!;
  //
  //     // Find matching chains from our current wallet
  //     final matchingChains = currentChainInfoList.where((chainInfo) {
  //       final chainNamespace = getNamespaceForChainId(chainInfo.chainId);
  //       return chainNamespace.isNotEmpty &&
  //           chainNamespace.split(':').first == namespaceKey;
  //     }).toList();
  //
  //     if (matchingChains.isNotEmpty) {
  //       final accounts = <String>[];
  //
  //       for (final chainInfo in matchingChains) {
  //         final chainReference = getNamespaceForChainId(chainInfo.chainId);
  //
  //         // If EVM -> include chainId
  //         if (chainReference.startsWith("eip155")) {
  //           accounts.add('$chainReference:$currentWalletAddress');
  //         } else {
  //           // Solana & Tron already include full reference
  //           accounts.add('$chainReference:$currentWalletAddress');
  //         }
  //       }
  //
  //       namespaces[namespaceKey] = Namespace(
  //         accounts: accounts,
  //         methods: dappNamespace.methods,
  //         events: dappNamespace.events ?? supportedEvents,
  //       );
  //     }
  //   }
  //
  //   return namespaces;
  // }

  String getNamespaceForChainId(int chainId) {
    if ([1, 56, 210000, 202599].contains(chainId)) {
      return 'eip155:$chainId';
    }
    if (chainId == 501) {
      return 'solana:5eykt4UsFv8P8NJdTREpY1vzqKqZKvdp';
    }
    if (chainId == 195) {
      return 'tron:0x2b6653dc';
    }
    return '';
  }
}

// Future<void> switchAccountOrChain(String newAddress, String caipChain) async {
//   final sessions = reownWalletKit!.sessions.getAll();
//
//   for (var session in sessions) {
//     final ns = session.namespaces[caipChain.split(":").first];
//     if (ns != null) {
//       // Update session with new account
//       await reownWalletKit!.updateSession(
//         topic: session.topic,
//         namespaces: {
//           caipChain.split(":").first: Namespace(
//             accounts: ["$caipChain:$newAddress"],
//             methods: ns.methods,
//             events: ns.events,
//           ),
//         },
//       );
//
//       // Notify dApp of account or chain change
//       if (ns.events.contains('accountsChanged')) {
//         reownWalletKit!.emitSessionEvent(
//           topic: session.topic,
//           chainId: caipChain,
//           event: SessionEventParams(name: 'accountsChanged', data: [newAddress]),
//         );
//       }
//       if (ns.events.contains('chainChanged')) {
//         reownWalletKit!.emitSessionEvent(
//           topic: session.topic,
//           chainId: caipChain,
//           event: SessionEventParams(name: 'chainChanged', data: [caipChain]),
//         );
//       }
//     }
//   }
// }
