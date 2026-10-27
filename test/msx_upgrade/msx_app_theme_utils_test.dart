import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';

void main() {
  group('MSXAppThemeUtils.normalizeThemeMode', () {
    test('keeps supported theme preferences', () {
      expect(
        MSXAppThemeUtils.normalizeThemeMode(MSXAppThemeUtils.light),
        MSXAppThemeUtils.light,
      );
      expect(
        MSXAppThemeUtils.normalizeThemeMode(MSXAppThemeUtils.dark),
        MSXAppThemeUtils.dark,
      );
      expect(
        MSXAppThemeUtils.normalizeThemeMode(MSXAppThemeUtils.system),
        MSXAppThemeUtils.system,
      );
    });

    test('falls back to light for missing or unsupported preferences', () {
      expect(
        MSXAppThemeUtils.normalizeThemeMode(null),
        MSXAppThemeUtils.light,
      );
      expect(
        MSXAppThemeUtils.normalizeThemeMode('unsupported'),
        MSXAppThemeUtils.light,
      );
    });
  });

  group('MSXAppThemeUtils.resolveThemeMode', () {
    test('keeps an explicitly selected light or dark theme', () {
      expect(
        MSXAppThemeUtils.resolveThemeMode(
          MSXAppThemeUtils.light,
          platformBrightness: Brightness.dark,
        ),
        MSXAppThemeUtils.light,
      );
      expect(
        MSXAppThemeUtils.resolveThemeMode(
          MSXAppThemeUtils.dark,
          platformBrightness: Brightness.light,
        ),
        MSXAppThemeUtils.dark,
      );
    });

    test('resolves system preference from the current platform brightness', () {
      expect(
        MSXAppThemeUtils.resolveThemeMode(
          MSXAppThemeUtils.system,
          platformBrightness: Brightness.light,
        ),
        MSXAppThemeUtils.light,
      );
      expect(
        MSXAppThemeUtils.resolveThemeMode(
          MSXAppThemeUtils.system,
          platformBrightness: Brightness.dark,
        ),
        MSXAppThemeUtils.dark,
      );
    });

    test('uses light for an unsupported preference', () {
      expect(
        MSXAppThemeUtils.resolveThemeMode(
          'unsupported',
          platformBrightness: Brightness.dark,
        ),
        MSXAppThemeUtils.light,
      );
    });
  });
}
