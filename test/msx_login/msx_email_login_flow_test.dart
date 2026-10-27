import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';

void main() {
  late MSXEmailLoginFlow flow;
  late List<String> events;
  var hasPassword = true;
  MSXLoginChallenge? challenge;
  setUp(() {
    events = [];
    hasPassword = true;
    challenge = const MSXLoginChallenge(certificate: 'fixture');
    flow = MSXEmailLoginFlow(
      hasPassword: (_) async {
        events.add('check');
        return hasPassword;
      },
      verify: () async {
        events.add('captcha');
        return challenge;
      },
      authenticate: (_, secret, certificate) async {
        events.add(secret == null ? 'passwordless-auth' : 'password-auth');
        expect(certificate == 'fixture' || certificate == null, isTrue);
      },
      onChanged: () {},
    );
    flow.updateEmail('fixture@example.com', valid: true);
  });
  tearDown(() => flow.dispose());

  test('下一步只显示密码，点击登录才极验并认证', () async {
    await flow.submit();
    expect(events, ['check']);
    expect(flow.passwordStep, isTrue);
    expect(flow.canSubmit, isFalse);
    flow.password = 'fixture';
    await flow.submit();
    expect(events, ['check', 'captcha', 'password-auth']);
  });
  test('无密码旧账户继续走极验及既有认证流程', () async {
    hasPassword = false;
    await flow.submit();
    expect(events, ['check', 'captcha', 'passwordless-auth']);
  });
  test('极验取消或失败不发登录请求且允许重试', () async {
    await flow.submit();
    flow.password = 'fixture';
    challenge = null;
    await flow.submit();
    expect(events, ['check', 'captcha']);
    expect(flow.canSubmit, isTrue);
  });
  test('服务端关闭极验才允许空凭证继续', () async {
    hasPassword = false;
    challenge = const MSXLoginChallenge();
    await flow.submit();
    expect(events.last, 'passwordless-auth');
  });
  test('返回邮箱清除密码，非法账号不能继续', () async {
    await flow.submit();
    flow.password = 'fixture';
    flow.backToEmail();
    expect(flow.password.isEmpty, isTrue);
    expect(flow.passwordStep, isFalse);
    flow.updateEmail('123456789', valid: false);
    await flow.submit();
    expect(events, ['check']);
  });
  test('并发点击不会重复验证，离页后忽略旧结果', () async {
    final pending = Completer<bool>();
    var checks = 0;
    flow.dispose();
    flow = MSXEmailLoginFlow(
        hasPassword: (_) {
          checks++;
          return pending.future;
        },
        verify: () async {
          events.add('captcha');
          return challenge;
        },
        authenticate: (email, password, certificate) async {
          events.add('auth');
        },
        onChanged: () {});
    flow.updateEmail('fixture@example.com', valid: true);
    final first = flow.submit();
    await flow.submit();
    expect(checks, 1);
    flow.dispose();
    pending.complete(false);
    await first;
    expect(events, isEmpty);
  });
  test('请求异常正常抛出且解除忙碌状态', () async {
    flow.dispose();
    flow = MSXEmailLoginFlow(
        hasPassword: (_) async => throw StateError('fixture'),
        verify: () async => challenge,
        authenticate: (email, password, certificate) async {},
        onChanged: () {});
    flow.updateEmail('fixture@example.com', valid: true);
    await expectLater(flow.submit(), throwsStateError);
    expect(flow.busy, isFalse);
    expect(flow.canSubmit, isTrue);
  });
}
