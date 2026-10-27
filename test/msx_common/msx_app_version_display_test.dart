import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_app_version_display.dart';

void main() {
  group('about page version formatting', () {
    test('formats logo version with local sequence and native build number',
        () {
      expect(
        formatAboutLogoVersion('1.10.0', '10001', '261013183900'),
        '1.10.0.10001(261013183900)',
      );
    });

    test('omits local sequence when no local sequence is embedded', () {
      expect(
        formatAboutLogoVersion('1.10.0', '', '261013183900'),
        '1.10.0(261013183900)',
      );
    });

    test('keeps the check-update version at three segments', () {
      expect(formatMarketingVersion(' V1.10.0 '), 'V1.10.0');
    });
  });
}
