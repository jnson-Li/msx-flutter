import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_intercom_auth_diagnostics.dart';

String jwt(Map<String, dynamic> claims) =>
    'mock.${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '')}.mock';
void main() {
  test(
      'Bearer prefix and whitespace are removed without altering raw credentials',
      () {
    expect(
        MSXIntercomAuthDiagnostics.normalize(' Bearer mock.payload.signature '),
        'mock.payload.signature');
    expect(MSXIntercomAuthDiagnostics.normalize(' mock-hash '), 'mock-hash');
  });
  test(
      'JWT diagnosis distinguishes identity mismatch and expiry without exposing claims',
      () {
    final now = DateTime.utc(2026, 1, 1);
    final result = MSXIntercomAuthDiagnostics.inspect(
        jwt({'user_id': 'mock-user', 'exp': 1, 'email': 'mock@example.test'}),
        'another-user',
        now: now);
    expect(result, contains('id_matches=false'));
    expect(result, contains('expired=true'));
    expect(result, isNot(contains('mock-user')));
    expect(result, isNot(contains('mock@example.test')));
  });
  test(
      'valid identity, missing claims and malformed payload are diagnosed safely',
      () {
    expect(
        MSXIntercomAuthDiagnostics.inspect(
            jwt({'user_id': 123, 'exp': 9999999999}), '123'),
        contains('id_matches=true'));
    expect(MSXIntercomAuthDiagnostics.inspect(jwt({}), '123'),
        contains('id_present=false'));
    expect(MSXIntercomAuthDiagnostics.inspect('mock.invalid.mock', '123'),
        'credential=jwt payload=invalid');
    expect(MSXIntercomAuthDiagnostics.inspect('mock-hash', '123'),
        'credential=hmac');
  });
  test(
      'profile diagnostics reveal empty or unsigned names without personal data',
      () {
    // JWT 与客户端名称仅输出布尔比较，凭据、姓名和其他身份字段不得进入日志。
    for (final signedName in [
      null,
      '',
      ' ',
      'private-test-name',
      'another-name',
      123
    ]) {
      final token = jwt({'name': signedName, 'email': 'private@example.test'});
      final result =
          MSXIntercomAuthDiagnostics.inspectProfile(token, 'private-test-name');
      final present = signedName is String && signedName.trim().isNotEmpty;
      expect(result, contains('name_present=true'));
      expect(result, contains('jwt_name_present=$present'));
      expect(result,
          contains('jwt_name_matches=${signedName == 'private-test-name'}'));
      expect(result, isNot(contains('private-test-name')));
      expect(result, isNot(contains('private@example.test')));
      expect(result, isNot(contains(token)));
    }
    expect(MSXIntercomAuthDiagnostics.inspectProfile(null, ' '),
        'name_present=false jwt_name_present=false');
    expect(MSXIntercomAuthDiagnostics.inspectProfile('mock-hash', null),
        'name_present=false jwt_name_present=false');
    expect(
        MSXIntercomAuthDiagnostics.inspectProfile('mock.invalid.mock', 'Test'),
        'name_present=true jwt_payload_invalid=true');
  });

  test('native error descriptions are reduced to a safe category', () {
    expect(MSXIntercomAuthDiagnostics.reason('JWT identity mismatch mock-user'),
        'identity_mismatch');
    expect(MSXIntercomAuthDiagnostics.reason('JWT expired mock-payload'),
        'credential_expired');
    expect(MSXIntercomAuthDiagnostics.reason('invalid signature mock-key'),
        'signature_or_secret');
    expect(MSXIntercomAuthDiagnostics.reason('invalid app id mock-id'),
        'workspace_configuration');
    expect(
        MSXIntercomAuthDiagnostics.reason('unknown mock-user'), 'sdk_rejected');
  });
}
