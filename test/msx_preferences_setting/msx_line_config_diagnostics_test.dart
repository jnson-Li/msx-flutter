import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_config_diagnostics.dart';

class ClientException implements Exception {
  const ClientException(this.message);

  final String message;

  @override
  String toString() => 'ClientException: $message';
}

void main() {
  group('线路配置网络诊断', () {
    test('响应正文限制长度并隐藏敏感字段', () {
      final preview = MSXLineConfigDiagnostics.responseBodyPreview(
        '{"lineswitch":[],"apiKey":"private-value","password":"secret"}',
      );

      expect(preview, contains('"lineswitch":[]'));
      expect(preview, contains('[REDACTED]'));
      expect(preview, isNot(contains('private-value')));
      expect(preview, isNot(contains('"secret"')));

      final longPreview = MSXLineConfigDiagnostics.responseBodyPreview(
        '{"message":"${'x' * 3000}"}',
      );
      expect(longPreview!.length, lessThan(2200));
      expect(longPreview, endsWith('[truncated]'));
    });

    test('区分 DNS 解析失败并保留系统错误码', () {
      final fields = MSXLineConfigDiagnostics.errorFields(
        const SocketException(
          'Failed host lookup: pre.msxzcun.click',
          osError: OSError('nodename nor servname provided', 8),
        ),
      );

      expect(fields['failure_category'], 'dns_resolution');
      expect(fields['error_type'], 'SocketException');
      expect(fields['os_error_code'], 8);
    });

    test('识别 package:http 包装后的 DNS 解析错误', () {
      final fields = MSXLineConfigDiagnostics.errorFields(
        const ClientException(
          'SocketException: Failed host lookup: pre.msxzcun.click',
        ),
      );

      expect(fields['failure_category'], 'dns_resolution');
      expect(fields['error_type'], 'ClientException');
    });

    test('区分 TLS 证书错误且不记录证书内容', () {
      final fields = MSXLineConfigDiagnostics.errorFields(
        const HandshakeException(
          'CERTIFICATE_VERIFY_FAILED: certificate has expired',
        ),
      );

      expect(fields['failure_category'], 'tls_certificate');
      expect(fields['error_type'], 'HandshakeException');
      expect(fields.values.join(' '), isNot(contains('BEGIN CERTIFICATE')));

      final certificateFields = MSXLineConfigDiagnostics.errorFields(
        const CertificateException('certificate verify failed'),
      );
      expect(certificateFields['failure_category'], 'tls_certificate');
      expect(certificateFields['error_type'], 'CertificateException');
    });
  });
}
