import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';

void main() {
  setUp(() {
    MSXAssetCache.reset();
  });

  tearDown(() {
    MSXAssetCache.reset();
  });

  group('MSXAssetCache 降级与深浅色路径匹配测试', () {
    test('未加载清单或缓存为空时，深色模式安全降级返回原路径', () {
      const path = 'assets/msxImage/msx_2fa_img_fido_auth.svg';
      final result = MSXAssetCache.getThemedAssetPath(
        path,
        isDark: true,
        noDark: false,
      );
      // 没有任何 dark 资产被命中，安全回退到原路径
      expect(result, equals(path));
    });

    test('浅色模式下，即使存在 _dark 资源也始终返回原始路径', () {
      MSXAssetCache.setMockAssets([
        'assets/msxImage/demo.svg',
        'assets/msxImage/demo_dark.svg',
      ]);

      final result = MSXAssetCache.getThemedAssetPath(
        'assets/msxImage/demo.svg',
        isDark: false,
        noDark: false,
      );
      expect(result, equals('assets/msxImage/demo.svg'));
    });

    test('深色模式下，当存在对应 _dark 资源时，优先使用 _dark 资源', () {
      MSXAssetCache.setMockAssets([
        'assets/msxImage/msx_security_passkeys_ico.svg',
        'assets/msxImage/msx_security_passkeys_ico_dark.svg',
      ]);

      final result = MSXAssetCache.getThemedAssetPath(
        'assets/msxImage/msx_security_passkeys_ico.svg',
        isDark: true,
        noDark: false,
      );
      expect(
        result,
        equals('assets/msxImage/msx_security_passkeys_ico_dark.svg'),
      );
    });

    test('深色模式下，当不存在对应 _dark 资源时，自动优雅降级使用与 light 相同的资源', () {
      // 模拟清单中只有 light 版本的 svg
      MSXAssetCache.setMockAssets([
        'assets/msxImage/msx_only_light_icon.svg',
      ]);

      final result = MSXAssetCache.getThemedAssetPath(
        'assets/msxImage/msx_only_light_icon.svg',
        isDark: true,
        noDark: false,
      );
      // 验证：因为没有 msx_only_light_icon_dark.svg，所以返回 light 资源本身
      expect(result, equals('assets/msxImage/msx_only_light_icon.svg'));
    });

    test('深色模式下，若 noDark 为 true，强制使用 light 原始资源', () {
      MSXAssetCache.setMockAssets([
        'assets/msxImage/icon_sample.svg',
        'assets/msxImage/icon_sample_dark.svg',
      ]);

      final result = MSXAssetCache.getThemedAssetPath(
        'assets/msxImage/icon_sample.svg',
        isDark: true,
        noDark: true,
      );
      expect(result, equals('assets/msxImage/icon_sample.svg'));
    });

    test('如果资源路径本身已带 _dark.，直接返回原路径', () {
      MSXAssetCache.setMockAssets([
        'assets/msxImage/custom_dark.svg',
      ]);

      final result = MSXAssetCache.getThemedAssetPath(
        'assets/msxImage/custom_dark.svg',
        isDark: true,
        noDark: false,
      );
      expect(result, equals('assets/msxImage/custom_dark.svg'));
    });

    test('文件名包含多个点（如 icon.v2.png）时，正确在扩展名前拼接 _dark', () {
      MSXAssetCache.setMockAssets([
        'assets/images/icon.v2.png',
        'assets/images/icon.v2_dark.png',
      ]);

      final result = MSXAssetCache.getThemedAssetPath(
        'assets/images/icon.v2.png',
        isDark: true,
        noDark: false,
      );
      expect(result, equals('assets/images/icon.v2_dark.png'));
    });

    test('路径没有扩展名时安全处理并返回原路径', () {
      final result = MSXAssetCache.getThemedAssetPath(
        'assets/images/no_extension',
        isDark: true,
        noDark: false,
      );
      expect(result, equals('assets/images/no_extension'));
    });

    test('hasAsset 能准确同步判断资源存在性', () {
      MSXAssetCache.setMockAssets([
        'assets/icons/a.svg',
        'assets/icons/b.svg',
      ]);

      expect(MSXAssetCache.hasAsset('assets/icons/a.svg'), isTrue);
      expect(MSXAssetCache.hasAsset('assets/icons/b.svg'), isTrue);
      expect(MSXAssetCache.hasAsset('assets/icons/c.svg'), isFalse);
    });
  });
}
