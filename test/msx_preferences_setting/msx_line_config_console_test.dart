import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_config_console.dart';

void main() {
  test('构建模式与调试助手开关共同控制输出，Store 始终关闭', () {
    // 覆盖 Debug、显式启用的 Profile/Release、未启用内部包和 Store 边界。
    for (final debug in [false, true]) {
      for (final enabled in [false, true]) {
        for (final store in [false, true]) {
          for (final open in [false, true]) {
            expect(
              MSXLineConfigConsole.shouldEnable(
                isDebug: debug,
                devToolEnabled: enabled,
                isStorePackage: store,
                devToolOpen: open,
              ),
              !store && open && (debug || enabled),
              reason: 'debug=$debug enabled=$enabled store=$store open=$open',
            );
          }
        }
      }
    }
  });

  test('非 Debug 内部包在调试助手注册后补发启动摘要，后续直接输出', () {
    final messages = <String>[];
    final console = MSXLineConfigConsole(
      isEnabled: () => MSXLineConfigConsole.shouldEnable(
        isDebug: false,
        devToolEnabled: true,
        isStorePackage: false,
        devToolOpen: true,
      ),
      emit: messages.add,
    );
    console.record({'stage': 'load_start'});
    console.record({'stage': 'request_start', 'request_id': 'example-1'});
    console.record({
      'stage': 'request_error',
      'request_id': 'example-1',
      'failure_category': 'tls_handshake'
    });
    expect(messages, isEmpty);
    console.enable();
    expect(messages, hasLength(3));
    console.enable();
    expect(messages, hasLength(3));
    console.record({'stage': 'fallback', 'outcome': 'default_line_applied'});
    expect(messages, hasLength(4));
    final summaries = messages
        .map((message) =>
            jsonDecode(message.substring('[config.json] '.length)) as Map)
        .toList();
    expect(summaries.map((s) => s['stage']),
        ['load_start', 'request_start', 'request_error', 'fallback']);
    expect(summaries[2]['failure_category'], 'tls_handshake');
  });

  test('摘要排除响应片段、请求头与异常原文', () {
    final messages = <String>[];
    final console =
        MSXLineConfigConsole(isEnabled: () => true, emit: messages.add);
    console.enable();
    console.record({
      'stage': 'response',
      'status_code': 200,
      'outcome': 'success',
      'response_body_preview': '{"lineswitch":[]}',
      'error_message': 'raw message',
      'headers': {'Authorization': '[test]'}
    });
    final summary =
        jsonDecode(messages.single.substring('[config.json] '.length));
    expect(summary,
        {'stage': 'response', 'status_code': 200, 'outcome': 'success'});
  });

  test('注册前最多缓存最近 20 条摘要', () {
    final messages = <String>[];
    final console =
        MSXLineConfigConsole(isEnabled: () => true, emit: messages.add);
    for (var i = 0; i < 25; i++) {
      console.record({'stage': 'request_start', 'request_id': '$i'});
    }
    console.enable();
    expect(messages, hasLength(20));
    expect(messages.first, contains('"request_id":"5"'));
    expect(messages.last, contains('"request_id":"24"'));
  });

  test('开关关闭时不输出，且不会补发关闭前遗留的摘要', () {
    final messages = <String>[];
    var enabled = true;
    final console =
        MSXLineConfigConsole(isEnabled: () => enabled, emit: messages.add);
    console.record({'stage': 'load_start'});
    enabled = false;
    console.enable();
    console.record({'stage': 'request_start'});
    expect(messages, isEmpty);
    enabled = true;
    console.enable();
    expect(messages, isEmpty);
    console.record({'stage': 'response'});
    enabled = false;
    console.record({'stage': 'fallback'});
    expect(messages, hasLength(1));
  });
}
