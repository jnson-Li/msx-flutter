import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';

void main() {
  test('iOS biometric prompt becoming inactive does not reset auth state', () {
    expect(
      MSXLocalAuthLifecyclePolicy.shouldResetAuthentication(
          AppLifecycleState.inactive),
      isFalse,
    );
  });

  test('leaving app resets auth state so next resume can reauthenticate', () {
    expect(
      MSXLocalAuthLifecyclePolicy.shouldResetAuthentication(
          AppLifecycleState.paused),
      isTrue,
    );
    expect(
      MSXLocalAuthLifecyclePolicy.shouldResetAuthentication(
          AppLifecycleState.hidden),
      isTrue,
    );
  });

  test('iOS simulator without biometrics skips startup lock', () {
    expect(
      MSXLocalAuthStartupPolicy.shouldSkipSimulatorLock(
        isPhysicalDevice: false,
        hasBiometrics: false,
      ),
      isTrue,
    );
  });

  test('simulator with biometrics keeps authentication enabled', () {
    expect(
      MSXLocalAuthStartupPolicy.shouldSkipSimulatorLock(
        isPhysicalDevice: false,
        hasBiometrics: true,
      ),
      isFalse,
    );
  });

  test('physical device keeps authentication even without biometrics', () {
    expect(
      MSXLocalAuthStartupPolicy.shouldSkipSimulatorLock(
        isPhysicalDevice: true,
        hasBiometrics: false,
      ),
      isFalse,
    );
  });
}
