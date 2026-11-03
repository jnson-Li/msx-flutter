import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';

class DeliveryService extends MSXAuthSecurityService {
  final sent = <MSXSendCodeDTO>[];
  bool fail = false;
  Object? sendError;
  @override
  Future<void> doSendCode({required MSXSendCodeDTO data}) async {
    if (sendError != null) throw sendError!;
    if (fail) throw StateError('fixture send failure');
    sent.add(data);
  }
}

class DeliveryChallenge extends MSXLoginChallengeService {
  int calls = 0;
  bool cancel = false;
  void Function()? afterVerify;
  @override
  Future<MSXLoginChallenge?> verify() async {
    calls++;
    afterVerify?.call();
    return cancel ? null : const MSXLoginChallenge(certificate: 'fixture');
  }
}

void main() {
  setUp(() {
    MSXCaptchaCertificateTracker.instance.clear();
  });

  // 验证发码契约而非 UI 实现：有凭证只传服务器会话，无凭证才用收件地址与人机验证结果。
  test('有效 faCheckId 首发和重发均不极验、不覆盖缓存用户', () async {
    final service = DeliveryService();
    final challenge = DeliveryChallenge();
    for (var i = 0; i < 2; i++) {
      expect(
          await service.sendAuthenticationCode(
              data: MSXSendCodeDTO(
                  codeType: 'USER_2001',
                  msgType: 2,
                  faCheckId: ' fixture ',
                  receiveAddress: 'fixture@example.com',
                  countryCode: '86',
                  puzzleValidateString: 'old-fixture'),
              challenge: challenge),
          isTrue);
    }
    expect(challenge.calls, 0);
    expect(service.sent.length, 2);
    for (final data in service.sent) {
      expect(data.faCheckId, 'fixture');
      expect(data.receiveAddress, isNull);
      expect(data.countryCode, isNull);
      expect(data.puzzleValidateString, isNull);
    }
  });
  test('null、空白、字符串 null 都先极验再发码', () async {
    for (final id in <String?>[null, '', '  ', 'null', ' NULL ']) {
      final service = DeliveryService();
      final challenge = DeliveryChallenge();
      expect(
          await service.sendAuthenticationCode(
              data: MSXSendCodeDTO(
                  codeType: 'USER_2001',
                  msgType: 2,
                  faCheckId: id,
                  receiveAddress: 'fixture@example.com'),
              challenge: challenge),
          isTrue);
      expect(challenge.calls, 1);
      expect(service.sent.single.faCheckId, isNull);
      expect(service.sent.single.receiveAddress, 'fixture@example.com');
      expect(service.sent.single.puzzleValidateString, 'fixture');
    }
  });
  test('旧流程极验取消或页面销毁后不发码', () async {
    final service = DeliveryService();
    final challenge = DeliveryChallenge()..cancel = true;
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(codeType: 'USER_2001'), challenge: challenge),
        isFalse);
    var active = true;
    challenge.cancel = false;
    challenge.afterVerify = () => active = false;
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(codeType: 'USER_2001'),
            challenge: challenge,
            isActive: () => active),
        isFalse);
    expect(service.sent, isEmpty);
  });
  test('发码异常传回调用方，重试仍沿用有凭证免极验规则', () async {
    final service = DeliveryService()..fail = true;
    final challenge = DeliveryChallenge();
    final data = MSXSendCodeDTO(codeType: 'USER_2001', faCheckId: 'fixture');
    await expectLater(
        service.sendAuthenticationCode(data: data, challenge: challenge),
        throwsStateError);
    service.fail = false;
    expect(
        await service.sendAuthenticationCode(data: data, challenge: challenge),
        isTrue);
    expect(challenge.calls, 0);
  });

  // 验证缺少 faCheckId 的连续跳转发码规则：前序已签发凭证剩余额度可直接免滑消费，额度耗尽或遇 104 失效时才重新拉起阿里云验证。
  test('无 faCheckId 时优先复用前序剩余凭证额度，耗尽后重新触发验证', () async {
    final service = DeliveryService();
    final challenge = DeliveryChallenge();
    MSXCaptchaCertificateTracker.instance.recordIssued('cert-reuse|3');
    MSXCaptchaCertificateTracker.instance.consumeOnSubmit('cert-reuse|3');

    // 第 2 次核实额度直接免滑复用
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(
                codeType: 'USER_2001',
                msgType: 2,
                receiveAddress: 'fixture@example.com',
                puzzleValidateString: 'cert-reuse|3'),
            challenge: challenge),
        isTrue);
    expect(challenge.calls, 0);
    expect(service.sent.single.puzzleValidateString, 'cert-reuse|3');

    // 2 次额度用满后再次发码，必须重新拉起人机验证换取新凭证
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(
                codeType: 'USER_2001',
                msgType: 2,
                receiveAddress: 'fixture@example.com',
                puzzleValidateString: 'cert-reuse|3'),
            challenge: challenge),
        isTrue);
    expect(challenge.calls, 1);
    expect(service.sent.last.puzzleValidateString, 'fixture');
  });

  test('传入 preVerifiedChallenge 时不再重复拉起验证，且 104 错误立即作废凭证', () async {
    final service = DeliveryService();
    final challenge = DeliveryChallenge();
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(
                codeType: 'USER_2001',
                msgType: 2,
                receiveAddress: 'fixture@example.com'),
            challenge: challenge,
            preVerifiedChallenge:
                const MSXLoginChallenge(certificate: 'pre-cert|3')),
        isTrue);
    expect(challenge.calls, 0);
    expect(service.sent.single.puzzleValidateString, 'pre-cert|3');
    expect(MSXCaptchaCertificateTracker.instance.canReuse('pre-cert|3'), isTrue);

    // 复用剩余 1 次时若服务端返回 104，应立即作废该凭证
    service.sendError = MSXJCBizError.jc3(
        requestOptions: RequestOptions(path: '/doSendCode'),
        code: '104',
        ma: const [],
        reason: 'captcha invalid');
    await expectLater(
        service.sendAuthenticationCode(
            data: MSXSendCodeDTO(
                codeType: 'USER_2001',
                msgType: 2,
                receiveAddress: 'fixture@example.com',
                puzzleValidateString: 'pre-cert|3'),
            challenge: challenge),
        throwsA(isA<MSXJCBizError>()));
    expect(
        MSXCaptchaCertificateTracker.instance.canReuse('pre-cert|3'), isFalse);
  });

  test('2FA 页面手动点击重新发送（forceCaptcha=true）时即使持有有效 faCheckId 也触发滑块验证，取消不发码',
      () async {
    final service = DeliveryService();
    final challenge = DeliveryChallenge()..cancel = true;

    // 1. 手动重发时取消滑块：阻断发码并返回 false
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(
                codeType: 'USER_2001',
                msgType: 2,
                faCheckId: ' fixture ',
                receiveAddress: 'fixture@example.com'),
            challenge: challenge,
            forceCaptcha: true),
        isFalse);
    expect(challenge.calls, 1);
    expect(service.sent, isEmpty);

    // 2. 手动重发滑块验证通过：保留有效 faCheckId 并附带新签发的 puzzleValidateString
    challenge.cancel = false;
    expect(
        await service.sendAuthenticationCode(
            data: MSXSendCodeDTO(
                codeType: 'USER_2001',
                msgType: 2,
                faCheckId: ' fixture ',
                receiveAddress: 'fixture@example.com'),
            challenge: challenge,
            forceCaptcha: true),
        isTrue);
    expect(challenge.calls, 2);
    expect(service.sent.single.faCheckId, 'fixture');
    expect(service.sent.single.receiveAddress, isNull);
    expect(service.sent.single.puzzleValidateString, 'fixture');
  });
}
