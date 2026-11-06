import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';
import 'package:msx/msx_router/msx_route_config_manager.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

void main() {
  test('configured route examples use the supported scheme and matching path',
      () {
    final config = loadYaml(
        File('lib/msx_router/routes_config.yaml').readAsStringSync()) as YamlMap;
    final routes = config['routes'] as YamlMap;
    expect(routes, isNotEmpty);
    for (final entry in routes.entries) {
      final route = entry.value as YamlMap;
      final uri = Uri.parse(route['url_example'] as String);
      expect(MSXRouteScheme.isInternalUri(uri), isTrue,
          reason: '${entry.key} example must be accepted by the app');
      expect(uri.path, route['path'],
          reason: '${entry.key} example must target its configured path');
    }
  });

  test('generated internal URLs use the MSX Pro scheme and app authority', () {
    final route = MSXRouteDefinition(
      key: 'spot_trade',
      path: '/trade/spot',
      parameters: {},
      urlExample: '',
      module: 'trade',
      description: 'Spot trade',
      addedTime: '',
      version: '',
    );

    expect(route.generateUrl(), 'msxpro://app.com/trade/spot');
  });

  test('internal URI validation accepts the canonical scheme and host',
      () {
    expect(
      MSXRouteScheme.isInternalUri(
          Uri.parse('msxpro://app.com/security-center')),
      isTrue,
    );
    expect(
      MSXRouteScheme.isInternalUri(
          Uri.parse('msxpro://invalid.com/notifications')),
      isFalse,
    );
    expect(
      MSXRouteScheme.isInternalUri(
          Uri.parse('https://app.com/security-center')),
      isFalse,
    );
  });
}
