import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 直接调用 Fastfile 的版本解析方法，确认 Store 默认版本和显式覆盖规则。
  const harness = r'''
require 'json'
def desc(*); end
def lane(*); end
alias private_lane lane
load ARGV[0]
Object.send(:remove_const, :PROJECT_ROOT)
Object.const_set(:PROJECT_ROOT, ARGV[1])
module UI
  def self.user_error!(message); raise message; end
end
begin
  value = resolve_ios_build_name(explicit: ARGV[2] == '-' ? nil : ARGV[2])
  puts JSON.generate(value: value)
rescue => error
  puts JSON.generate(error: error.message)
end
''';

  Future<Map<String, dynamic>> resolveName({
    required String version,
    String? explicit,
  }) async {
    final directory = Directory.systemTemp.createTempSync('ios-store-version-');
    addTearDown(() => directory.deleteSync(recursive: true));
    File('${directory.path}/pubspec.yaml').writeAsStringSync(version);
    final result = await Process.run('ruby', [
      '-e',
      harness,
      File('fastlane/Fastfile').absolute.path,
      directory.path,
      explicit ?? '-',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
  }

  test('defaults to pubspec version without build metadata', () async {
    final result = await resolveName(version: 'version: 2.7.3+91\n');
    expect(result, {'value': '2.7.3'});
  });

  test('uses explicit build_name when provided', () async {
    final result = await resolveName(
      version: 'version: 2.7.3+91\n',
      explicit: '3.4.5',
    );
    expect(result, {'value': '3.4.5'});
  });

  test('rejects pubspec without a version', () async {
    final result = await resolveName(version: 'name: fixture\n');
    expect(result['error'], contains('缺少有效的 version 字段'));
  });
}
