import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_login_entry_session_guard.dart';

void main() {
  group('isUnauthorizedSessionProbeResponse', () {
    test('HTTP 401 或 302 视为未授权失效', () {
      expect(
        isUnauthorizedSessionProbeResponse(statusCode: 401, data: null),
        isTrue,
      );
      expect(
        isUnauthorizedSessionProbeResponse(statusCode: 302, data: 'redirect'),
        isTrue,
      );
    });

    test('HTTP 200 且响应体 code 为 401（整型、字符串或 JSON 文本）视为失效', () {
      expect(
        isUnauthorizedSessionProbeResponse(
          statusCode: 200,
          data: {'code': 401},
        ),
        isTrue,
      );
      expect(
        isUnauthorizedSessionProbeResponse(
          statusCode: 200,
          data: {'code': '401'},
        ),
        isTrue,
      );
      expect(
        isUnauthorizedSessionProbeResponse(
          statusCode: 200,
          data: '{"code":401,"msg":"unauthorized"}',
        ),
        isTrue,
      );
    });

    test('正常业务成功、500 或非法响应体均不误判为 401', () {
      expect(
        isUnauthorizedSessionProbeResponse(
          statusCode: 200,
          data: {'code': 0, 'data': {}},
        ),
        isFalse,
      );
      expect(
        isUnauthorizedSessionProbeResponse(
          statusCode: 200,
          data: {'rc': 0, 'result': {}},
        ),
        isFalse,
      );
      expect(
        isUnauthorizedSessionProbeResponse(statusCode: 500, data: null),
        isFalse,
      );
      expect(
        isUnauthorizedSessionProbeResponse(
          statusCode: 200,
          data: 'not-json',
        ),
        isFalse,
      );
      expect(
        isUnauthorizedSessionProbeResponse(statusCode: 200, data: null),
        isFalse,
      );
    });
  });

  group('MSXLoginEntrySessionGuard', () {
    test('未登录状态（token 为空）不发起探测也不触发失效清理', () async {
      var probeCount = 0;
      var confirmCount = 0;
      String? currentToken;

      final guard = MSXLoginEntrySessionGuard(
        readCurrentToken: () => currentToken,
        readSessionGeneration: () => 0,
        probeTokenExpired: (_) async {
          probeCount++;
          return true;
        },
        onSessionExpiredConfirmed: () => confirmCount++,
      );

      await guard.verifyCurrentSessionIfLoggedIn();
      currentToken = '';
      await guard.verifyCurrentSessionIfLoggedIn();

      expect(probeCount, 0);
      expect(confirmCount, 0);
    });

    test('已登录且服务端返回 401 且代际一致时触发一次失效确认', () async {
      final probedTokens = <String>[];
      var confirmCount = 0;

      final guard = MSXLoginEntrySessionGuard(
        readCurrentToken: () => 'stale-token',
        readSessionGeneration: () => 3,
        probeTokenExpired: (token) async {
          probedTokens.add(token);
          return true;
        },
        onSessionExpiredConfirmed: () => confirmCount++,
      );

      await guard.verifyCurrentSessionIfLoggedIn();

      expect(probedTokens, ['stale-token']);
      expect(confirmCount, 1);
    });

    test('服务端校验有效（200）时不触发失效清理', () async {
      var confirmCount = 0;

      final guard = MSXLoginEntrySessionGuard(
        readCurrentToken: () => 'valid-token',
        readSessionGeneration: () => 1,
        probeTokenExpired: (_) async => false,
        onSessionExpiredConfirmed: () => confirmCount++,
      );

      await guard.verifyCurrentSessionIfLoggedIn();

      expect(confirmCount, 0);
    });

    test('网络或未知异常仅上报不抛出且不误清登录态', () async {
      final errors = <Object>[];
      var confirmCount = 0;

      final guard = MSXLoginEntrySessionGuard(
        readCurrentToken: () => 'token-a',
        readSessionGeneration: () => 1,
        probeTokenExpired: (_) => Future<bool>.error(StateError('timeout')),
        onSessionExpiredConfirmed: () => confirmCount++,
        onProbeError: errors.add,
      );

      await expectLater(guard.verifyCurrentSessionIfLoggedIn(), completes);
      expect(confirmCount, 0);
      expect(errors, hasLength(1));
    });

    test('同 token 同代际并发重复调用仅探测一次；完成后可再次探测', () async {
      final gate = Completer<bool>();
      var probeCount = 0;
      var confirmCount = 0;

      final guard = MSXLoginEntrySessionGuard(
        readCurrentToken: () => 'token-a',
        readSessionGeneration: () => 2,
        probeTokenExpired: (_) {
          probeCount++;
          return probeCount == 1 ? gate.future : Future<bool>.value(false);
        },
        onSessionExpiredConfirmed: () => confirmCount++,
      );

      final f1 = guard.verifyCurrentSessionIfLoggedIn();
      final f2 = guard.verifyCurrentSessionIfLoggedIn();
      expect(probeCount, 1);

      gate.complete(false);
      await Future.wait([f1, f2]);
      expect(confirmCount, 0);

      await guard.verifyCurrentSessionIfLoggedIn();
      expect(probeCount, 2);
    });

    test('探测期间若已重登或切换代际，丢弃过期的 401 结果', () async {
      final gate = Completer<bool>();
      var currentToken = 'stale-token';
      var generation = 1;
      var confirmCount = 0;

      final guard = MSXLoginEntrySessionGuard(
        readCurrentToken: () => currentToken,
        readSessionGeneration: () => generation,
        probeTokenExpired: (_) => gate.future,
        onSessionExpiredConfirmed: () => confirmCount++,
      );

      final pending = guard.verifyCurrentSessionIfLoggedIn();
      // 模拟探测期间 token 已刷新或切号（token 变更或代际变更均丢弃）。
      currentToken = 'fresh-token';
      gate.complete(true);
      await pending;
      expect(confirmCount, 0);

      // token 恰好相同但代际已变化，同样丢弃旧探测结果。
      final gate2 = Completer<bool>();
      final guard2 = MSXLoginEntrySessionGuard(
        readCurrentToken: () => 'same-token',
        readSessionGeneration: () => generation,
        probeTokenExpired: (_) => gate2.future,
        onSessionExpiredConfirmed: () => confirmCount++,
      );
      final pending2 = guard2.verifyCurrentSessionIfLoggedIn();
      generation++;
      gate2.complete(true);
      await pending2;
      expect(confirmCount, 0);
    });
  });
}
