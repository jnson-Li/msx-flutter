import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_router/msx_route_config_manager.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

void main() {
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
