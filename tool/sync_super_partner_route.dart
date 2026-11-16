import 'dart:io';
import 'package:yaml/yaml.dart';

/// 旧整页模板不包含当前测试页布局，只按配置迁移超级合伙人的生成入口。
/// --check 仅检查生成一致性，不写入文件。
Future<void> main(List<String> args) async {
  final check = args.contains('--check');
  final yaml =
      loadYaml(await File('lib/msx_router/routes_config.yaml').readAsString())
          as YamlMap;
  final routes = yaml['routes'] as YamlMap;
  final route = routes['super_partner'] as YamlMap;
  if (routes.containsKey('referral') || route['auth_required'] != true) {
    throw StateError('超级合伙人配置必须移除旧别名并保留登录要求');
  }
  final replacements = {
    '/referral': route['path'] as String,
    "'referral'": "'super_partner'",
    'Referral': 'SuperPartner',
    '邀请返佣页面': route['description'] as String,
  };
  final paths = [
    'lib/msx_router/msx_generated_route_paths.dart',
    'lib/msx_router/msx_generated_route_navigation.dart',
    'lib/msx_router/msx_generated_route_test_page.dart',
    'App路由清单.md',
  ];
  for (final path in paths) {
    final file = File(path);
    final current = await file.readAsString();
    var updated = current;
    for (final entry in replacements.entries) {
      updated = updated.replaceAll(entry.key, entry.value);
    }
    // Markdown 中路由键使用反引号，Dart 产物使用单引号。
    updated = updated.replaceAll('`referral`', '`super_partner`');
    if (updated != current) {
      if (check) throw StateError('路由生成产物需要刷新：$path');
      await file.writeAsString(updated);
    }
  }
}
