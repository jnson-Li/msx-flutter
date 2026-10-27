import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

// 请求替身直接返回业务数据，不依赖 DNS、邮件服务或原生 SDK。
class RecoveryRequests implements MSXRequest {
  final calls = <Map<String, dynamic>>[];
  bool fail = false;
  bool missingKey = false;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final args = invocation.namedArguments;
    final path = args[#path] as String;
    calls.add({
      'method': invocation.memberName,
      'path': path,
      'query': args[#queryParameters],
      'body': args[#data]
    });
    if (fail) return Future<dynamic>.error(StateError('fixture unavailable'));
    if (path.endsWith('/publicKey')) {
      return Future<dynamic>.value(missingKey
          ? null
          : {'publicKey': fixturePublicKey, 'passwdId': 'fixture-key-id'});
    }
    if (path.endsWith('/getFaCheckItem')) {
      return Future<dynamic>.value({
        'faCheckId': 'fixture-check',
        'faType': 2,
        'faItems': [
          {'validateItemType': 0, 'msgType': '102', 'priority': 1}
        ]
      });
    }
    if (path.endsWith('/checkSendCode')) return Future<dynamic>.value(true);
    if (path.endsWith('/getFaResultV2')) {
      return Future<dynamic>.value({'faResultId': 'fixture-result'});
    }
    return Future<dynamic>.value(<String, dynamic>{});
  }
}

void main() {
  test('密码找回六步 API 均使用当前 App 网关，保留参数及 RSA 加密', () async {
    final requests = RecoveryRequests();
    final repo = MSXSecurityCenterRepository(request: requests);
    final factors = await repo.getFaCheckItem(
        faBizType: '13',
        userName: 'fixture@example.com',
        puzzleValidateString: 'fixture-captcha');
    await repo.doSendCode(
        data: MSXSendCodeDTO(
            codeType: '102', msgType: 2, faCheckId: factors!.faCheckId));
    expect(
        await repo.checkSendCode(
            faCheckId: factors.faCheckId!,
            codeType: '102',
            code: '123456',
            validateItemType: 0),
        isTrue);
    final credential = await repo.getFaResultV2(
        faBizType: '13', faCheckId: factors.faCheckId!);
    await MSXLoginRepository(resetRequest: requests)
        .resetLoginPwd(faResultId: credential, loginPwd: 'FixturePwd1');
    expect(requests.calls.map((call) => call['path']).toList(), [
      '/ex/user/user/fa/getFaCheckItem',
      '/ex/user/msg/doSendCode?codeType=102',
      '/ex/user/user/fa/checkSendCode',
      '/ex/user/user/fa/getFaResultV2',
      '/ex/uaa/authorize/passwd/publicKey',
      '/ex/user/user/fa/item/resetPasswd'
    ]);
    expect(requests.calls.map((call) => call['method']).toList(),
        [#get, #post, #get, #get, #post, #put]);
    expect(requests.calls[1]['body']['codeType'], '102');
    expect(requests.calls[1]['body']['msgType'], 2);
    final body = requests.calls.last['body'];
    expect(body['faResultId'], credential);
    expect(body['passwdId'], 'fixture-key-id');
    expect(body['newLoginPwd'], isNotEmpty);
    expect(body['newLoginPwd'] == 'FixturePwd1', isFalse);
  });

  test('找回和登录实例均使用当前网关且保持业务参数独立', () async {
    final requests = RecoveryRequests();
    final recovery = MSXSecurityCenterRepository(request: requests);
    await recovery.publicKey();
    final ordinary = MSXSecurityCenterRepository(request: requests);
    await ordinary.publicKey();
    await ordinary.doSendCode(
        data: MSXSendCodeDTO(codeType: 'USER_2001', msgType: 2));
    expect(requests.calls.map((call) => call['path']).toList(), [
      '/ex/uaa/authorize/passwd/publicKey',
      '/ex/uaa/authorize/passwd/publicKey',
      '/ex/user/msg/doSendCode?codeType=USER_2001'
    ]);
  });

  test('网关失败不重试发码或切换路径，缺少公钥不提交重置', () async {
    final requests = RecoveryRequests()..fail = true;
    final repo = MSXSecurityCenterRepository(request: requests);
    await expectLater(
        repo.doSendCode(
            data: MSXSendCodeDTO(codeType: '102', faCheckId: 'fixture')),
        throwsStateError);
    expect(requests.calls.length, 1);
    requests.fail = false;
    requests.missingKey = true;
    expect(
        await MSXLoginRepository(resetRequest: requests)
            .resetLoginPwd(faResultId: 'fixture', loginPwd: 'FixturePwd1'),
        isNull);
    expect(requests.calls.length, 2);
  });
}

// 仅用于测试的 RSA 公钥，不属于真实环境。
const fixturePublicKey =
    'MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQCc+YatNcNU2p9YMmFVBCo2n5Lux/NVsCpLNNTFByG+2R8DN8OyjJxq18sG9XSImLbtvuDQtH/rfRkzMQKhLEesSFbIUE0gMUBFtY51PM3x/cvPDJacvUuJOVv98kP971+p1GzdPIUXX2S3i7RX3aoDgQXO+zmT4i69i6etCwPuqwIDAQAB';
