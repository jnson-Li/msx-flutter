import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_router/msx_retired_web3_routes.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

/// 统一判断保留的旧链接和被渠道隐藏的业务页面。
class MSXUnavailableRoutes {
  /// 被拦截时返回的 App 首页。
  static const home = '/';

  static const _retiredPaths = {
    '/ju_pay_home',
    '/scanpayorder',
    '/jucard',
    '/otc/chat',
    '/p2p-trading/detail',
    '/quick-buy/p2p-trading',
    '/quick-buy/third-party-payment',
    '/quick-buy/order',
    '/third-pay-order',
    '/red-packet-main', // 红包首页
    '/red-packet-succeed', // 发红包成功与分享页
    '/red-packet-history', // 红包记录
    '/red-packet-history-detail', // 红包记录详情
    '/finance/launchpool', // 旧质押挖矿入口
  };

  static const _wealthPaths = {
    '/saving', // 理财总览的旧链接
    '/finance/overview', // 理财总览入口
    '/finance/overview_new', // 新版理财总览
    '/finance/finance_product_home', // 理财产品首页
    '/finance/faq', // 理财常见问题
    '/finance/savings', // 理财宝产品页
    '/finance/savings_purchase', // 理财宝申购页
    '/finance/hashrate', // 云算力产品列表
    '/finance/hashrate-detail', // 云算力产品详情与申购
    '/finance/hashrate-smh', // SMH 云算力落地页
    '/finance/hashrate-kas', // KAS 云算力落地页
    '/finance/shark_fin', // 鲨鱼鳍产品列表
    '/finance/shark_fin_detail', // 鲨鱼鳍详情与申购
    '/finance/staking-detail', // 质押挖矿与新币挖矿详情
    '/finance/recommend-list', // 理财产品推荐列表
    '/finance/order-list', // 理财订单列表
    '/finance/position-details', // 理财持仓详情
    '/finance/record', // 资金记录的旧理财链接，默认显示充值记录
    '/wallets/finance/search', // 理财资产搜索
    '/wallets/finance/funding-records', // 资金记录入口，默认显示理财记录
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
        path.startsWith('/ju_pay_home/') ||
        path.startsWith('/jucard/') ||
        MSXWeb3WalletsRouters.retiredPaths.any(
          (retiredPath) => retiredPath.toLowerCase() == path,
        )) {
      return true;
    }
    if (path == '/transfer' ||
        path == '/transfer_main' ||
        path == '/transfer_currency' ||
        path == '/transfer_market') {
      final params = uri.queryParameters;
      if ([
        params['from'],
        params['to'],
        params['fromAccount'],
        params['toAccount'],
      ].contains('JU_PAY')) {
        return true;
      }
    }
    final config = Global.channelConfigModel?.appConfig;
    // /futures/copy-trade-main 是合约跟单首页。
    // /futures/copy-trade/leader 是带单员主页，默认合约，支持指定现货。
    if (config?.hideFollowOrder == true &&
        (path == '/futures/copy-trade-main' ||
            (path == '/futures/copy-trade/leader' &&
                uri.queryParameters['type']?.toLowerCase() != 'spot'))) {
      return true;
    }
    // 主界面启动前已经等待包内渠道配置。读取失败或缺少字段时保守拦截；
    // 只有配置明确开放的渠道可以访问理财入口。
    if (config?.hideWealthManagement == false) {
      return false;
    }
    // /finance 用于切换资产账户，只有 index=financial 指向理财账户。
    return _wealthPaths.contains(path) ||
        (path == '/finance' &&
            uri.queryParameters['index']?.toLowerCase() == 'financial');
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
