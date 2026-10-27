import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

void main() {
  group('resolveDevOpenConfig', () {
    test(
        'forces devOpen to true when enableDevToolFromDefine is true even if cached as false',
        () {
      expect(
        resolveDevOpenConfig(
          enableDevToolFromDefine: true,
          cachedDevOpen: false,
        ),
        isTrue,
      );
    });

    test('returns true when enableDevToolFromDefine is true and cached as true',
        () {
      expect(
        resolveDevOpenConfig(
          enableDevToolFromDefine: true,
          cachedDevOpen: true,
        ),
        isTrue,
      );
    });

    test('returns true when enableDevToolFromDefine is true and cached is null',
        () {
      expect(
        resolveDevOpenConfig(
          enableDevToolFromDefine: true,
          cachedDevOpen: null,
        ),
        isTrue,
      );
    });

    test('respects cached false when enableDevToolFromDefine is false', () {
      expect(
        resolveDevOpenConfig(
          enableDevToolFromDefine: false,
          cachedDevOpen: false,
        ),
        isFalse,
      );
    });

    test(
        'defaults to true when enableDevToolFromDefine is false and cached is null',
        () {
      expect(
        resolveDevOpenConfig(
          enableDevToolFromDefine: false,
          cachedDevOpen: null,
        ),
        isTrue,
      );
    });
  });

  group('resolveJcEnv', () {
    test('keeps DevTool environment for the same installed package', () {
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'test',
          packageBuildChanged: false,
        ),
        MSXEnv.test,
      );
    });

    test('uses the new package environment after an app update', () {
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'test',
          packageBuildChanged: true,
        ),
        MSXEnv.pre,
      );
    });

    test('Debug explicit environment takes precedence over saved environment',
        () {
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'develop',
          packageBuildChanged: true,
          debugEnv: 'test',
          isDebug: true,
        ),
        MSXEnv.test,
      );
    });

    test('store package is fixed to production regardless of saved environment',
        () {
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'test',
          packageBuildChanged: true,
          debugEnv: 'develop',
          isDebug: true,
          isStorePackage: true,
        ),
        MSXEnv.prd,
      );
    });

    test('uses build environment when no valid environment was saved', () {
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: null,
          packageBuildChanged: false,
        ),
        MSXEnv.pre,
      );
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'unknown',
          packageBuildChanged: false,
        ),
        MSXEnv.pre,
      );
    });

    test('restores each valid saved environment', () {
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'develop',
          packageBuildChanged: false,
        ),
        MSXEnv.develop,
      );
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.pre,
          cachedEnv: 'test',
          packageBuildChanged: false,
        ),
        MSXEnv.test,
      );
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.test,
          cachedEnv: 'pre',
          packageBuildChanged: false,
        ),
        MSXEnv.pre,
      );
      expect(
        resolveJcEnv(
          buildEnv: MSXEnv.test,
          cachedEnv: 'prd',
          packageBuildChanged: false,
        ),
        MSXEnv.prd,
      );
    });
  });
}
