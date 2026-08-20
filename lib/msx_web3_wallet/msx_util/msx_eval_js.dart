
import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';

enum MSXJsEmitHandler {
  // Solana 以sol开头
  solConnect('solConnect'),
  solSignRawTransaction('solSignRawTransaction'),
  solSignRawTransactionMulti('solSignRawTransactionMulti'),
  solSignMessage('solSignMessage'),
  // Tron 以tron开头
  tronSignTransaction('tronSignTransaction'),
  tronRequestAccounts('tronRequestAccounts'),
  tronSignMessage('tronSignMessage');
  const MSXJsEmitHandler(this.value);
  final String value;

  static bool hasFromValue(String value) {
    return MSXJsEmitHandler.values.any((element) => element.value == value);
  }

  static MSXJsEmitHandler fromValue(String value) {
    return MSXJsEmitHandler.values.firstWhere((element) => element.value == value);
  }
}


// ChainDisconnectedError   Provider 已与请求的链断开连接。                  4901
// DisconnectedError        Provider 已断开连接。                          4900
// InternalError            发生了内部错误。                                -32603
// InvalidInputError        方法的输入无效。                                -32000
// InvalidParamsError       方法的参数无效。                                -32602
// InvalidRequestError      请求无效。                                     -32600
// LimitExceededError       超过了限制。                                   -32005
// MethodNotFoundError      方法不存在。                                   -32601
// MethodNotSupportedError  方法不被支持。                                 -32004
// ParseError               请求不是合法的 JSON。                           -32700
// ResourceNotFoundError    资源不存在。                                   -32001
// ResourceUnavailableError 资源不可用。                                   -32002
// TransactionRejected      交易被拒绝。                                   -32003
// UnauthorizedError        请求的方法/账户未被用户授权。                   4100
// UnsupportedMethodError   Provider 不支持该方法。                         4200
// UserRejectedRequestError 用户拒绝了该请求。                              4001
enum MSXDappResStatus {
  success(200),
  ChainDisconnectedError(4901),
  DisconnectedError(4900),
  InternalError(-32603),
  InvalidInputError(-32000),
  InvalidParamsError(-32602),
  InvalidRequestError(-32600),
  LimitExceededError(-32005),
  MethodNotFoundError(-32601),
  MethodNotSupportedError(-32004),
  ParseError(-32700),
  ResourceNotFoundError(-32001),
  ResourceUnavailableError(-32002),
  TransactionRejected(-32003),
  UnauthorizedError(4100),
  UnsupportedMethodError(4200),
  UserRejectedRequestError(4001);
  const MSXDappResStatus(this.value);
  final int value;
  static bool hasFromValue(String value) {
    return MSXDappResStatus.values.any((element) => element.value == value);
  }

  static MSXDappResStatus fromValue(String value) {
    return MSXDappResStatus.values.firstWhere((element) => element.value == value);
  }

}

/// 发送js event事件
void dappJsEmitHandler(InAppWebViewController controller, {
  required MSXJsEmitHandler handler,
  MSXDappResStatus status = MSXDappResStatus.success,
  dynamic data,
  String? message
}) {
  
  String? dappType;
  if (handler.value.startsWith('tron')) {
    dappType = 'tronLink';
  } else if (handler.value.startsWith('sol')) {
    dappType = 'solana';
  }

  if (dappType == null) return;

  Map<String, dynamic> payload = {
    "code": status.value,
    "message": message
  };
  if (data is Map || data is List) {
    payload["data"] = jsonDecode(jsonEncode(data));
  } else {
     payload["data"] = data;
  }

  controller.evaluateJavascript(source: '''
    window.${dappType}.emit("${handler.value}", ${jsonEncode(payload)});
  ''');
}