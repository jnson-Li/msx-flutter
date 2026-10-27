import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_vm_service_bridge.dart';

void main() {
  test('starts only for Xcode iOS debug launches', () {
    expect(
      MSXVMServiceBridge.shouldStart(
        isDebug: true,
        platform: TargetPlatform.iOS,
        launchedFromXcode: true,
      ),
      isTrue,
    );
    expect(
      MSXVMServiceBridge.shouldStart(
        isDebug: true,
        platform: TargetPlatform.iOS,
        launchedFromXcode: false,
      ),
      isFalse,
    );
  });

  test('does not start outside iOS debug mode', () {
    expect(
      MSXVMServiceBridge.shouldStart(
        isDebug: false,
        platform: TargetPlatform.iOS,
        launchedFromXcode: true,
      ),
      isFalse,
    );
    expect(
      MSXVMServiceBridge.shouldStart(
        isDebug: true,
        platform: TargetPlatform.android,
        launchedFromXcode: true,
      ),
      isFalse,
    );
  });
}
