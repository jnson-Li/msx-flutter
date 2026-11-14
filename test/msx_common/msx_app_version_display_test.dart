import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_app_version_display.dart';

void main() {
  group('about page version formatting', () {
    test('logo includes fourth sequence and native build', () {
      expect(formatAboutLogoVersion('1.10.1', '16894', '1794571680'),
          '1.10.1.16894(1794571680)');
      expect(formatAboutLogoVersion(' v1.10.1 ', ' 16894 ', ' 123 '),
          '1.10.1.16894(123)');
    });
    test('missing fields do not invent a sequence or build', () {
      expect(formatAboutLogoVersion('1.10.1', '', '123'), '1.10.1(123)');
      expect(formatAboutLogoVersion('1.10.1', '16894', ''), '1.10.1.16894');
      expect(formatAboutLogoVersion('1.10.1', ' ', ' '), '1.10.1');
      expect(formatAboutLogoVersion(' ', '16894', '123'), '');
    });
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
