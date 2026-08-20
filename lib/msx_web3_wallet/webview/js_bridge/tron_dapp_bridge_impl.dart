import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_eval_js.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_base.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/sign_message.dart';
import 'package:msx/msx_web3_wallet/webview/dialog/tron_sign_transation.dart';

const String kDappSign = 'dapp_sign';
const String kDappSignType = 'sign_type';
const String kDappSignResult = 'sign_result';

typedef HandleTronDappMethod = void Function(
  BuildContext context, {
  required InAppWebViewController controller,
  required String network,
  required String name,
  Map<String, dynamic>? object,
});

class TronDappWeb3Bridge {

  static final Map<MSXJsEmitHandler, HandleTronDappMethod> _tronMethodMap = {
    MSXJsEmitHandler.tronSignTransaction: _handleSignTransaction,
    MSXJsEmitHandler.tronRequestAccounts: _handleRequestAccounts,
    MSXJsEmitHandler.tronSignMessage: _handleSignMessage,
  };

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
    _tronMethodMap[MSXJsEmitHandler.fromValue(name)]?.call(
      context,
      controller: controller,
      network: network,
      name: name,
      object: objects
    );
  }

  // ------------- solana 相关 -----------------------
  static void _handleRequestAccounts(BuildContext context, {
    required InAppWebViewController controller,
    required String network,
    required String name,
    Map<String, dynamic>? object,
  }) async {
    String address = await MSXWeb3AccountService.ins.getAddress();
    const handler = MSXJsEmitHandler.tronRequestAccounts;
    dappJsEmitHandler(controller, handler: handler, data: [address]);
  }

  static void _handleSignTransaction(BuildContext context, {
    required InAppWebViewController controller,
    required String network,
    required String name,
    Map<String, dynamic>? object,
  }) async {
    const handler = MSXJsEmitHandler.tronSignTransaction;
    object?.let((self) async {
      var url = await _getHtmlInfo(controller);
      SignBase widgetRef;
      widgetRef = TronSignTransactionDialog(
        dappUrlHost: url,
        data: self,
        chainInfo: gTronChainInfo,
        closeCallBack: () {},
      );
      toPage(context, builder: (context) {
        return widgetRef;
      }).then((value) {
        if (value is SignResult) {
          dappJsEmitHandler(controller, handler: handler, data: value.txId);
        } else if (value == null){
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.UserRejectedRequestError, message: context.l10n().canceled);
        } else {
          if (kDebugMode) {
          }
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.InternalError, message: value.toString());
        }
      });
    });
  }

  static void _handleSignMessage(BuildContext context, {
    required InAppWebViewController controller,
    required String network,
    required String name,
    Map<String, dynamic>? object,
  }) async {
    const handler = MSXJsEmitHandler.tronSignMessage;
    object?.let((obj) async {
      var url = await _getHtmlInfo(controller);
      var hexData = obj["data"] ?? "";
      toPage(context, builder: (context) {
        return SignMessage(
          hexData: hexData,
          isSignPersonal: true,
          signType: SignMessageType.SMSignTronMessageType,
          chainInfo: gTronChainInfo,
          dappUrlHost: url,
          closeCallBack: () => {},
        );
      }).then((value) {
        if (value is SignMessageResult) {
          dappJsEmitHandler(controller, handler: handler, data: value.signedHexData);
        } else if (value == null){
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.UserRejectedRequestError, message: context.l10n().canceled);
        } else {
          if (kDebugMode) {
          }
          dappJsEmitHandler(controller, handler: handler, status: MSXDappResStatus.InternalError, message: value.toString());
        }
      });
    });
  }
}