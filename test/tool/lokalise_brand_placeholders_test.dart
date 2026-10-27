import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late File english;
  late File chinese;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('lokalise-brand-');
    final directory = await Directory('${root.path}/lib/l10n').create(
      recursive: true,
    );
    english = File('${directory.path}/intl_en.arb');
    chinese = File('${directory.path}/intl_zh CN.arb');
    for (final file in [english, chinese]) {
      await file.writeAsString(jsonEncode({
        'brand': '{appUpperHost}|{appLowerHost}|{appCamelHost}|{appName}',
        'links': '{appHost}|{appSupportEmail}',
        'products': '{appCard}|{exPay}',
        'business': '{otcTgId}|{exChainName}|{exCoin}',
        'repeated': '{appName} / {appName}',
        'untouched': '欢迎 {username}，价格 {0}',
      }));
    }
  });

  tearDown(() => root.delete(recursive: true));

  Future<void> replace() async {
    // 仅执行真实脚本的占位符函数，以临时文件验证；不调用翻译下载或生成命令。
    final source = File('lokalise.sh').readAsStringSync();
    final start = source.indexOf('replace_placeholders() {');
    final end = source.indexOf('\n}\n', start);
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final function = source.substring(start, end + 3);
    final result = await Process.run(
      '/bin/sh',
      ['-c', '$function\nreplace_placeholders\n'],
      workingDirectory: root.path,
    );
    expect(result.exitCode, 0, reason: result.stderr.toString());
  }

  final platformSkip = Platform.isMacOS
      ? false
      : 'Requires the macOS BSD sed used by lokalise.sh';

  test('brand replacement applies to multiple languages and spaced file names',
      () async {
    await replace();
    for (final file in [english, chinese]) {
      final data = jsonDecode(file.readAsStringSync()) as Map;
      // 当前品牌规范统一展示 MSX，appCamelHost 也不再使用历史的 Msx 写法。
      expect(data['brand'], 'MSX|msx|MSX|MSX');
      expect(data['links'], 'www.msx.tech|support@msx.tech');
      expect(data['products'], 'MSXCard|MSXPay');
      expect(data['business'], 'MSX.tech|MSX Smart Chain|MSX');
      expect(data['repeated'], 'MSX / MSX');
    }
  }, skip: platformSkip);

  test('brand replacement preserves other interpolation placeholders',
      () async {
    await replace();
    final data = jsonDecode(english.readAsStringSync()) as Map;
    expect(data['untouched'], '欢迎 {username}，价格 {0}');
  }, skip: platformSkip);
}
