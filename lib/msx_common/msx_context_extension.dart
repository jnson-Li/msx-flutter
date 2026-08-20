import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

extension MSXContextExtension on BuildContext {
  Lt l10n() {
    return Lt.of(this);
  }

  MSXColors cvColors() {
    return MSXAppTheme.of(this).colors;
  }

  String asset(String path, {bool noDark = false}) {
    if (MSXAppInfoManager().appInfo?.themeMode == "dark" && !noDark) {
      if (!path.contains("_dark.")) {
        return path.replaceFirst(".", "_dark.");
      }
    }
    return path;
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
