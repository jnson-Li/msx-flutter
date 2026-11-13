import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_app_version_display.dart';

void main() {
  group('about page version formatting', () {
    test('formats logo and check-update version with marketing format', () {
      expect(formatMarketingVersion('1.10.0'), 'V1.10.0');
    });

    test('trims spaces and normalizes a lowercase v prefix', () {
      expect(formatMarketingVersion(' v1.10.0 '), 'V1.10.0');
    });

    test('returns empty when version name is blank', () {
      expect(formatMarketingVersion('   '), '');
    });
  });
}
