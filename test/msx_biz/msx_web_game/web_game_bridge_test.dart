import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_bridge.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';

void main() {
  group('JSBridge 消息解析', () {
    test('解析 requestOAuth，redirectUri 为空时按未提供处理', () {
      final message = parseBridgeMessage(jsonEncode({
        'type': 'requestOAuth',
        'payload': {'appId': 'app1', 'redirectUri': ''},
      }));
      expect(message, isA<MSXOAuthBridgeMessage>());
      final request = (message as MSXOAuthBridgeMessage).request;
      expect(request.appId, 'app1');
      expect(request.redirectUri, isNull);
    });

    test('解析 requestTransferAuth，必填字段缺失或为空返回 null', () {
      final payload = {
        'type': 'deposit',
        'appId': 'app1',
        'openId': 'o1',
        'outOrderNo': 'n1',
        'amount': '10.5',
        'asset': 'USDT',
      };
      final ok = parseBridgeMessage(
          jsonEncode({'type': 'requestTransferAuth', 'payload': payload}));
      expect(ok, isA<MSXTransferBridgeMessage>());
      expect((ok as MSXTransferBridgeMessage).request.amount, '10.5');

      for (final key in payload.keys) {
        final broken = Map<String, dynamic>.from(payload)..[key] = '';
        expect(
          parseBridgeMessage(
              jsonEncode({'type': 'requestTransferAuth', 'payload': broken})),
          isNull,
          reason: '$key 为空时应忽略',
        );
      }
    });

    test('未知类型、非 JSON 和缺少 payload 的消息被忽略', () {
      expect(parseBridgeMessage('hello'), isNull);
      expect(
          parseBridgeMessage(jsonEncode({'type': 'x', 'payload': {}})), isNull);
      expect(parseBridgeMessage(jsonEncode({'type': 'requestOAuth'})), isNull);
      expect(parseBridgeMessage(jsonEncode([1, 2])), isNull);
    });

    test('首屏信号必须携带非空文档标识', () {
      final document = jsonEncode(['https://cfg.com/', 123]);
      expect(
          parseFirstScreenReadyDocument(
              jsonEncode({'type': 'firstScreenReady', 'document': document})),
          document);
      expect(
          parseFirstScreenReadyDocument('{"type":"firstScreenReady"}'), isNull);
      expect(parseFirstScreenReadyDocument('not json'), isNull);
    });

    test('解析保存图片消息，fileName 缺失时为 null', () {
      final params = parseSaveImageMessage(jsonEncode({
        'action': 'SAVE_IMAGE',
        'params': {'dataUrl': 'data:image/png;base64,AAA', 'fileName': 'a.png'},
      }));
      expect(params?.dataUrl, 'data:image/png;base64,AAA');
      expect(params?.fileName, 'a.png');
      // 缺少 fileName 时消息本身仍要解析成功，只是文件名为 null。
      final withoutName = parseSaveImageMessage(jsonEncode({
        'action': 'SAVE_IMAGE',
        'params': {'dataUrl': 'data:image/png;base64,AAA'},
      }));
      expect(withoutName, isNotNull);
      expect(withoutName!.dataUrl, 'data:image/png;base64,AAA');
      expect(withoutName.fileName, isNull);
      expect(parseSaveImageMessage(jsonEncode({'action': 'OTHER'})), isNull);
      expect(parseSaveImageMessage('not json'), isNull);
      expect(
        parseSaveImageMessage(jsonEncode({
          'action': 'SAVE_IMAGE',
          'params': {'dataUrl': 1},
        })),
        isNull,
      );
    });
  });

  group('回调脚本', () {
    test('OAuth 成功脚本带 code 与 autoLogin，优先调用全局函数，缺省时派发事件', () {
      final script = makeOAuthSuccessScript(code: 'c1', autoLogin: true);
      expect(script, contains('window.onOAuthSuccess'));
      expect(script, contains('"code":"c1"'));
      expect(script, contains('"autoLogin":true'));
      expect(script, contains("new CustomEvent('oauthSuccess'"));
      expect(makeOAuthSuccessScript(code: 'c1'), isNot(contains('autoLogin')));
    });

    test('OAuth 失败与取消脚本', () {
      expect(makeOAuthErrorScript(message: 'm', code: 403),
          contains('{"message":"m","code":403}'));
      expect(makeOAuthCancelScript(), contains('window.onOAuthCancel'));
    });

    test('划转脚本：成功携带结果，取消和失败携带订单号', () {
      const result = MSXTransferResult(
        appId: 'a',
        openId: 'o',
        outOrderNo: 'n',
        amount: '1.20',
        asset: 'USDT',
        type: 'deposit',
        status: 1,
      );
      final success = makeTransferSuccessScript(result);
      expect(success, contains('window.onTransferSuccess'));
      expect(success, contains('"amount":"1.20"'));
      expect(success, contains('"coreOrderId":null'));
      expect(
          makeTransferCancelScript(outOrderNo: 'n', reason: 'user_cancelled'),
          contains('"reason":"user_cancelled"'));
      final error =
          makeTransferErrorScript(outOrderNo: 'n', message: 'bad', code: 429);
      expect(error, contains('window.onTransferError'));
      expect(error, contains('"code":429'));
    });

    test('错误文案中的引号和换行被转义，不会破坏脚本', () {
      final script = makeOAuthErrorScript(message: 'a"b\nc');
      expect(script, contains(r'a\"b\nc'));
    });
  });

  group('桥令牌', () {
    test('令牌为 32 位十六进制，且每次生成不同', () {
      final a = generateWebGameBridgeToken();
      final b = generateWebGameBridgeToken();
      expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(a, isNot(b));
    });

    test('注入脚本把令牌写入转发层，且不残留占位符', () {
      final script = buildWebGameUserScript('tok123');
      expect(script, contains("callHandler('MSXWebGameBridge', 'tok123'"));
      expect(script, isNot(contains('__MSX_BRIDGE_TOKEN__')));
      expect(script, contains('window.MSXBridge'));
      expect(script, contains('window.MSXBridge.firstScreenReady'));
    });

    test('注入脚本的控制台日志不输出请求参数（避免泄露 openId）', () {
      expect(kWebGameInjectScript, isNot(contains("postMessage', params")));
      expect(kWebGameInjectScript, isNot(contains('openId, params')));
    });

    test('只接受令牌匹配的字符串消息，iframe 伪造或格式错误的调用被丢弃', () {
      expect(extractTrustedBridgeMessage(['tok', '{"a":1}'], 'tok'), '{"a":1}');
      // 第三方 iframe 不知道令牌，也无法走带令牌的转发层。
      expect(extractTrustedBridgeMessage(['{"a":1}'], 'tok'), isNull);
      expect(extractTrustedBridgeMessage(['wrong', '{"a":1}'], 'tok'), isNull);
      expect(extractTrustedBridgeMessage(['tok', 123], 'tok'), isNull);
      expect(extractTrustedBridgeMessage(const [], 'tok'), isNull);
    });
  });
}
