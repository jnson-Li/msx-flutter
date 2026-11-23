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

    test('uses apple-store on iOS regardless of installer value', () {
      expect(
        resolveAppChannel(isAndroid: false, isIOS: true, packagePurpose: 'store'),
        'apple-store',
      );
      expect(
        resolveAppChannel(
          isAndroid: false,
          isIOS: true,
          packagePurpose: 'store',
          installerStore: 'com.android.vending',
        ),
        'apple-store',
      );
    });

    test('build marks only iOS TestFlight as testflight', () {
      expect(
        resolveAppChannel(
          isAndroid: false,
          isIOS: true,
          packagePurpose: 'internal',
          isTestFlight: true,
        ),
        'testflight',
      );
      expect(resolveAppChannel(isAndroid: false, isTestFlight: true), 'ipa');
    });

    test('marks internal iOS Ad Hoc/FIR packages as AdHoc', () {
      expect(
        resolveAppChannel(
          isAndroid: false,
          isIOS: true,
          packagePurpose: 'internal',
          isTestFlight: false,
        ),
        'AdHoc',
      );
    });

    test('keeps ipa for iOS builds without distribution flags', () {
      expect(
        resolveAppChannel(
          isAndroid: false,
          isIOS: true,
          packagePurpose: '',
          isTestFlight: false,
        ),
        'ipa',
      );
    });
  });
}
