import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final project = Directory.current.path;
  final dart =
      File('.fvm/flutter_sdk/bin/cache/dart-sdk/bin/dart').absolute.path;
  final script = '$project/tool/sync_super_partner_route.dart';
  final packages = '$project/.dart_tool/package_config.json';
  late Directory fixture;
  const outputs = [
    'lib/msx_router/msx_generated_route_paths.dart',
    'lib/msx_router/msx_generated_route_navigation.dart',
    'lib/msx_router/msx_generated_route_test_page.dart',
    'App路由清单.md',
  ];

  // 在临时目录运行真实生成器，覆盖迁移、只读校验和幂等，不修改仓库生成产物。
  setUp(() async {
    fixture = await Directory.systemTemp.createTemp('msx-partner-route-');
    await Directory('${fixture.path}/lib/msx_router').create(recursive: true);
    await File('$project/lib/msx_router/routes_config.yaml')
        .copy('${fixture.path}/lib/msx_router/routes_config.yaml');
    for (final path in outputs) {
      await File('${fixture.path}/$path').writeAsString(
        "Referral /referral 'referral' `referral` 邀请返佣页面\nkeep other routes\n",
      );
    }
  });
  tearDown(() => fixture.delete(recursive: true));

  Future<ProcessResult> generate({bool check = false}) => Process.run(
        dart,
        ['--packages=$packages', script, if (check) '--check'],
        workingDirectory: fixture.path,
      );

  test('过期产物只读校验失败但不修改文件，生成后名称和路径同步且保留无关内容', () async {
    final before =
        await File('${fixture.path}/${outputs.first}').readAsString();
    expect((await generate(check: true)).exitCode, isNot(0));
    expect(
        await File('${fixture.path}/${outputs.first}').readAsString(), before);
    final result = await generate();
    expect(result.exitCode, 0, reason: result.stderr.toString());
    for (final path in outputs) {
      final content = await File('${fixture.path}/$path').readAsString();
      expect(content, contains('SuperPartner'));
      expect(content, contains('/super-partner'));
      expect(content, contains("'super_partner'"));
      expect(content, contains('`super_partner`'));
      expect(content, contains('超级合伙人页面'));
      expect(content, contains('keep other routes'));
      expect(content, isNot(contains('referral')));
    }
    expect((await generate(check: true)).exitCode, 0);
    final migrated =
        await File('${fixture.path}/${outputs.first}').readAsString();
    expect((await generate()).exitCode, 0);
    expect(await File('${fixture.path}/${outputs.first}').readAsString(),
        migrated);
  });

  test('配置仍包含旧别名或缺少登录要求时拒绝生成', () async {
    final config = File('${fixture.path}/lib/msx_router/routes_config.yaml');
    final valid = await config.readAsString();
    await config
        .writeAsString(valid.replaceFirst('  super_partner:', '  referral:'));
    expect((await generate()).exitCode, isNot(0));
    await config.writeAsString(valid.replaceFirst(
      'description: "超级合伙人页面"\n    auth_required: true',
      'description: "超级合伙人页面"\n    auth_required: false',
    ));
    expect((await generate()).exitCode, isNot(0));
  });
}
