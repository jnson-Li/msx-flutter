import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_eval_js.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sol_sign_transation.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_message.dart';

typedef HandleSolDappMethod = void Function(
    BuildContext context, {
    required InAppWebViewController controller,
    required String network,
    required String name,
    Map<String, dynamic>? object,
    });

class SolanaDappWeb3Bridge {
  static final Map<MSXJsEmitHandler, HandleSolDappMethod> _solMethodMap = {
    MSXJsEmitHandler.solConnect: _handleSolConnect,
    MSXJsEmitHandler.solSignRawTransaction: _handleSolSignTransaction,
    MSXJsEmitHandler.solSignRawTransactionMulti: _handleSolSignRawTransactionMulti,
    MSXJsEmitHandler.solSignMessage: _handleSolSignMessage,
  };

  // ------------- solana 相关 -----------------------
  static void _handleSolConnect(
      BuildContext context, {
        required InAppWebViewController controller,
        required String network,
        required String name,
        Map<String, dynamic>? object,
      }) async {
    String address = await MSXWeb3AccountService.ins.getAddress();
    const handler = MSXJsEmitHandler.solConnect;
    dappJsEmitHandler(controller, handler: handler, data: {"publicKey": address});
  }

  static void _handleSolSignTransaction(
      BuildContext context, {
        required InAppWebViewController controller,
        required String network,
        required String name,
        Map<String, dynamic>? object,
      }) async {
    const handler = MSXJsEmitHandler.solSignRawTransaction;
    var url = await _getHtmlInfo(controller);
    object?.let((self) async {
      SignBase widgetRef;
      widgetRef = SolSignTransactionDialog(
        dappUrlHost: url,
        data: self["transaction"],
        chainInfo: gSolanaChainInfo,
        closeCallBack: () {},
      );
      toPage(context, builder: (context) {
        return widgetRef;
      }).then((value) {
        if (value == null) {
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.UserRejectedRequestError, message: context.l10n().canceled);
        } else if (value is SignResult) {
          dappJsEmitHandler(controller, handler: handler, data: value.txId);
        } else {
          if (kDebugMode) {
          }
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.InternalError, message: value.toString());
        }
      });
    });
  }

  static void _handleSolSignRawTransactionMulti(
      BuildContext context, {
        required InAppWebViewController controller,
        required String network,
        required String name,
        Map<String, dynamic>? object,
      }) async {
    const handler = MSXJsEmitHandler.solSignRawTransactionMulti;
    var url = await _getHtmlInfo(controller);
    object?.let((self) async {
      SignBase widgetRef;
      widgetRef = SolSignTransactionDialog(
        dappUrlHost: url,
        dataList: self["transactions"],
        chainInfo: gSolanaChainInfo,
        closeCallBack: () {},
      );
      toPage(context, builder: (context) {
        return widgetRef;
      }).then((value) {
        if (value == null) {
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.UserRejectedRequestError, message: context.l10n().canceled);
        } else if (value is List<String>) {
          dappJsEmitHandler(controller, handler: handler, data: value);
        } else {
          if (kDebugMode) {
          }
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.InternalError, message: value.toString());
        }
      });
    });
  }

  static void _handleSolSignMessage(
      BuildContext context, {
        required InAppWebViewController controller,
        required String network,
        required String name,
        Map<String, dynamic>? object,
      }) async {
    const handler = MSXJsEmitHandler.solSignMessage;
    object?.let((obj) async {
      var url = await _getHtmlInfo(controller);
      var hexData = obj["data"] ?? "";
      toPage(context, builder: (context) {
        return SignMessage(
          hexData: hexData,
          isSignPersonal: true,
          signType: SignMessageType.SMSignSolMessageType,
          chainInfo: gSolanaChainInfo,
          dappUrlHost: url,
          closeCallBack: () => {},
        );
      }).then((value) {
        if (value == null) {
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.UserRejectedRequestError, message: context.l10n().canceled);
        } else if (value is SignMessageResult) {
          dappJsEmitHandler(controller, handler: handler, data: value.signedHexData);
        } else {
          if (kDebugMode) {
          }
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.InternalError, message: value.toString());
        }
      });
    });
  }

  static Future<String?> _getHtmlInfo(
      InAppWebViewController controller) async {
    var dapp = Get.find<DappController>();
    String? dappUrl = dapp.currentVisibleUri.value?.toString() ??
        dapp.currentProcessUri.value?.toString();
    return dappUrl;
  }

  static Future<T?> toPage<T>(BuildContext context,
      {required WidgetBuilder builder}) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: builder),
    );
  }

  static void handleMethod(BuildContext context, InAppWebViewController controller, Map<String, dynamic> data) async {
    String name = data['name'];
    String network = data['network'];
    var obj = data['object'];
    Map<String, dynamic>? objects;
    if (obj is Map && obj.isNotEmpty) objects = obj.cast<String, dynamic>();
    _solMethodMap[MSXJsEmitHandler.fromValue(name)]?.call(
        context,
        controller: controller,
        network: network,
        name: name,
        object: objects
    );
  }
}