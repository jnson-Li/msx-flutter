import 'dart:convert';
import 'dart:math';

import 'msx_web_game_models.dart';

/// WebGame 的 JSBridge：注入脚本、回调脚本和消息解析。
///
/// 对应 RN `OAuthBridge.ts` 与 `saveImageBridge.ts`。H5 侧协议保持不变：
/// 注入 `window.MSXBridge` / `window.AppBridge` / `window.bridge`，
/// 调用 `requestOAuth`、`requestTransferAuth`，结果通过 `window.onXxx` 回调或同名 CustomEvent 回传。

/// 原生侧注册的 JS Handler 名称。
const String kWebGameBridgeHandlerName = 'MSXWebGameBridge';

/// 让 `window.ReactNativeWebView.postMessage` 转发到 flutter_inappwebview。
///
/// RN 的注入脚本固定调用 `window.ReactNativeWebView.postMessage`，这里补一层转发，
/// [kWebGameInjectScript] 才能与 RN 逐字一致。flutter_inappwebview 的 callHandler
/// 在平台就绪前不可用，因此先缓存消息，等 `flutterInAppWebViewPlatformReady` 后再发送。
const String kWebGameMessageShim = r'''
(function() {
  if (window.ReactNativeWebView) return;
  var pending = [];
  function flush() {
    if (!window.flutter_inappwebview || typeof window.flutter_inappwebview.callHandler !== 'function') {
      return false;
    }
    while (pending.length > 0) {
      window.flutter_inappwebview.callHandler('MSXWebGameBridge', '__MSX_BRIDGE_TOKEN__', pending.shift());
    }
    return true;
  }
  window.addEventListener('flutterInAppWebViewPlatformReady', flush);
  window.ReactNativeWebView = {
    postMessage: function(message) {
      pending.push(message);
      flush();
    }
  };
})();
''';

/// 注入脚本：在 H5 页面加载前设置 `window.MSXBridge`，内容与 RN 的 `INJECT_SCRIPT` 一致。
const String kWebGameInjectScript = r'''
(function() {
  if (window.__AppBridgeInjected) return;
  window.__AppBridgeInjected = true;

  var bridge = {
    requestOAuth: function(params) {
      if (!params || !params.appId) {
        console.warn('[MSXBridge] requestOAuth: appId is required');
        return;
      }
      // 不输出 params：其中包含 openId 等标识，WebView 控制台日志可能被导出。
      console.log('[MSXBridge] requestOAuth postMessage');
      window.ReactNativeWebView.postMessage(
        JSON.stringify({ type: 'requestOAuth', payload: params })
      );
    },
    requestTransferAuth: function(params) {
      if (!params || !params.type || !params.appId || !params.openId || !params.outOrderNo || !params.amount || !params.asset) {
        console.warn('[MSXBridge] requestTransferAuth: type, appId, openId, outOrderNo, amount and asset are required');
        return;
      }
      if (params.type !== 'deposit' && params.type !== 'withdraw') {
        console.warn('[MSXBridge] requestTransferAuth: type must be deposit or withdraw');
        return;
      }
      console.log('[MSXBridge] requestTransferAuth postMessage');
      window.ReactNativeWebView.postMessage(
        JSON.stringify({ type: 'requestTransferAuth', payload: params })
      );
    }
  };

  window.MSXBridge = bridge;
  window.AppBridge = bridge;
  if (!window.bridge) {
    window.bridge = bridge;
  }

  console.log('[MSXBridge] Injected successfully');
})();
true;
''';

/// 生成一次页面会话使用的桥令牌（安全随机，32 位十六进制）。
String generateWebGameBridgeToken([Random? random]) {
  final rng = random ?? Random.secure();
  return List.generate(16, (_) => rng.nextInt(256))
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

/// 文档开始前注入的完整脚本（转发层 + 桥对象）。
///
/// 令牌只存在于主框架注入脚本的闭包内：JS handler 在 flutter_inappwebview 6.1 中
/// 无法得知调用方框架，第三方 iframe 无法读取令牌，因此带不对令牌的调用会被
/// [extractTrustedBridgeMessage] 丢弃。
String buildWebGameUserScript(String token) {
  final shim = kWebGameMessageShim.replaceAll('__MSX_BRIDGE_TOKEN__', token);
  return '''
$shim
$kWebGameInjectScript
window.MSXBridge.firstScreenReady = function() {
  window.ReactNativeWebView.postMessage(JSON.stringify({
    type: 'firstScreenReady',
    document: JSON.stringify([location.href, performance.timeOrigin])
  }));
};
true;
''';
}

String? parseFirstScreenReadyDocument(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (decoded is! Map || decoded['type'] != 'firstScreenReady') return null;
  final document = decoded['document'];
  return document is String && document.isNotEmpty ? document : null;
}

String makeFirstScreenDocumentCheck(String document) =>
    'JSON.stringify([location.href, performance.timeOrigin]) === '
    '${jsonEncode(document)}';

/// 校验 handler 参数 `[token, message]`：令牌匹配且消息为字符串时返回消息，否则返回 null。
String? extractTrustedBridgeMessage(List<dynamic> args, String token) {
  if (args.length < 2 || args[0] != token) return null;
  final message = args[1];
  return message is String ? message : null;
}

/// 生成回调脚本：定义了全局函数就直接调用，否则派发同名 CustomEvent。
String _callbackScript({
  required String globalFunction,
  required String eventName,
  required String json,
}) {
  return '''
(function() {
  if (typeof window.$globalFunction === 'function') {
    window.$globalFunction($json);
  } else {
    window.dispatchEvent(new CustomEvent('$eventName', { detail: $json }));
  }
})();
true;
''';
}

String makeOAuthSuccessScript({required String code, bool? autoLogin}) {
  return _callbackScript(
    globalFunction: 'onOAuthSuccess',
    eventName: 'oauthSuccess',
    json: jsonEncode(
        {'code': code, if (autoLogin != null) 'autoLogin': autoLogin}),
  );
}

String makeOAuthCancelScript() {
  return _callbackScript(
    globalFunction: 'onOAuthCancel',
    eventName: 'oauthCancel',
    json: '{}',
  );
}

String makeOAuthErrorScript({required String message, int? code}) {
  return _callbackScript(
    globalFunction: 'onOAuthError',
    eventName: 'oauthError',
    json: jsonEncode({'message': message, if (code != null) 'code': code}),
  );
}

String makeTransferSuccessScript(MSXTransferResult result) {
  return _callbackScript(
    globalFunction: 'onTransferSuccess',
    eventName: 'transferSuccess',
    json: jsonEncode(result.toJson()),
  );
}

String makeTransferCancelScript({String? outOrderNo, String? reason}) {
  return _callbackScript(
    globalFunction: 'onTransferCancel',
    eventName: 'transferCancel',
    json: jsonEncode({
      if (outOrderNo != null) 'outOrderNo': outOrderNo,
      if (reason != null) 'reason': reason,
    }),
  );
}

String makeTransferErrorScript({
  String? outOrderNo,
  required String message,
  int? code,
}) {
  return _callbackScript(
    globalFunction: 'onTransferError',
    eventName: 'transferError',
    json: jsonEncode({
      if (outOrderNo != null) 'outOrderNo': outOrderNo,
      'message': message,
      if (code != null) 'code': code,
    }),
  );
}

/// 解析 H5 发来的消息，只处理已知类型，未知或字段缺失返回 null。
MSXBridgeMessage? parseBridgeMessage(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    // 非 JSON 消息（例如页面自身的 postMessage）不是桥协议，按未知消息忽略。
    return null;
  }
  if (decoded is! Map) return null;
  final payload = decoded['payload'];
  if (payload is! Map) return null;

  if (decoded['type'] == 'requestOAuth' && isJsTruthy(payload['appId'])) {
    final redirectUri = payload['redirectUri'];
    return MSXOAuthBridgeMessage(MSXOAuthRequest(
      appId: payload['appId'].toString(),
      redirectUri: isJsTruthy(redirectUri) ? redirectUri.toString() : null,
    ));
  }

  if (decoded['type'] == 'requestTransferAuth' &&
      const ['type', 'appId', 'openId', 'outOrderNo', 'amount', 'asset']
          .every((key) => isJsTruthy(payload[key]))) {
    return MSXTransferBridgeMessage(MSXTransferRequest(
      type: payload['type'].toString(),
      appId: payload['appId'].toString(),
      openId: payload['openId'].toString(),
      outOrderNo: payload['outOrderNo'].toString(),
      amount: payload['amount'].toString(),
      asset: payload['asset'].toString(),
    ));
  }
  return null;
}

/// H5 请求保存图片到相册的参数。
class MSXSaveImageParams {
  const MSXSaveImageParams({required this.dataUrl, this.fileName});

  final String dataUrl;
  final String? fileName;
}

/// 解析 `{action: 'SAVE_IMAGE', params: {dataUrl, fileName?}}`，不匹配返回 null。
MSXSaveImageParams? parseSaveImageMessage(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    // 非 JSON 消息不是保存图片协议，交给其他处理器。
    return null;
  }
  if (decoded is! Map || decoded['action'] != 'SAVE_IMAGE') return null;
  final params = decoded['params'];
  if (params is! Map || params['dataUrl'] is! String) return null;
  final fileName = params['fileName'];
  return MSXSaveImageParams(
    dataUrl: params['dataUrl'] as String,
    fileName: isJsTruthy(fileName) ? fileName.toString() : null,
  );
}
