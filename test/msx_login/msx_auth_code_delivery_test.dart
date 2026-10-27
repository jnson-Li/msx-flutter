import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

class DeliveryService extends MSXAuthSecurityService {
  final sent = <MSXSendCodeDTO>[];
  bool fail = false;
  @override
  Future<void> doSendCode({required MSXSendCodeDTO data}) async {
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
  // 验证发码契约而非 UI 实现：有凭证只传服务器会话，无凭证才用收件地址与极验结果。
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
}
