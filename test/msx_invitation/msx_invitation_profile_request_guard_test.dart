import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_profile_request_guard.dart';

void main() {
  group('邀请返佣用户信息请求守卫', () {
    test('同一登录身份下的最新请求结果被接受', () {
      final guard = MSXInvitationProfileRequestGuard();
      final ticket = guard.begin('token-a');

      expect(guard.accepts(ticket, 'token-a'), isTrue);
    });

    test('退出登录前发起、退出后返回的请求结果被丢弃', () {
      final guard = MSXInvitationProfileRequestGuard();
      final ticket = guard.begin('token-a');

      // 请求未返回时退出登录
      guard.invalidate();

      expect(guard.accepts(ticket, null), isFalse);
      expect(guard.accepts(ticket, ''), isFalse);
    });

    test('退出后以同一身份重新登录，旧请求结果仍被丢弃，新请求被接受', () {
      final guard = MSXInvitationProfileRequestGuard();
      final staleTicket = guard.begin('token-a');
      guard.invalidate();
      final freshTicket = guard.begin('token-a');

      expect(guard.accepts(staleTicket, 'token-a'), isFalse);
      expect(guard.accepts(freshTicket, 'token-a'), isTrue);
    });

    test('切换账号后，上一个登录身份发起的请求结果被丢弃', () {
      final guard = MSXInvitationProfileRequestGuard();
      final ticket = guard.begin('token-a');

      expect(guard.accepts(ticket, 'token-b'), isFalse);
    });

    test('并发请求中只接受最后发起的请求结果', () {
      final guard = MSXInvitationProfileRequestGuard();
      final first = guard.begin('token-a');
      final second = guard.begin('token-a');

      expect(guard.accepts(first, 'token-a'), isFalse);
      expect(guard.accepts(second, 'token-a'), isTrue);
    });
  });
}
