import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';

extension MSXContextExtension on BuildContext {
  Lt l10n() {
    return Lt.of(this);
  }

  MSXColors cvColors() {
    return MSXAppTheme.of(this).colors;
  }

  /// 获取主题适配后的资源路径
  ///
  /// 深色模式下若存在对应的专属 `_dark` 资源则返回 `_dark` 资源；
  /// 若包内不存在专属 `_dark` 资源，则优雅降级返回原 light 资源，避免资源缺失异常。
  String asset(String path, {bool noDark = false}) {
    final isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return MSXAssetCache.getThemedAssetPath(
      path,
      isDark: isDark,
      noDark: noDark,
    );
  }

  String assetNoDark(
    String path,
  ) {
    return asset(path, noDark: true);
  }

  void popHybrid<T extends Object?>([T? result]) {
    if (Navigator.of(this).canPop()) {
      return pop(result);
    }
  }

  /// pop 直到 location
  void popUntil(String location) {
    GoRouter.of(this).popUntil(location);
  }

  bool canPoPLocation(String location) {
    return GoRouter.of(this).canPoPLocation(location);
  }

  /// pop 到最底层路由
  void popToRoot() {
    while (canPop()) {
      pop();
    }
  }

  /// 获取当前页面的路由名称
  String? getCurrentRoute() {
    var route = ModalRoute.of(this);
    return route?.settings.name;
  }


  bool isRTL() {
    bool isRtl = Directionality.of(this) == TextDirection.rtl;
    return isRtl;
  }
}

extension MSXGoRouterEx on GoRouter {
  void popUntil(String location) {
    while (canPop() &&
        (routerDelegate.currentConfiguration.matches.last.route as GoRoute)
                .path !=
            location) {
      pop();
    }
  }

  bool canPoPLocation(String location) {
    for (var router in routerDelegate.currentConfiguration.matches) {
      GoRoute go = router.route as GoRoute;
      if (go.path == location) {
        return true;
      }
    }
    return false;
  }
}
