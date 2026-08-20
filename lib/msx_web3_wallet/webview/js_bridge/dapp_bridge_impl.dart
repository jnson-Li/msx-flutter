import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_message.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_transaction.dart';
import 'package:get/get.dart';
import 'package:wallet_core/plugin/wallet_core.ext.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:web3dart/crypto.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_constant/msx_web3_constant.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/webview/dapp_webview_page.dart';
import 'package:msx/msx_web3_wallet/webview/js_bridge/ethereum_bridge.js.dart';
import 'package:blockchain_utils/blockchain_utils.dart' as rpc;

const String kDappSign = 'dapp_sign';
const String kDappSignType = 'sign_type';
const String kDappSignResult = 'sign_result';

typedef HandleDappMethod = void Function(
  BuildContext context, {
  required InAppWebViewController controller,
  required int id,
  required String network,
  required ChainInfo chainInfo,
  required String name,
  Map<String, dynamic>? object,
});

class DappWeb3Bridge {
  /// 注释的暂不支持，走统一的弹窗
  static final Map<String, HandleDappMethod> _methodMap = {
    "signTransaction": _handleSignTransaction,
    "signPersonalMessage": _handleSignPersonalMessage,
    "signMessage": _handleSignMessage, // evm, aptos
    "eth_signTypedData": _handleSignTypedMessage,
    "eth_signTypedData_v3": _handleSignTypedMessage,
    "eth_signTypedData_v4": _handleSignTypedMessage,
    "ecRecover": _handleEcRecover,
    "requestAccounts": _handleRequestAccounts,
    "watchAsset": _handleWatchAsset,
    "addEthereumChain": _handleAddEthereumChain,
    "switchEthereumChain": _handleSwitchEthereumChain,
    "ju_callRPC": _handleCallRPC,
  };

  static Future<String?> _getHtmlInfo(
      InAppWebViewController controller) async {
    var dapp = Get.find<DappController>();
    String? dappUrl = dapp.currentVisibleUri.value?.toString() ??
        dapp.currentProcessUri.value?.toString();
    return dappUrl;
  }

  static void handleMethod(BuildContext context,
      InAppWebViewController controller, Map<String, dynamic> data) async {
    String name = data['name'];
    String network = data['network'];
    var obj = data['object'];
    Map<String, dynamic>? objects;
    if (obj is Map && obj.isNotEmpty) {
      objects = obj.cast<String, dynamic>();
    }
    int id = data['id'];
    String jcChain = data['jcChain'];
    // evm 相关
    if (_methodMap.containsKey(name)) {
      _methodMap[name]?.call(
        context,
        controller: controller,
        id: id,
        network: network,
        chainInfo: MSXChainService.ins.findChainInfo(chain: jcChain)!,
        name: name,
        object: objects,
      );
    } else {
      if (!kReleaseMode) {
      }
    }
  }

// ----------------------- 签名相关 -----------------------

  static void _handleSignTransaction(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {

    object?.let((self) async {
      var url = await _getHtmlInfo(controller);
      SignBase widgetRef;
      widgetRef = SignTransactionDialog(
        dappUrlHost: url,
        data: self,
        chainInfo: chainInfo,
        closeCallBack: () {},
      );
      toPage(context, builder: (context) {
        return widgetRef;
      }).then((value) {
        if (value == null) {
          EthereumBridgeJs.sendCancel(controller, id);
        } else if (value is SignResult) {
          EthereumBridgeJs.sendResult(controller, id, value.txId);
        } else {
          EthereumBridgeJs.sendError(controller, id, value.toString());
        }
      });
    });
  }

  // 处理签名结果
  static void processSignResult({
    Object? value,
    required int id,
    required InAppWebViewController controller,
    required String type,
    String? dappName,
    String? dappUrl,
    String? chain,
  }) {
    if (value is SignMessageResult) {
      EthereumBridgeJs.sendResult(controller, id, value.signedHexData);
    } else if (value == null) {
      EthereumBridgeJs.sendCancel(controller, id);
    } else {
      EthereumBridgeJs.sendError(controller, id, value.toString());
    }
  }

  static void _handleSignPersonalMessage(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    object?.let((obj) async {
      var url = await _getHtmlInfo(controller);
      var hexData = obj["data"] ?? "";
      toPage(context, builder: (context) {
        return SignMessage(
          hexData: hexData,
          isSignPersonal: true,
          signType: SignMessageType.SMSignPersonalMessageType,
          chainInfo: chainInfo,
          dappUrlHost: url,
          closeCallBack: () => {},
        );
      }).then((value) {
        DappWeb3Bridge.processSignResult(
          id: id,
          controller: controller,
          type: 'persional',
          value: value,
          chain: chainInfo.chain,
        );
      });
    });
  }

  static ChainInfo chainInfo(String chain) {
    return MSXChainService.ins.findChainInfo(chain: chain)!;
  }

  static void _handleSignMessage(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    object?.let((obj) async {
      var url = await _getHtmlInfo(controller);
      var hexData = obj["data"] ?? "";
      toPage(context, builder: (context) {
        return SignMessage(
          hexData: hexData,
          isSignPersonal: false,
          signType: SignMessageType.SMSignMessageType,
          chainInfo: chainInfo,
          dappUrlHost: url,
          closeCallBack: () {},
        );
      }).then((value) {
        DappWeb3Bridge.processSignResult(
          id: id,
          controller: controller,
          type: 'message',
          value: value,
          chain: chainInfo.chain,
        );
      });
    });
  }

  static void _handleSignTypedMessage(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    object?.let((obj) async {
      var url = await _getHtmlInfo(controller);
      var hexData = obj["data"] ?? "";
      var rawData = jsonEncode(obj["raw"]);
      SignMessageType signType;
      if (name == "eth_signTypedData") {
        signType = SignMessageType.SMSignTypedMessageType_V1;
      } else if (name == "eth_signTypedData_v3") {
        signType = SignMessageType.SMSignTypedMessageType_V3;
      } else {
        signType = SignMessageType.SMSignTypedMessageType_V4;
      }
      toPage(context, builder: (context) {
        return SignMessage(
          hexData: hexData,
          isSignPersonal: false,
          signType: signType,
          chainInfo: chainInfo,
          rawData: rawData,
          dappUrlHost: url,
          closeCallBack: () {},
        );
      }).then((value) {
        DappWeb3Bridge.processSignResult(
          id: id,
          controller: controller,
          type: 'typedMessage',
          value: value,
          chain: chainInfo.chain,
        );
      });
    });
  }

  static void _handleEcRecover(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    if (object != null) {
      var message = object['message'];
      if (message is String) {
        message = hexToBytes(object['message']);
      }
      String address = WalletCoreApi().recoverSignature(
          signature: object['signature'], message: message);
      String result = EthereumBridgeJs.getStringResult(id, address);
      controller.evaluateJavascript(source: result);
    }
  }

  //请求账户
  static void _handleRequestAccounts(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) async {
      String address = await MSXWeb3AccountService.ins.getAddress();
      String result = EthereumBridgeJs.getStringsResult(id, [address]);
      controller.evaluateJavascript(source: result);
    try {
      final dapp = Get.find<Web3DAppWebViewPageController>();
      var url = await _getHtmlInfo(controller);
      if (url != null) {
        MSXEventsTrackUtil.track(MSXConstants.WEB3_EVENT_DAPP_CONNECT_INITIATE,
            properties: MSXWeb3EventsTrackUtil.trackSignPage(
              dappUrl: url,
              dappHost: MSXCommonUtils.extractHost(url),
              connectType: dapp.openDappType.value ?? MSXOpenDappType.manual_input.value,
            ));
      }
    } catch (e) {
    }
  }

  //不支持
  static void _handleWatchAsset(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    controller.evaluateJavascript(
        source: (EthereumBridgeJs.getStringResult(id, 'not support')));
  }

  //添加网络,直接调用切换网络。若是未支持的网络，则返回null
  static void _handleAddEthereumChain(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    switchChain(context, id, controller, name, object);
  }

  //切换网络
  static void _handleSwitchEthereumChain(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) {
    switchChain(context, id, controller, name, object);
  }

  //请求账户
  static Future<void> _handleCallRPC(
    BuildContext context, {
    required InAppWebViewController controller,
    required int id,
    required String network,
    required ChainInfo chainInfo,
    required String name,
    Map<String, dynamic>? object,
  }) async {
    Map<String, dynamic>? map = object;

    if (map == null) {
      return;
    }
    String result = '';

    MSXOnChainEvm()
        .callRPC(chainInfo.chain,
            method: map['method'], params: map['params'])
        .then((json) {
      result = EthereumBridgeJs.getObjectResult(id, json);
      controller.evaluateJavascript(source: result);
    }).catchError((error) {
      if (error is rpc.RPCError) {
        EthereumBridgeJs.sendError(controller, id, error.message);
      } else {
        EthereumBridgeJs.sendError(controller, id, error.toString());
      }
    });
  }

  static Uri parasUrl(String url) {
    return Uri.parse(url);
  }

  static void switchChain(
    BuildContext context,
    int id,
    InAppWebViewController controller,
    String name,
    Map<String, dynamic>? object,
  ) {
    object?.let((obj) async {
      var url = await _getHtmlInfo(controller);
      int chainId = BigInt.parse(obj['chainId']).toInt();

      ChainInfo? chainInfo =
          MSXChainService.ins.findChainInfoById(chainId: chainId);

      if (chainInfo == null) {
        controller.evaluateJavascript(
            source: EthereumBridgeJs.getErrorResult(
                id, "chain id not support"));
        return;
      }
      var dapp = Get.find<DappController>();
      dapp.changeInjectChain(context, chainInfo,
          respId: id, needReload: false);
    });
  }

  static Future<T?> toPage<T>(BuildContext context,
      {required WidgetBuilder builder}) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: builder),
    );
  }
}
