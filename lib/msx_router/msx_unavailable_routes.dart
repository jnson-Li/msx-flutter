import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_router/msx_retired_web3_routes.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

/// 统一判断保留的旧链接和被渠道隐藏的业务页面。
class MSXUnavailableRoutes {
  /// 被拦截时返回的 App 首页。
  static const home = '/';

  static const _retiredPaths = {
    '/jucard',
    '/otc/chat',
    '/p2p-trading/detail',
    '/quick-buy/p2p-trading',
    '/quick-buy/third-party-payment',
    '/quick-buy/order',
    '/third-pay-order',
    '/strategy-trading/grid/futures',
    '/invitation/partner_console/register_preview',
  };

  static bool blocks(String? location) {
    final normalized = MSXRouteScheme.normalizeLegacyUri(location);
    if (normalized == null) return false;
    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        ((uri.hasScheme || uri.hasAuthority) &&
            !MSXRouteScheme.isInternalUri(uri))) {
      return false;
    }
    try {
      return _blocksUri(uri);
    } on FormatException {
      // 保留各入口现有的无效 URI 处理。
      return false;
    }
  }

  static bool _blocksUri(Uri uri) {
    final path =
        '/${uri.pathSegments.where((segment) => segment.isNotEmpty).join('/')}'
            .toLowerCase();
    if (_retiredPaths.contains(path) ||
        path.startsWith('/p2p/') ||
        path.startsWith('/jucard/') ||
        MSXWeb3WalletsRouters.retiredPaths.any(
          (retiredPath) => retiredPath.toLowerCase() == path,
        )) {
      return true;
    }
    return false;
  }

  static bool goHomeIfBlocked(BuildContext context, String? location) {
    if (!blocks(location)) return false;
    context.go(home);
    selectHomeTab();
    return true;
  }

  static void selectHomeTab() {
    // 等首页挂载后再切换 Tab；根路由可能已经显示在资产或交易 Tab。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      eventBus.fire(MSXHomeTabSelectEvent(), sticky: true);
    });
  }
}
