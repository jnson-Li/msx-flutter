import 'dart:async';

import 'package:sentry/sentry.dart';

import 'msx_sentry_error_monitor.dart';
import 'msx_sentry_home_performance.dart';

/// 与主 Tab 的资源位路径一致：wallet 是 XCard，assets 是资产。
class MSXSentryPages {
  static final tabs = <MSXSentryHomePerformance>[
    MSXSentryHomePerformance.instance,
    create('/main/market', '行情'),
    create('/main/trade', '交易'),
    create('/main/wallet', 'XCard'),
    create('/main/assets', '资产'),
  ];

  /// 独立路由每次创建自己的观察器，不与保活 Tab 或另一详情页共用加载状态。
  static MSXSentryHomePerformance create(String path, String name) =>
      MSXSentryHomePerformance(
        enabled: () => Sentry.isEnabled,
        startTransaction: () =>
            Sentry.startTransaction(path, 'business.first_screen'),
        pagePath: path,
        pageName: name,
        requestPaths: readPathsFor(path),
        postPaths: path == '/main/wallet' ? cardQueryPaths : const {},
        userIdProvider: () => MSXSentryHomePerformance.instance.currentUserId,
        onHttpFailure: (endpoint, status, outcome, uid) => unawaited(
          MSXSentryErrorMonitor.instance.captureHttp(
            endpoint,
            status,
            outcome,
            uid,
            pagePath: path,
            method: cardQueryPaths.contains(endpoint) ? 'POST' : 'GET',
          ),
        ),
      );

  /// 按页面隔离首屏查询。未知页面不继承其他页面的白名单。
  static Set<String> readPathsFor(String page) =>
      _readPathsByPage[page] ?? const <String>{};

  static final _readPathsByPage = <String, Set<String>>{
    '/main/home': MSXSentryHomePerformance.endpoints,
    '/main/market': Set.unmodifiable(_marketPaths),
    '/main/trade': Set.unmodifiable({
      ..._marketPaths,
      ..._chartPaths,
      ..._currentOrderPaths,
      ..._futuresAccountPaths,
      '/ex/spot/market/public/symbol/fee-rate',
      '/ex/spot/balance/balances',
      '/ex/spot/balance/rwa/balances',
      '/ex/spot/balance/lever/balances',
    }),
    '/main/assets': Set.unmodifiable({
      ..._currencyPaths,
      ..._futuresAccountPaths,
      '/ex/spot/balance/balance/total',
      '/ex/spot/asset/asset/analysis',
      '/ex/spot/balance/balances',
      '/ex/spot/balance/lever/balances',
      '/ex/spot/balance/rwa/balances',
      '/ex/spot/balance/fundAccount/balances',
      '/ex/future-u/user/rwa/balance/list',
      '/api/v1/ipo/asset/valuation',
    }),
    '/main/wallet': const <String>{},
    for (final page in [
      '/k-line-main',
      '/stock-k-line',
      '/on-chain-k-line',
      '/k-line-fullscreen',
    ])
      page: Set.unmodifiable({
        ..._marketPaths,
        ..._chartPaths,
        ..._currentOrderPaths,
      }),
  };

  static const _futureProducts = [
    'future-u',
    'future-c',
    'fapp-mock/future-u',
    'fapp-mock/future-c',
  ];
  static const _currencyPaths = {
    '/ex/spot/balance/public/currencies',
    '/ex/future-u/market/public/symbol/list',
    '/ex/future-c/market/public/symbol/list',
  };

  /// 列表目录、首轮行情快照、小 K 线和收藏状态，用于行情列表及交易/图表初始化。
  static final _marketPaths = <String>{
    ..._currencyPaths,
    '/ex/spot/market/public/top/config',
    '/ex/spot/market/public/top/other-config',
    '/ex/spot/market/public/symbol',
    '/ex/spot/market/public/ticker/24h',
    '/ex/spot/market/public/kline',
    '/ex/spot/market/public/klines',
    '/ex/spot/market/public/kline/open-price',
    '/ex/spot/market/public/time',
    '/ex/spot/market/public/plate',
    '/ex/spot/market/public/plate/v2/list',
    '/ex/spot/account/symbol-star/list',
    for (final product in _futureProducts) ...{
      '/ex/$product/user/user/collection/list',
      for (final resource in [
        'q/tickers',
        'q/kline',
        'plate/list',
        'plate/v2/list',
        'symbol/list',
        'symbol/detail',
        'symbol/coin/detail',
      ])
        '/ex/$product/market/public/$resource',
    },
  };

  /// 图表初始化快照、盘口、近期公开成交及交易时段，不含资讯详情/财报等切页查询。
  static final _chartPaths = <String>{
    '/ex/spot/market/public/depth',
    '/ex/spot/market/public/depth/pre',
    '/ex/spot/market/public/trade/recent',
    '/ex/spot/market/public/pre-order/price',
    '/ex/spot/rwa-price/public/rwa/spot/session',
    '/ex/future-u/market/public/rwa/contract/session',
    for (final product in _futureProducts)
      for (final resource in [
        'q/ticker',
        'q/depth',
        'q/deal',
        'q/mark-price',
        'q/symbol-index-price',
      ])
        '/ex/$product/market/public/$resource',
  };

  /// 初次展示当前委托、持仓；这里是查询列表，不是下单、撤单或历史成交明细。
  static final _currentOrderPaths = <String>{
    for (final base in ['spot/order', 'spot/order/rwa'])
      for (final resource in [
        'open-order',
        'entrust-order/open',
        'pre-order/open'
      ])
        '/ex/$base/$resource',
    for (final product in _futureProducts)
      for (final resource in ['position/list', 'order-entrust/list'])
        '/ex/$product/trade/$resource',
    for (final resource in ['position/list', 'order-entrust/list'])
      '/ex/future-u/trade/rwa/$resource',
  };

  /// 账户资产和开通状态用于交易/资产页展示，其他页面不共享这些私有查询。
  static final _futuresAccountPaths = <String>{
    '/ex/future-u/user/rwa/account/info',
    for (final product in _futureProducts)
      for (final resource in [
        'account/info',
        'public/compat/coins',
        'compat/balance/convert',
        'compat/balance/list',
        'welfare/coupon',
      ])
        '/ex/$product/user/$resource',
  };

  /// XCard 列表和状态采用 POST 只读查询，绝不记录绑卡、转账、隐私查询等写操作。
  static const cardQueryPaths = {
    '/api/xcard/card/v2/list',
    '/api/xcard/card/v2/bind-start',
    '/api/xcard/card/v2/b2c-auth-status',
  };
}
