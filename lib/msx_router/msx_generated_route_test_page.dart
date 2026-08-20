import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_router/msx_generated_route_navigation.dart';
import 'package:msx/msx_router/msx_generated_typed_params.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';

/// 自动生成的路由测试页面
/// 用于测试配置中的所有路由
class MSXGeneratedRouteTestPage extends StatefulWidget {
  const MSXGeneratedRouteTestPage({super.key});

  @override
  State<MSXGeneratedRouteTestPage> createState() => MSX_GeneratedRouteTestPageState();
}

class MSX_GeneratedRouteTestPageState extends State<MSXGeneratedRouteTestPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _httpsUrlController = TextEditingController();

  @override
  void dispose() {
    _scrollController.dispose();
    _urlController.dispose();
    _httpsUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('路由测试页面'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '路由测试页面',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            _buildUrlTestSection(),
            const SizedBox(height: 20),
            _buildRoutesList(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// 构建URL测试区域
  Widget _buildUrlTestSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link, color: Colors.purple.shade700),
              const SizedBox(width: 8),
              const Text(
                'URL 直接测试',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildUrlTestInput(),
          const SizedBox(height: 12),
          _buildHTTPSUrlTestInput(),
          const SizedBox(height: 12),
          _buildQuickUrlButtons(),
        ],
      ),
    );
  }

  /// 构建URL输入框
  Widget _buildUrlTestInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '输入要测试的URL:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _urlController,
                decoration: InputDecoration(
                  hintText: 'mxcmappinternal://app.com/finance/launchpool',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                style: const TextStyle(
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _testUrl,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              child: const Text('测试'),
            ),
          ],
        ),
      ],
    );
  }

  /// 构建HTTPS输入框
  Widget _buildHTTPSUrlTestInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '输入要测试的HTTPS_URL:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _httpsUrlController,
                decoration: InputDecoration(
                  hintText: 'https://www.jucoin.com/zh-CN/accounts/equity/open-account',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                style: const TextStyle(
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _testHTTPSUrl,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              child: const Text('测试'),
            ),
          ],
        ),
      ],
    );
  }


  /// 构建快速URL按钮
  Widget _buildQuickUrlButtons() {
    final quickUrls = [
      'mxcmappinternal://app.com/kline/spot?market=btc_usdt&type=spot',
      'mxcmappinternal://app.com/kline/futures?market=btc_usdt&type=futures-u',
      'mxcmappinternal://app.com/notifications',
      'mxcmappinternal://app.com/personal-center',
      'mxcmappinternal://app.com/security-center',
      'mxcmappinternal://app.com/referral',
      'mxcmappinternal://app.com/invitation-partner',
      'mxcmappinternal://app.com/welfare-center?index=0',
      'mxcmappinternal://app.com/market/spot?index=ju',
      'mxcmappinternal://app.com/market/futures',
      'mxcmappinternal://app.com/trade/spot?market=btc_usdt&side=SELL',
      'mxcmappinternal://app.com/futures',
      'mxcmappinternal://app.com/futures/usd-m?market=eth_usdt&side=SELL',
      'mxcmappinternal://app.com/finance/overview',
      'mxcmappinternal://app.com/finance/launchpool',
      'mxcmappinternal://app.com/user_center/account_info',
      'mxcmappinternal://app.com/futures/copy-trade-main',
      'mxcmappinternal://app.com/futures/copy-trade/leader?type=FUTURES&accountId=1',
      'mxcmappinternal://app.com/wallets/funding-records?index=Withdraw',
      'mxcmappinternal://app.com/futures/history-record?coinType=2&index=0',
      'mxcmappinternal://app.com/deposit?currency=usdt',
      'mxcmappinternal://app.com/withdraw',
      'mxcmappinternal://app.com/transfer?from=SPOT&to=FUTURES_C&currency=usdt',
      'mxcmappinternal://app.com/futures/info?symbol=btc_usdt',
      'mxcmappinternal://app.com/quick-buy/p2p-trading?index=sell',
      'mxcmappinternal://app.com/quick-buy/order',
      'mxcmappinternal://app.com/p2p-trading/detail?id=0',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '快速测试:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: quickUrls.map((url) => _buildQuickUrlButton(url)).toList(),
        ),
      ],
    );
  }

  /// 构建快速URL按钮
  Widget _buildQuickUrlButton(String url) {
    return InkWell(
      onTap: () {
        _urlController.text = url;
        _testUrl();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.purple.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.purple.shade300),
        ),
        child: Text(
          _getUrlDisplayName(url),
          style: TextStyle(
            fontSize: 11,
            color: Colors.purple.shade700,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }

  /// 获取URL显示名称
  String _getUrlDisplayName(String url) {
    if (url.contains('/kline/spot')) return '现货K线页面';
    if (url.contains('/kline/futures')) return '合约K线页面';
    if (url.contains('/notifications')) return '通知中心页面';
    if (url.contains('/personal-center')) return '个人中心页面';
    if (url.contains('/security-center')) return '安全中心页面';
    if (url.contains('/referral')) return '邀请返佣页面';
    if (url.contains('/invitation-partner')) return '合伙人页面';
    if (url.contains('/welfare-center')) return '福利中心页面';
    if (url.contains('/market/spot')) return '行情-现货';
    if (url.contains('/market/futures')) return '行情-合约';
    if (url.contains('/trade/spot')) return '现货交易页面';
    if (url.contains('/futures')) return '合约交易页面';
    if (url.contains('/futures/usd-m')) return '永续合约交易页面';
    if (url.contains('/finance/overview')) return '理财总览页面';
    if (url.contains('/finance/launchpool')) return 'Launchpool';
    if (url.contains('/user_center/account_info')) return '账户信息页面';
    if (url.contains('/futures/copy-trade-main')) return '跟单主页';
    if (url.contains('/futures/copy-trade/leader')) return '我的带单主页';
    if (url.contains('/wallets/funding-records')) return '资金历史记录页面';
    if (url.contains('/futures/history-record')) return '合约订单记录页面';
    if (url.contains('/deposit')) return '充值页面';
    if (url.contains('/withdraw')) return '提币页面';
    if (url.contains('/transfer')) return '划转页面';
    if (url.contains('/futures/info')) return '合约信息页面';
    if (url.contains('/quick-buy/p2p-trading')) return 'P2P买卖页面';
    if (url.contains('/quick-buy/order')) return 'P2P订单页面';
    if (url.contains('/p2p-trading/detail')) return 'P2P订单详情页面';
    return '自定义';
  }

  /// 测试URL
  void _testUrl() {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      _showErrorSnackBar('请输入要测试的URL');
      return;
    }

    try {
      // 直接使用 MSXNativeRouteHandler 处理 URL
      MSXNativeRouteHandler.handleNativeUri(context, url);
      _showSuccessSnackBar('成功处理 URL: $url');
    } catch (e) {
      _showErrorSnackBar('URL 处理失败: $e');
    }
  }

  void _testHTTPSUrl() {
    // https://www.jcwork.club/zh-CN/accounts/equity/open-account
    final url = _httpsUrlController.text;
    // 股票开户
    pushToWebView(
        url: url,
        title: context.l10n().stock_open_account
    );
  }

  /// 构建路由列表
  Widget _buildRoutesList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '路由列表',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ..._getAllRoutes().map((route) => _buildRouteCard(route)),
      ],
    );
  }

  /// 获取所有路由
  List<Map<String, dynamic>> _getAllRoutes() {
    return [
      {
        'key': 'kline_spot',
        'path': '/kline/spot',
        'description': '现货K线页面',
        'module': 'K线',
        'urlExample': 'mxcmappinternal://app.com/kline/spot?market=btc_usdt&type=spot',
        'authRequired': false,
        'parameters': 2,
      },
      {
        'key': 'kline_futures',
        'path': '/kline/futures',
        'description': '合约K线页面',
        'module': 'K线',
        'urlExample': 'mxcmappinternal://app.com/kline/futures?market=btc_usdt&type=futures-u',
        'authRequired': false,
        'parameters': 2,
      },
      {
        'key': 'notifications',
        'path': '/notifications',
        'description': '通知中心页面',
        'module': '通知',
        'urlExample': 'mxcmappinternal://app.com/notifications',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'personal_center',
        'path': '/personal-center',
        'description': '个人中心页面',
        'module': '个人中心',
        'urlExample': 'mxcmappinternal://app.com/personal-center',
        'authRequired': false,
        'parameters': 0,
      },
      {
        'key': 'security_center',
        'path': '/security-center',
        'description': '安全中心页面',
        'module': '安全',
        'urlExample': 'mxcmappinternal://app.com/security-center',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'referral',
        'path': '/referral',
        'description': '邀请返佣页面',
        'module': '邀请/返佣',
        'urlExample': 'mxcmappinternal://app.com/referral',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'invitation_partner',
        'path': '/invitation-partner',
        'description': '合伙人页面',
        'module': '邀请/返佣',
        'urlExample': 'mxcmappinternal://app.com/invitation-partner',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'welfare_center',
        'path': '/welfare-center',
        'description': '福利中心页面',
        'module': '福利',
        'urlExample': 'mxcmappinternal://app.com/welfare-center?index=0',
        'authRequired': true,
        'parameters': 1,
      },
      {
        'key': 'market_spot',
        'path': '/market/spot',
        'description': '行情-现货',
        'module': '行情',
        'urlExample': 'mxcmappinternal://app.com/market/spot?index=ju',
        'authRequired': false,
        'parameters': 1,
      },
      {
        'key': 'market_futures',
        'path': '/market/futures',
        'description': '行情-合约',
        'module': '行情',
        'urlExample': 'mxcmappinternal://app.com/market/futures',
        'authRequired': false,
        'parameters': 0,
      },
      {
        'key': 'trade_spot',
        'path': '/trade/spot',
        'description': '现货交易页面',
        'module': '交易',
        'urlExample': 'mxcmappinternal://app.com/trade/spot?market=btc_usdt&side=SELL',
        'authRequired': false,
        'parameters': 2,
      },
      {
        'key': 'futures',
        'path': '/futures',
        'description': '合约交易页面',
        'module': '交易',
        'urlExample': 'mxcmappinternal://app.com/futures',
        'authRequired': false,
        'parameters': 0,
      },
      {
        'key': 'futures_usd_m',
        'path': '/futures/usd-m',
        'description': '永续合约交易页面',
        'module': '交易',
        'urlExample': 'mxcmappinternal://app.com/futures/usd-m?market=eth_usdt&side=SELL',
        'authRequired': false,
        'parameters': 2,
      },
      {
        'key': 'finance_overview',
        'path': '/finance/overview',
        'description': '理财总览页面',
        'module': '理财',
        'urlExample': 'mxcmappinternal://app.com/finance/overview',
        'authRequired': false,
        'parameters': 0,
      },
      {
        'key': 'finance_launchpool',
        'path': '/finance/launchpool',
        'description': 'Launchpool',
        'module': '理财',
        'urlExample': 'mxcmappinternal://app.com/finance/launchpool',
        'authRequired': false,
        'parameters': 0,
      },
      {
        'key': 'user_center_account_info',
        'path': '/user_center/account_info',
        'description': '账户信息页面',
        'module': '账户',
        'urlExample': 'mxcmappinternal://app.com/user_center/account_info',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'futures_copy_trade_main',
        'path': '/futures/copy-trade-main',
        'description': '跟单主页',
        'module': '跟单',
        'urlExample': 'mxcmappinternal://app.com/futures/copy-trade-main',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'futures_copy_trade_leader',
        'path': '/futures/copy-trade/leader',
        'description': '我的带单主页',
        'module': '跟单',
        'urlExample': 'mxcmappinternal://app.com/futures/copy-trade/leader?type=FUTURES&accountId=1',
        'authRequired': true,
        'parameters': 2,
      },
      {
        'key': 'wallets_funding_records',
        'path': '/wallets/funding-records',
        'description': '资金历史记录页面',
        'module': '资金',
        'urlExample': 'mxcmappinternal://app.com/wallets/funding-records?index=Withdraw',
        'authRequired': true,
        'parameters': 1,
      },
      {
        'key': 'futures_history_record',
        'path': '/futures/history-record',
        'description': '合约订单记录页面',
        'module': '订单',
        'urlExample': 'mxcmappinternal://app.com/futures/history-record?coinType=2&index=0',
        'authRequired': true,
        'parameters': 2,
      },
      {
        'key': 'deposit',
        'path': '/deposit',
        'description': '充值页面',
        'module': '资产管理',
        'urlExample': 'mxcmappinternal://app.com/deposit?currency=usdt',
        'authRequired': true,
        'parameters': 1,
      },
      {
        'key': 'withdraw',
        'path': '/withdraw',
        'description': '提币页面',
        'module': '资产管理',
        'urlExample': 'mxcmappinternal://app.com/withdraw',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'transfer',
        'path': '/transfer',
        'description': '划转页面',
        'module': '资产管理',
        'urlExample': 'mxcmappinternal://app.com/transfer?from=SPOT&to=FUTURES_C&currency=usdt',
        'authRequired': true,
        'parameters': 3,
      },
      {
        'key': 'futures_info',
        'path': '/futures/info',
        'description': '合约信息页面',
        'module': '合约信息',
        'urlExample': 'mxcmappinternal://app.com/futures/info?symbol=btc_usdt',
        'authRequired': false,
        'parameters': 1,
      },
      {
        'key': 'quick_buy_p2p_trading',
        'path': '/quick-buy/p2p-trading',
        'description': 'P2P买卖页面',
        'module': 'P2P',
        'urlExample': 'mxcmappinternal://app.com/quick-buy/p2p-trading?index=sell',
        'authRequired': true,
        'parameters': 1,
      },
      {
        'key': 'quick_buy_order',
        'path': '/quick-buy/order',
        'description': 'P2P订单页面',
        'module': 'P2P',
        'urlExample': 'mxcmappinternal://app.com/quick-buy/order',
        'authRequired': true,
        'parameters': 0,
      },
      {
        'key': 'p2p_trading_detail',
        'path': '/p2p-trading/detail',
        'description': 'P2P订单详情页面',
        'module': 'P2P',
        'urlExample': 'mxcmappinternal://app.com/p2p-trading/detail?id=0',
        'authRequired': true,
        'parameters': 1,
      },
    ];
  }

  /// 构建路由卡片
  Widget _buildRouteCard(Map<String, dynamic> route) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        route['description'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (route['authRequired'] == true)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '认证',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  route['path'],
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '模块: ${route['module']} | 参数: ${route['parameters']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    route['urlExample'],
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.blue.shade700,
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () => _testRouteByKey(route['key']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: const Text('测试'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 根据路由键测试路由
  void _testRouteByKey(String routeKey) {
    switch (routeKey) {
      case 'kline_spot':
        _testKlineSpotRoute(context);
        break;
      case 'kline_futures':
        _testKlineFuturesRoute(context);
        break;
      case 'notifications':
        _testNotificationsRoute(context);
        break;
      case 'personal_center':
        _testPersonalCenterRoute(context);
        break;
      case 'security_center':
        _testSecurityCenterRoute(context);
        break;
      case 'referral':
        _testReferralRoute(context);
        break;
      case 'invitation_partner':
        _testInvitationPartnerRoute(context);
        break;
      case 'welfare_center':
        _testWelfareCenterRoute(context);
        break;
      case 'market_spot':
        _testMarketSpotRoute(context);
        break;
      case 'market_futures':
        _testMarketFuturesRoute(context);
        break;
      case 'trade_spot':
        _testTradeSpotRoute(context);
        break;
      case 'futures':
        _testFuturesRoute(context);
        break;
      case 'futures_usd_m':
        _testFuturesUsdMRoute(context);
        break;
      case 'finance_overview':
        _testFinanceOverviewRoute(context);
        break;
      case 'finance_launchpool':
        _testFinanceLaunchpoolRoute(context);
        break;
      case 'user_center_account_info':
        _testUserCenterAccountInfoRoute(context);
        break;
      case 'futures_copy_trade_main':
        _testFuturesCopyTradeMainRoute(context);
        break;
      case 'futures_copy_trade_leader':
        _testFuturesCopyTradeLeaderRoute(context);
        break;
      case 'wallets_funding_records':
        _testWalletsFundingRecordsRoute(context);
        break;
      case 'futures_history_record':
        _testFuturesHistoryRecordRoute(context);
        break;
      case 'deposit':
        _testDepositRoute(context);
        break;
      case 'withdraw':
        _testWithdrawRoute(context);
        break;
      case 'transfer':
        _testTransferRoute(context);
        break;
      case 'futures_info':
        _testFuturesInfoRoute(context);
        break;
      case 'quick_buy_p2p_trading':
        _testQuickBuyP2pTradingRoute(context);
        break;
      case 'quick_buy_order':
        _testQuickBuyOrderRoute(context);
        break;
      case 'p2p_trading_detail':
        _testP2pTradingDetailRoute(context);
        break;
      default:
        _showErrorSnackBar('未找到路由: $routeKey');
    }
  }

  /// 测试现货K线页面
  void _testKlineSpotRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createKlineSpotTestParams();
      MSXGeneratedRouteNavigation.navigateToKlineSpot(context, params);
      _showSuccessSnackBar('成功跳转到现货K线页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试合约K线页面
  void _testKlineFuturesRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createKlineFuturesTestParams();
      MSXGeneratedRouteNavigation.navigateToKlineFutures(context, params);
      _showSuccessSnackBar('成功跳转到合约K线页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试通知中心页面
  void _testNotificationsRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToNotifications(context);
      _showSuccessSnackBar('成功跳转到通知中心页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试个人中心页面
  void _testPersonalCenterRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToPersonalCenter(context);
      _showSuccessSnackBar('成功跳转到个人中心页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试安全中心页面
  void _testSecurityCenterRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToSecurityCenter(context);
      _showSuccessSnackBar('成功跳转到安全中心页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试邀请返佣页面
  void _testReferralRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToReferral(context);
      _showSuccessSnackBar('成功跳转到邀请返佣页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试合伙人页面
  void _testInvitationPartnerRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToInvitationPartner(context);
      _showSuccessSnackBar('成功跳转到合伙人页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试福利中心页面
  void _testWelfareCenterRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createWelfareCenterTestParams();
      MSXGeneratedRouteNavigation.navigateToWelfareCenter(context, params);
      _showSuccessSnackBar('成功跳转到福利中心页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试行情-现货
  void _testMarketSpotRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createMarketSpotTestParams();
      MSXGeneratedRouteNavigation.navigateToMarketSpot(context, params);
      _showSuccessSnackBar('成功跳转到行情-现货');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试行情-合约
  void _testMarketFuturesRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToMarketFutures(context);
      _showSuccessSnackBar('成功跳转到行情-合约');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试现货交易页面
  void _testTradeSpotRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createTradeSpotTestParams();
      MSXGeneratedRouteNavigation.navigateToTradeSpot(context, params);
      _showSuccessSnackBar('成功跳转到现货交易页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试合约交易页面
  void _testFuturesRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToFutures(context);
      _showSuccessSnackBar('成功跳转到合约交易页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试永续合约交易页面
  void _testFuturesUsdMRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createFuturesUsdMTestParams();
      MSXGeneratedRouteNavigation.navigateToFuturesUsdM(context, params);
      _showSuccessSnackBar('成功跳转到永续合约交易页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试理财总览页面
  void _testFinanceOverviewRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToFinanceOverview(context);
      _showSuccessSnackBar('成功跳转到理财总览页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试Launchpool
  void _testFinanceLaunchpoolRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToFinanceLaunchpool(context);
      _showSuccessSnackBar('成功跳转到Launchpool');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试账户信息页面
  void _testUserCenterAccountInfoRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToUserCenterAccountInfo(context);
      _showSuccessSnackBar('成功跳转到账户信息页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试跟单主页
  void _testFuturesCopyTradeMainRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToFuturesCopyTradeMain(context);
      _showSuccessSnackBar('成功跳转到跟单主页');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试我的带单主页
  void _testFuturesCopyTradeLeaderRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createFuturesCopyTradeLeaderTestParams();
      MSXGeneratedRouteNavigation.navigateToFuturesCopyTradeLeader(context, params);
      _showSuccessSnackBar('成功跳转到我的带单主页');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试资金历史记录页面
  void _testWalletsFundingRecordsRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createWalletsFundingRecordsTestParams();
      MSXGeneratedRouteNavigation.navigateToWalletsFundingRecords(context, params);
      _showSuccessSnackBar('成功跳转到资金历史记录页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试合约订单记录页面
  void _testFuturesHistoryRecordRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createFuturesHistoryRecordTestParams();
      MSXGeneratedRouteNavigation.navigateToFuturesHistoryRecord(context, params);
      _showSuccessSnackBar('成功跳转到合约订单记录页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试充值页面
  void _testDepositRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createDepositTestParams();
      MSXGeneratedRouteNavigation.navigateToDeposit(context, params);
      _showSuccessSnackBar('成功跳转到充值页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试提币页面
  void _testWithdrawRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToWithdraw(context);
      _showSuccessSnackBar('成功跳转到提币页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试划转页面
  void _testTransferRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createTransferTestParams();
      MSXGeneratedRouteNavigation.navigateToTransfer(context, params);
      _showSuccessSnackBar('成功跳转到划转页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试合约信息页面
  void _testFuturesInfoRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createFuturesInfoTestParams();
      MSXGeneratedRouteNavigation.navigateToFuturesInfo(context, params);
      _showSuccessSnackBar('成功跳转到合约信息页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试P2P买卖页面
  void _testQuickBuyP2pTradingRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createQuickBuyP2pTradingTestParams();
      MSXGeneratedRouteNavigation.navigateToQuickBuyP2pTrading(context, params);
      _showSuccessSnackBar('成功跳转到P2P买卖页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试P2P订单页面
  void _testQuickBuyOrderRoute(BuildContext context) {
    try {
      MSXGeneratedRouteNavigation.navigateToQuickBuyOrder(context);
      _showSuccessSnackBar('成功跳转到P2P订单页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 测试P2P订单详情页面
  void _testP2pTradingDetailRoute(BuildContext context) {
    try {
      // 创建测试参数
      final params = _createP2pTradingDetailTestParams();
      MSXGeneratedRouteNavigation.navigateToP2pTradingDetail(context, params);
      _showSuccessSnackBar('成功跳转到P2P订单详情页面');
    } catch (e) {
      _showErrorSnackBar('跳转失败: $e');
    }
  }

  /// 创建现货K线页面的测试参数
  MSXKlineSpotParams _createKlineSpotTestParams() {
    return MSXKlineSpotParams(
      market: 'btc_usdt', // 测试币对（如：btc_usdt）
      type: 'spot', // 测试类型（spot：现货，margin：杠杆）
    );
  }

  /// 创建合约K线页面的测试参数
  MSXKlineFuturesParams _createKlineFuturesTestParams() {
    return MSXKlineFuturesParams(
      market: 'btc_usdt', // 测试币对（如：btc_usdt）
      type: 'futures-u', // 测试类型（futures-u：U本位合约，futures-c：币本位合约，futures-u-delivery：U本位交割合约，futures-c-delivery：币本位交割合约）
    );
  }

  /// 创建福利中心页面的测试参数
  MSXWelfareCenterParams _createWelfareCenterTestParams() {
    return MSXWelfareCenterParams(
      index: 0, // 测试类型（0：待激活，1：待使用，2：已使用，3：已过期）
    );
  }

  /// 创建行情-现货的测试参数
  MSXMarketSpotParams _createMarketSpotTestParams() {
    return MSXMarketSpotParams(
      index: 'ju', // 测试计价区类型（如：JU）
    );
  }

  /// 创建现货交易页面的测试参数
  MSXTradeSpotParams _createTradeSpotTestParams() {
    return MSXTradeSpotParams(
      market: 'btc_usdt', // 测试币对（如：btc_usdt）
      side: 'SELL', // 测试买入/卖出类型（BUY：买入，SELL：卖出，需大写）
    );
  }

  /// 创建永续合约交易页面的测试参数
  MSXFuturesUsdMParams _createFuturesUsdMTestParams() {
    return MSXFuturesUsdMParams(
      market: 'eth_usdt', // 测试币对（如：eth_usdt）
      side: 'SELL', // 测试买入/开平仓类型（BUY：开仓，SELL：平仓）
    );
  }

  /// 创建我的带单主页的测试参数
  MSXFuturesCopyTradeLeaderParams _createFuturesCopyTradeLeaderTestParams() {
    return MSXFuturesCopyTradeLeaderParams(
      type: 'FUTURES', // 测试跟单类型（SPOT：现货跟单，FUTURES：合约跟单，默认合约跟单）
      accountId: '1', // 测试带单员id
    );
  }

  /// 创建资金历史记录页面的测试参数
  MSXWalletsFundingRecordsParams _createWalletsFundingRecordsTestParams() {
    return MSXWalletsFundingRecordsParams(
      index: 'Withdraw', // 测试类型（Deposit：充值，Withdraw：提现，MSXTransfer：划转，OTCBuy：买币，Trade：交易，Distribute：分发，Launchpad：launchpad；默认充值）
    );
  }

  /// 创建合约订单记录页面的测试参数
  MSXFuturesHistoryRecordParams _createFuturesHistoryRecordTestParams() {
    return MSXFuturesHistoryRecordParams(
      coinType: 2, // 测试类型（1：现货，2：U本位合约，3：交割合约，5：币本位合约，6：币本位交割合约，9：杠杆；默认U本位合约）
      index: 0, // 测试委托类型（0：当前委托，1：历史委托，2：历史仓位，3：资金流水；默认0）
    );
  }

  /// 创建充值页面的测试参数
  MSXDepositParams _createDepositTestParams() {
    return MSXDepositParams(
      currency: 'usdt', // 测试充值币种（如：usdt）
    );
  }

  /// 创建划转页面的测试参数
  MSXTransferParams _createTransferTestParams() {
    return MSXTransferParams(
      from: 'SPOT', // 测试转出账户类型（如：SPOT）
      to: 'FUTURES_C', // 测试转入账户类型（如：FUTURES_C）
      currency: 'usdt', // 测试币种（如：usdt）
    );
  }

  /// 创建合约信息页面的测试参数
  MSXFuturesInfoParams _createFuturesInfoTestParams() {
    return MSXFuturesInfoParams(
      symbol: 'btc_usdt', // 测试币对（如：btc_usdt）
    );
  }

  /// 创建P2P买卖页面的测试参数
  MSXQuickBuyP2pTradingParams _createQuickBuyP2pTradingTestParams() {
    return MSXQuickBuyP2pTradingParams(
      index: 'sell', // 测试买卖类型（buy：买，sell：卖）
    );
  }

  /// 创建P2P订单详情页面的测试参数
  MSXP2pTradingDetailParams _createP2pTradingDetailTestParams() {
    return MSXP2pTradingDetailParams(
      id: '0', // 测试订单ID
    );
  }

  /// 显示成功提示
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// 显示错误提示
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
