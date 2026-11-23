import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart';

void main() {
  test('仅保留现行路由测试页时仍可同步 QA HTTPS 示例', () async {
    final project = Directory.current.path;
    final dart =
        File('.fvm/flutter_sdk/bin/cache/dart-sdk/bin/dart').absolute.path;
    final directory =
        await Directory.systemTemp.createTemp('msx-route-examples-');
    addTearDown(() => directory.delete(recursive: true));

    final page = File(
      '${directory.path}/lib/msx_router/msx_generated_route_test_page.dart',
    );
    await page.create(recursive: true);
    const targetPath = '/zh-CN/accounts/equity/open-account';
    const untouchedUrl = 'https://old.example.test/other';
    await page.writeAsString(
      "const examples = ['https://old.example.test$targetPath', '$untouchedUrl'];\n",
    );

    final result = await Process.run(
      dart,
      [
        '--packages=$project/.dart_tool/package_config.json',
        '$project/lib/msx_router/msx_route_generator_script.dart',
        'test-examples',
      ],
      workingDirectory: directory.path,
    );

    expect(result.exitCode, 0, reason: result.stderr.toString());
    final qaWebOrigin = MSXLineSwitchEnv.test.defalutLineList.first.webBaseUrl;
    expect(
      await page.readAsString(),
      "const examples = ['$qaWebOrigin$targetPath', '$untouchedUrl'];\n",
    );
  });
}
