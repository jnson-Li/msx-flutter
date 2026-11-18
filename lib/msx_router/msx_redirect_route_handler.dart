import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:msx/msx_router/msx_unavailable_routes.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// 初始路由处理器
/// 专门处理 initialRoute 和内部 URI 格式的路由
class MSXRedirectRouteHandler {

  // 记录当前处理状态，防止递归调用
  static bool _isProcessing = false;
  static final _pendingTradeEvents = <String>{};

  /// 处理初始路由
  ///
  /// [location] 路由位置，可能是内部 URI 格式或普通路径
  /// 返回重定向路径，如果不需要重定向则返回 null
  static String? handleInitialRoute(String location) {
    if (MSXUnavailableRoutes.blocks(location)) {
      MSXUnavailableRoutes.selectHomeTab();
      return MSXUnavailableRoutes.home;
    }
    // 防止递归调用
    if (_isProcessing) {
      return null;
    }

    _isProcessing = true;

    try {
      // 处理内部 URI 格式
      final locationUri = Uri.tryParse(location);
      if (locationUri != null && MSXRouteScheme.isInternalUri(locationUri)) {
        return _handleInternalUri(location);
      }

      // 处理普通路径
      return _handleNormalPath(location);
    } finally {
      _isProcessing = false;
    }
  }

  /// 处理内部 URI
  static String? _handleInternalUri(String uri) {
    try {
      final uriObj = Uri.parse(uri);
      final path = uriObj.path;
      final queryParams = uriObj.queryParameters;

      return _processPath(path, queryParams);
    } catch (e) {
      return '/';
    }
  }

  /// 处理普通路径
  static String? _handleNormalPath(String path) {
    try {
      final uriObj = Uri.parse(path);
      final pathSegments = uriObj.pathSegments;
      final queryParams = uriObj.queryParameters;

      // 重新构建路径
      final cleanPath = '/${pathSegments.join('/')}';

      // 检查是否是已知的需要特殊处理的路由
      if (_isSpecialRoute(cleanPath)) {
        return _processPath(cleanPath, queryParams);
      }

      // 对于普通路由，不进行重定向处理，避免重复执行
      // 但如果是根路径，可能需要特殊处理
      if (cleanPath == '/' || cleanPath.isEmpty) {
        return null;
      }

      // 对于其他普通路由，返回null表示不需要重定向
      return null;
    } catch (e) {
      return '/';
    }
  }

  /// 检查是否是特殊路由（需要事件处理的路由）
  static bool _isSpecialRoute(String path) {
    return path.startsWith('/trade/') ||
        path.startsWith('/market/') ||
        path.startsWith('/futures') ||
        path == '/futures/copy-trade-main' ||
        path == '/futures/copy-trade/leader' ||
        path == '/futures/history-record' ||
        path == '/futures/usd-m/history-record' ||
        path == '/futures/coin-m/history-record' ||
        path == '/futures/info' ||
        path == '/copy-trade/follower' ||
        path == '/notifications' ||
        path == '/finance' ||
        path == '/xcard' ||
        path == '/xcard/main' ||
        path == '/finance/overview' ||
        path == '/finance/record' ||
        path == '/deposit' ||
        path == '/transfer' ||
        path == '/withdraw' ||
        path == '/wallets/spot/bill-details' ||
        path == '/wallets/funding-records' ||
        path == '/wallets/finance/funding-records' ||
        path == '/invitation-partner' ||
        path == '/super-partner' ||
        path == '/welfare-center/use' ||
        path == '/user_center/account_info' ||
        path == '/security/verify' ||
        path == '/security-center' ||
        path == '/personal-verification';
  }

  /// 处理路径和查询参数
  static String? _processPath(String path, Map<String, String> queryParams) {

    // 添加更详细的日志
    if (queryParams.isNotEmpty) {
    }

    switch (path) {
      // 冷启动的完整深链须转换为已注册路径；普通路径不加入特殊路由，避免自重定向。
      case MSXRouterManifest.invitationCommissionPath:
        return MSXRouterManifest.invitationCommissionPath;

      // 保留独立路径，让生成路由的鉴权规则处理超级合伙人的登录要求。
      case '/super-partner':
        return '/super-partner';

      case '/trade/spot':
        _fireTradeEvent(
          queryParams['market'],
          queryParams['side'],
          MSXKlineMarketType.spot,
          spotProduct: msxSpotProductFromTradeQuery(queryParams['product']),
        );
        return "/"; // 使用事件处理，不重定向

      case '/trade/onchain':
        _fireTradeEvent(
          queryParams['market'],
          queryParams['side'],
          MSXKlineMarketType.onChainType,
          chain: queryParams['chain'],
          address: queryParams['address'],
        );
        return "/"; // 使用事件处理，不重定向

      case '/market/spot':
        _fireMarketEvent('spot', queryParams['index']);
        return "/"; // 使用事件处理，不重定向

      case '/market/futures':
        _fireMarketEvent('futures', queryParams['index']);
        return "/"; // 使用事件处理，不重定向

      case '/market/zone':
        _fireMarketZoneEvent(queryParams['id']);
        return "/"; // 使用事件处理，不重定向

      case '/futures':
        _fireFuturesEvent();
        return "/"; // 使用事件处理，不重定向

      case '/futures/usd-m':
        _fireFuturesUsdMEvent(queryParams);
        return "/"; // 使用事件处理，不重定向

      case '/futures/coin-m':
        _fireFuturesCoinMEvent(queryParams);
        return "/"; // 使用事件处理，不重定向

      case '/finance':
        _fireFinanceEvent(queryParams['index']);
        return "/"; // 使用事件处理，不重定向

      // 冷启动的申请深链进入公开介绍页，不发送底部 Tab 切换事件。
      case MSXRouterManifest.xcardApplicationPath:
        return MSXRouterManifest.xcardApplicationPath;

      case '/xcard':
      case '/xcard/main':
        _fireXcardEvent();
        return "/"; // 使用事件处理，不重定向

      // 处理 _handleUnmappedPath 中的其他 case
      case '/trade/pre-market':
        _fireSpotPreMarketEvent();
        return "/"; // 使用事件处理，不重定向

      case '/finance/overview':
        return MSXFinanceRouters.financeProductHomePage;

      case '/futures/info':
        final coinType = queryParams['coinType'] ?? '2';
        final symbol = queryParams['symbol'] ?? '';
        final index = queryParams['index'] ?? '0';
        return MSXJCFuturesRouters.inforsPage(
            coinType: MSXKlineMarketType.fromString(coinType) ?? MSXKlineMarketType.uType,
            symbol: symbol,
            index: index);

      case '/copy-trade/follower':
        final type = queryParams['type'] ?? 'futures';
        return '/copy_trade_follower?type=$type';

      case '/user_center/account_info':
        return MSXUserCenterRouters.accountInfo;

      case '/futures/copy-trade/leader':
        final accountId = queryParams['accountId'];
        final days = queryParams['days'] ?? '30';
        final type = queryParams['type'] ?? 'futures';
        if (accountId != null) {
          return '/copy_trade_leader?accountId=$accountId&days=$days&type=$type';
        }
        return "/";

      case '/deposit':
        var currency = queryParams['coin'] ?? queryParams['currency'];
        if (currency == null || currency.isEmpty) {
          return MSXWalletsRouters.rechargCoinPath;
        } else {
          return MSXWalletsRouters.rechargeMain(currency, MSXRechargeFromAccountType.spot);
        }

      case '/transfer':
        var fromAccount = queryParams['from'] ?? 'SPOT';
        var toAccount = queryParams['to'] ?? 'FUTURES_U';
        var currencyName = queryParams['currency'] ?? 'USDT';
        var symbolName = queryParams['symbol'] ?? '';
        return MSXRouterManifest.transferMain(
          Uri.encodeQueryComponent(fromAccount),
          Uri.encodeQueryComponent(toAccount),
          Uri.encodeQueryComponent(currencyName),
          Uri.encodeQueryComponent(symbolName),
        );

      case '/withdraw':
        var currency = queryParams['currency'] ?? '';
        var type = queryParams['type'] ?? '0';
        return MSXRouterManifest.withdrawMain(
          currency.trim().isEmpty ? '' : Uri.encodeQueryComponent(currency),
          int.tryParse(type) ?? 0,
        );

      case '/wallets/spot/bill-details':
        var currency = queryParams['currency'] ?? '';
        return MSXRouterManifest.spotCurrencyDetailMain(currency);

      case '/wallets/funding-records':
      case '/finance/record':
        final index = queryParams['index'] ?? 'deposit';
        return MSXRouterManifest.spotFundsHistoryMain(
            MSXSpotFundsHistoryTag.fromString(index) ?? MSXSpotFundsHistoryTag.Deposit);

      case '/invitation-partner':
        return MSXRouterManifest.jcPlanPath;

      case '/welfare-center/use':
        _fireFuturesUsdMEvent(queryParams);
        return "/"; // 使用事件处理，不重定向

      case '/futures/history-record':
        final coinType = queryParams['coinType'] ?? '2';
        final index = queryParams['index'] ?? '0';
        return MSXJCFuturesRouters.historyRecordPage(
            coinType: MSXKlineMarketType.fromString(coinType) ?? MSXKlineMarketType.uType,
            index: index);

      case '/futures/usd-m/history-record':
        final index = queryParams['index'] ?? '0';
        return MSXJCFuturesRouters.historyRecordPage(
            coinType: MSXKlineMarketType.uType, index: index);

      case '/futures/coin-m/history-record':
        final index = queryParams['index'] ?? '0';
        return MSXJCFuturesRouters.historyRecordPage(
            coinType: MSXKlineMarketType.cType, index: index);

      case '/security/verify':
        final faBizType = queryParams['faBizType'] ?? '';
        final securityResp = queryParams['resp'] ?? '';
        final puzzleValidateString = queryParams['puzzleValidateString'] ?? '';
        return MSXSecurityAuthenticationRouters.securityAuthenticationMain(
            faBizType: faBizType,
            securityResp: securityResp,
            puzzleValidateString: puzzleValidateString);

      case '/security-center':
        return '${MSXUserCenterRouters.accountInfo}?pageIndex=1';

      case '/wallets/finance/funding-records':
        final type = queryParams['type'] ?? 'financial';
        return MSXRouterManifest.spotFundsHistoryMain(
            MSXSpotFundsHistoryTag.fromString(type) ?? MSXSpotFundsHistoryTag.Financial);

      default:
        return null; // 对于未知路由，不进行重定向
    }
  }

  /// 发送交易事件
  static void _fireTradeEvent(
    String? symbol,
    String? side,
    MSXKlineMarketType marketType, {
    String? chain,
    String? address,
    MSXSpotProduct spotProduct = MSXSpotProduct.spot,
  }) {
    final key = jsonEncode(
      [symbol, side, marketType.value, chain, address, spotProduct.index],
    );
    if (!_pendingTradeEvents.add(key)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingTradeEvents.remove(key);
      eventBus.fire(
        MSXTradeTabSelectEvent(
          symbol,
          side,
          marketType,
          chain: chain,
          address: address,
          spotProduct: spotProduct,
        ),
        sticky: true,
      );
    });
  }

  /// 发送市场事件
  static void _fireMarketEvent(String type, String? index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (type == 'spot') {
        if (index == 'us-stock') {
          // 美股总览，个人中心「名人持仓」入口使用。
          eventBus.fire(
            MSXMarketTabSelectEvent(firstTab: 'usStock'),
            sticky: true,
          );
        } else if (index == 'favorites') {
          eventBus.fire(
            MSXMarketTabSelectEvent(firstTab: 'quota', secondTab: 'spot'),
            sticky: true,
          );
        } else {
          eventBus.fire(
            MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: index),
            sticky: true,
          );
        }
      } else if (type == 'futures') {
        final tab = index?.toLowerCase();
        if (tab == 'quanto') {
          eventBus.fire(
            MSXMarketTabSelectEvent(firstTab: 'quota', secondTab: 'futures'),
            sticky: true,
          );
        } else if (tab == 'coin-m') {
          eventBus.fire(
            MSXMarketTabSelectEvent(firstTab: 'futures', secondTab: 'coin-m'),
            sticky: true,
          );
        } else {
          eventBus.fire(
            MSXMarketTabSelectEvent(firstTab: 'futures', secondTab: 'usd-m'),
            sticky: true,
          );
        }
      }
    });
  }

  /// 发送市场专区事件
  static void _fireMarketZoneEvent(String? id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      eventBus.fire(
        MSXMarketTabSelectEvent(
          firstTab: 'spot',
          secondTab: 'zone',
          thirdTab: id,
        ),
        sticky: true,
      );
    });
  }

  /// 发送合约事件
  static void _fireFuturesEvent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      eventBus.fire(MSXFuturesTabSelectEvent(), sticky: true);
    });
  }

  /// 发送U本位合约事件。product=rwa 时同时切到 RWA 合约交易 Tab。
  static void _fireFuturesUsdMEvent(Map<String, String> queryParams) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final futuresEvent = msxFuturesTabEventFromTradeQuery(
        market: queryParams['market'],
        side: queryParams['side'],
        product: queryParams['product'],
        experienceId: queryParams['experienceId'],
      );
      if (queryParams['product'] == msxRwaFuturesTradeProduct) {
        eventBus.fire(
          MSXTradeTabSelectEvent(
            futuresEvent.symbol,
            queryParams['side'],
            MSXKlineMarketType.rwaFutures,
          ),
          sticky: true,
        );
      }
      eventBus.fire(futuresEvent, sticky: true);
    });
  }

  /// 发送币本位合约事件
  static void _fireFuturesCoinMEvent(Map<String, String> queryParams) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final symbol = queryParams['market'];
      String side = 'open';
      side = queryParams['side']?.toLowerCase() == 'sell' ? 'close' : 'open';

      eventBus.fire(
        MSXFuturesTabSelectEvent(
          type: 'futures-c',
          side: side,
          symbol: symbol,
        ),
        sticky: true,
      );
    });
  }

  /// 发送理财事件
  static void _fireFinanceEvent(String? index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final type = index?.toLowerCase() ?? 'overview';
      eventBus.fire(MSXFinanceTabSelectEvent(type), sticky: true);
    });
  }

  /// 发送钱包（XCard）底部 Tab 切换事件
  static void _fireXcardEvent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      eventBus.fire(const MSXXcardTabSelectEvent(), sticky: true);
    });
  }

  /// 发送现货预市事件
  static void _fireSpotPreMarketEvent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      var event = MSXSpotTabSelectEvent(
          secondTab: 'plate',
          thirdTab: MSXAppInfoManager().isTestPackage() ? '297' : '253');
      eventBus.fire(event, sticky: true);
      MSXSymbolCallbackModel().setSpotTabSelectEvent(event);
    });
  }
}
