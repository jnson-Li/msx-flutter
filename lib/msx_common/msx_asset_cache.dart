import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 资源清单缓存与深色模式资源降级工具
///
/// 负责在应用启动时解析并缓存 Flutter AssetManifest 清单，
/// 支持同步检索资源是否存在，以实现深色模式下的自动降级：
/// 当某个资源没有专属的 `_dark` 文件时，自动降级使用与浅色（light）模式相同的资源，
/// 防止出现 `Unable to load asset` 异常或红屏。
class MSXAssetCache {
  static Set<String>? _assetPaths;
  static bool _isLoading = false;

  /// 初始化资源清单（通常在 main() 中启动时调用）
  static Future<void> init([AssetBundle? bundle]) async {
    if (_assetPaths != null || _isLoading) return;
    _isLoading = true;
    try {
      final manifest =
          await AssetManifest.loadFromAssetBundle(bundle ?? rootBundle);
      _assetPaths = manifest.listAssets().toSet();
    } catch (e) {
      debugPrint('MSXAssetCache init failed: $e');
      _assetPaths = <String>{};
    } finally {
      _isLoading = false;
    }
  }

  /// 检查指定资源路径是否存在于应用包内
  static bool hasAsset(String path) {
    if (_assetPaths == null) {
      return false;
    }
    return _assetPaths!.contains(path);
  }

  /// 获取主题适配后的资源路径
  ///
  /// - 当为浅色模式（isDark == false）或显式指定不需要深色资源（noDark == true）时，直接返回原路径；
  /// - 当为深色模式且未禁止时：
  ///   1. 若路径已包含 `_dark.`，说明已是深色资源，直接返回；
  ///   2. 将路径后缀扩展名前加上 `_dark`，例如 `icon.svg` -> `icon_dark.svg`；
  ///   3. 若包内存在该 `_dark` 资源，则返回 `darkPath`；
  ///   4. 若包内不存在该 `_dark` 资源，则自动优雅降级，返回原 light 资源路径。
  static String getThemedAssetPath(
    String path, {
    bool isDark = false,
    bool noDark = false,
  }) {
    if (!isDark || noDark) {
      return path;
    }
    if (path.contains('_dark.')) {
      return path;
    }
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex == -1) {
      return path;
    }
    final darkPath =
        '${path.substring(0, dotIndex)}_dark${path.substring(dotIndex)}';
    if (hasAsset(darkPath)) {
      return darkPath;
    }
    // 不存在专属 _dark 资源时，直接回退使用与 light 相同的原路径
    return path;
  }

  /// 供单测或自定义场景模拟注入资源清单
  @visibleForTesting
  static void setMockAssets(Iterable<String>? assets) {
    _assetPaths = assets?.toSet();
  }

  /// 供单测重置缓存状态
  @visibleForTesting
  static void reset() {
    _assetPaths = null;
    _isLoading = false;
  }
}
