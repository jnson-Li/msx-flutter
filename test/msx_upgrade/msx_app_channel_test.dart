import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  group('resolveAppChannel', () {
    test('identifies Google Play from the installer package', () {
      expect(
        resolveAppChannel(
          isAndroid: true,
          installerStore: 'com.android.vending',
        ),
        'google-play',
      );
    });

    test('uses exApk when Android installer is absent or not Google Play', () {
      expect(resolveAppChannel(isAndroid: true), 'exApk');
      expect(
        resolveAppChannel(isAndroid: true, installerStore: 'com.example.store'),
        'exApk',
      );
    });

    test('uses ipa on iOS regardless of installer value', () {
      expect(
        resolveAppChannel(
            isAndroid: false, installerStore: 'com.android.vending'),
        'ipa',
      );
    });
  });
}
