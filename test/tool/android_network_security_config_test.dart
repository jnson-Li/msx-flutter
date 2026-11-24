import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 读取 Android 实际使用的 XML，避免注释中的示例配置影响策略断言。
Future<Map<String, dynamic>> readNetworkPolicy(String file) async {
  final result = await Process.run('ruby', [
    '-r',
    'json',
    '-r',
    'rexml/document',
    '-e',
    r'''
document = REXML::Document.new(File.read(ARGV.fetch(0)))
root = document.root
abort 'Expected network-security-config' unless root&.name == 'network-security-config'
base = root.elements['base-config']
abort 'Expected explicit base-config' unless base
puts JSON.generate({
  cleartext: base.attributes['cleartextTrafficPermitted'],
  cleartext_exceptions: document.get_elements('//domain-config').count { |domain|
    domain.attributes['cleartextTrafficPermitted'] == 'true'
  },
  certificate_sources: document.get_elements('//certificates').map { |certificate|
    certificate.attributes['src']
  },
  debug_overrides: document.get_elements('//debug-overrides').size
})
''',
    file,
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
}

void main() {
  test('正式网络策略默认禁止 HTTP，且没有明文域名或用户 CA 例外', () async {
    final policy = await readNetworkPolicy(
      'android/app/src/main/res/xml/network_security_config.xml',
    );

    expect(policy['cleartext'], 'false');
    expect(policy['cleartext_exceptions'], 0);
    // 未显式配置 trust-anchors 时使用 Android 默认的系统 CA。
    expect(policy['certificate_sources'], everyElement('system'));
    expect(policy['debug_overrides'], 0);
  });

  test('DevTool 独立网络策略继续允许内测 HTTP 和用户安装的抓包 CA', () async {
    final policy = await readNetworkPolicy(
      'android/app/src/main/res/xml/network_security_devtool.xml',
    );

    expect(policy['cleartext'], 'true');
    expect(policy['certificate_sources'], unorderedEquals(['system', 'user']));
  });
}
