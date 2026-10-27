import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkey_authorization.dart';

void main() {
  // 前置接口、验证页面和注册阶段的失败均被接住，不继续注册且允许重试。
  for (final failure in ['fetch', 'empty', 'verify', 'register']) {
    test('handles $failure failure and allows retry', () async {
      final flow = MSXPasskeyAuthorization();
      var errors = 0;
      var registered = 0;
      await flow.run<int>(
        isActive: () => true,
        fetch: () async {
          if (failure == 'fetch') throw StateError('HTTP 500 fixture');
          return failure == 'empty' ? null : 1;
        },
        needsVerification: (_) => true,
        verify: (_) async {
          if (failure == 'verify') throw StateError('verification fixture');
          return true;
        },
        register: () async {
          if (failure == 'register') throw StateError('register fixture');
          registered++;
        },
        onError: (_) => errors++,
      );
      expect(errors, 1);
      expect(registered, 0);
      expect(flow.busy, isFalse);
      await flow.run<int>(
        isActive: () => true,
        fetch: () async => 1,
        needsVerification: (_) => false,
        verify: (_) async => throw StateError('Must skip recent verification'),
        register: () async {
          registered++;
        },
        onError: (_) => errors++,
      );
      expect(registered, 1);
      expect(errors, 1);
    });
  }

  test('verification success registers and cancellation stops', () async {
    for (final verified in [true, false]) {
      var registered = false;
      await MSXPasskeyAuthorization().run<int>(
        isActive: () => true,
        fetch: () async => 1,
        needsVerification: (_) => true,
        verify: (_) async => verified,
        register: () async {
          registered = true;
        },
        onError: (_) => fail('Unexpected error'),
      );
      expect(registered, verified);
    }
  });

  test('duplicate taps and disposed page never continue', () async {
    final flow = MSXPasskeyAuthorization();
    final pending = Completer<int>();
    var active = true;
    var fetched = 0;
    Future<void> run() => flow.run<int>(
          isActive: () => active,
          fetch: () {
            fetched++;
            return pending.future;
          },
          needsVerification: (_) => true,
          verify: (_) async => fail('Page disposed'),
          register: () async => fail('Page disposed'),
          onError: (_) => fail('Page disposed'),
        );
    final first = run();
    await run();
    expect(fetched, 1);
    active = false;
    pending.completeError(StateError('HTTP 500 after dispose'));
    await first;
    expect(flow.busy, isFalse);
  });
}
