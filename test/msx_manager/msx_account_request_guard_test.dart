import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_account_request_guard.dart';

void main() {
  test('同一账号退出并重新登录后丢弃上一次登录的请求结果', () {
    final guard = MSXAccountRequestGuard();
    guard.updateIdentity('account-a');
    final previousSession = guard.generation;

    guard.updateIdentity(null);
    expect(
      guard.accepts(generation: previousSession, identity: 'account-a'),
      isFalse,
    );

    guard.updateIdentity('account-a');
    expect(
      guard.accepts(generation: previousSession, identity: 'account-a'),
      isFalse,
    );
    expect(
      guard.accepts(generation: guard.generation, identity: 'account-a'),
      isTrue,
    );
  });

  test('相同账号通知保留在途请求，主动失效后只接受新请求', () {
    final guard = MSXAccountRequestGuard();
    guard.updateIdentity('account-a');
    final pendingRequest = guard.generation;

    expect(guard.updateIdentity('account-a'), isFalse);
    expect(
      guard.accepts(generation: pendingRequest, identity: 'account-a'),
      isTrue,
    );

    guard.invalidate();
    expect(
      guard.accepts(generation: pendingRequest, identity: 'account-a'),
      isFalse,
    );
    expect(
      guard.accepts(generation: guard.generation, identity: 'account-b'),
      isFalse,
    );
    expect(
      guard.accepts(generation: guard.generation, identity: 'account-a'),
      isTrue,
    );
  });
}
