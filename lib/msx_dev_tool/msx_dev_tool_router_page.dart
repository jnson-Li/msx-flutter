import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:convert';

import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_dialog/msx_chart_setting_dialog.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_router/msx_generated_route_test_page.dart';
import 'package:msx/msx_router/msx_route_navigator.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:flutter_mana/flutter_mana.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';
import 'package:msx/msx_common/logger.dart';
/// png to base64
const _iconData =
    r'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';

final _routrtIconBytes = base64Decode(_iconData);

final _routrtIconImage = MemoryImage(_routrtIconBytes);

class MSXJCDevTestPage extends StatefulWidget implements ManaPluggable {
  const MSXJCDevTestPage({super.key});

  @override
  State<MSXJCDevTestPage> createState() => MSX_JCDevTestPageState();

  @override
  Widget? buildWidget(BuildContext? context) => this;

  @override
  String getLocalizedDisplayName(Locale locale) {
    return '自由门';
  }

  @override
  ImageProvider<Object> get iconImageProvider => _routrtIconImage;

  @override
  String get name => '自由门';

  @override
  void onTrigger() {}
}

class MSX_JCDevTestPageState extends State<MSXJCDevTestPage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();

  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 获取状态栏和安全区高度
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final safeAreaHeight = MediaQuery.of(context).padding.bottom;
    final availableHeight = MediaQuery.of(context).size.height - statusBarHeight - safeAreaHeight;
    
    return ManaFloatingWindow(
      name: widget.name,
      showModal: false,
      initialWidth: double.infinity,
      initialHeight: availableHeight,
      position: PositionType.bottom,
      drag: false,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blue.shade50.withValues(alpha: 0.8),
                Colors.indigo.shade50.withValues(alpha: 0.6),
                Colors.purple.shade50.withValues(alpha: 0.4),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            children: [
              // 页面标题
              _buildPageHeader(),
              const SizedBox(height: 32),
              
              // 主题切换组
              _buildSectionCard(
                title: '🎨 主题设置',
                icon: Icons.palette,
                color: Colors.orange,
                children: [
                  _buildActionTile(
                    icon: Icons.brightness_6,
                    title: '切换主题',
                    subtitle: '当前：${_getCurrentThemeText()}',
                    onTap: () => _showThemeSelector(context),
                    color: Colors.orange,
                  ),
                ],
              ),

              // 路由测试
              _buildSectionCard(
                title: '🔧 路由测试',
                icon: Icons.build,
                color: Colors.purple,
                children: [
                  _buildActionTile(
                    icon: Icons.route,
                    title: '🚀 路由测试页面',
                    subtitle: '测试路由跳转功能',
                    onTap: () => _openRouteTestPage(context),
                    color: Colors.purple,
                  ),
                ],
              ),
              
              // 交易功能组
              _buildSectionCard(
                title: '交易功能',
                icon: Icons.trending_up,
                color: Colors.green,
                children: [_buildTradingActions(context)],
              ),
              
              // 调试工具组
              _buildSectionCard(
                title: '🐛 调试工具',
                icon: Icons.bug_report,
                color: Colors.amber,
                children: [
                  _buildActionTile(
                    icon: Icons.error,
                    title: '测试崩溃',
                    subtitle: '模拟应用崩溃场景',
                    onTap: () {
                      final a = [];
                      a[0];
                    },
                    color: Colors.amber,
                  ),
                  _buildActionTile(
                    icon: Icons.message,
                    title: '显示 Alert',
                    subtitle: '测试对话框组件',
                    onTap: () {
                      ManaPluginManager.instance.setManaPluginManagerMainVisibility(false);
                      final navigatorContext = Global.navigatorKey.currentState?.context;
                      if (navigatorContext != null) {
                        showBasicDialog(
                          title: "这是标题",
                          content: "这是内容",
                          negativeText: "取消",
                          positiveText: "确认",
                          context: navigatorContext,
                        );
                      }
                    },
                    color: Colors.amber,
                  ),
                  _buildActionTile(
                    icon: Icons.settings,
                    title: 'ChartSettingDialog',
                    subtitle: '图表设置对话框',
                    onTap: () {
                      ManaPluginManager.instance.setManaPluginManagerMainVisibility(false);
                      final navigatorContext = Global.navigatorKey.currentState?.context;
                      if (navigatorContext != null) {
                        showChartSettingDialog(navigatorContext, marketType: MSXKlineMarketType.spot);
                      }
                    },
                    color: Colors.amber,
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建页面标题
  Widget _buildPageHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade600,
            Colors.indigo.shade600,
            Colors.purple.shade600,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.developer_mode,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🧪 开发调试工具',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '自由门 - 开发者专用功能集合',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建分组卡片
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 分组标题
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.15),
                  color.withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                                   Text(
                     title,
                     style: TextStyle(
                       color: color,
                       fontSize: 16,
                       fontWeight: FontWeight.bold,
                     ),
                   ),
              ],
            ),
          ),
          
          // 分组内容
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建操作项
  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: color.withValues(alpha: 0.15),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: color.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: color,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    color: color.withValues(alpha: 0.6),
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 币币交易、RWA 交易、行情和资产各自成排，小屏幕上改为纵排。
  Widget _buildTradingActions(BuildContext context) {
    // Mana 浮窗和 App 导航树是分开的，浮窗默认只加载 Mana 自己的文案。
    final navigatorContext = Global.navigatorKey.currentContext;
    final l10n = Localizations.of<Lt>(context, Lt) ??
        (navigatorContext == null
            ? null
            : Localizations.of<Lt>(navigatorContext, Lt));
    if (l10n == null) return const SizedBox.shrink();
    final showCryptoFutures =
        Global.channelConfigModel?.appConfig?.hideFutures == false;
    final style = OutlinedButton.styleFrom(
      foregroundColor: Colors.green.shade800,
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      side: BorderSide(color: Colors.green.shade200),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );

    Widget button(IconData icon, String title, VoidCallback open) {
      return OutlinedButton.icon(
        style: style,
        icon: Icon(icon, size: 18),
        label: Text(title),
        onPressed: () {
          ManaPluginManager.instance.setManaPluginManagerMainVisibility(false);
          open();
        },
      );
    }

    final rows = [
      [
        button(Icons.currency_exchange, l10n.home_spot, pushToSpotTrade),
        if (showCryptoFutures)
          button(Icons.show_chart, l10n.home_futures, pushToFuturesUsdMTrade),
      ],
      [
        button(Icons.candlestick_chart_outlined, l10n.home_rwa_spot,
            () => pushToSpotTrade(rwa: true)),
        button(Icons.stacked_line_chart, l10n.home_rwa_futures,
            pushToRwaFuturesTrade),
      ],
      [
        button(Icons.bar_chart_rounded, l10n.home_market, () {
          MSXRouteNavigator.pushWithUri('${MSXRouteScheme.baseUri}/market/spot');
        }),
        button(Icons.account_balance_wallet_outlined, l10n.home_finance, () {
          MSXRouteNavigator.pushWithUri(
              '${MSXRouteScheme.baseUri}/finance?index=overview');
        }),
      ],
    ];

    return LayoutBuilder(builder: (context, constraints) {
      const gap = 8.0;
      final minWidth = MediaQuery.textScalerOf(context).scale(14) * 8;
      final twoColumns = constraints.maxWidth >= minWidth * 2 + gap;
      final halfWidth = (constraints.maxWidth - gap) / 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          for (final row in rows)
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final action in row)
                  SizedBox(
                    width: twoColumns && row.length == 2
                        ? halfWidth
                        : constraints.maxWidth,
                    child: action,
                  ),
              ],
            ),
        ],
      );
    });
  }

  /// 使用全局导航器上下文进行返回操作
  void _popHybrid() {
    final navigatorContext = Global.navigatorKey.currentState?.context;
    if (navigatorContext != null) {
      if (navigatorContext.canPop()) {
        navigatorContext.pop();
      }
    } else {
      // 如果全局导航器不可用，尝试使用当前上下文
      try {
        context.popHybrid();
      } catch (e) {
      }
    }
  }

  /// 打开路由测试页面
  void _openRouteTestPage(BuildContext context) {
    ManaPluginManager.instance.setManaPluginManagerMainVisibility(false);
    final navigatorContext = Global.navigatorKey.currentState?.context;
    if (navigatorContext != null) {
      Navigator.of(navigatorContext).push(
        MSXPerformancePageRoute(
          builder: (context) => const MSXGeneratedRouteTestPage(),
        ),
      );
    } else {
      // 如果全局导航器不可用，尝试使用当前上下文
      try {
        Navigator.of(context).push(
          MSXPerformancePageRoute(
            builder: (context) => const MSXGeneratedRouteTestPage(),
          ),
        );
      } catch (e) {
        logger.e('打开路由测试页面失败:${e}');
        XCMToast.message('打开路由测试页面失败');
      }
    }
  }

  /// 获取当前主题文本
  String _getCurrentThemeText() {
    final currentTheme = MSXAppInfoManager().appInfo?.themeMode;
    switch (currentTheme) {
      case 'light':
        return '🌞 浅色模式';
      case 'dark':
        return '🌙 深色模式';
      default:
        return '🌞 浅色模式';
    }
  }

  /// 显示主题选择器
  void _showThemeSelector(BuildContext context) {
    final currentTheme = MSXAppInfoManager().appInfo?.themeMode ?? 'light';

    _switchTheme(currentTheme == 'light' ? "dark" : 'light', context);
  }

  /// 构建主题选项
  Widget _buildThemeOption(
    BuildContext context, {
    required String theme,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected 
                ? Colors.orange.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected 
                  ? Colors.orange
                  : Colors.grey.withValues(alpha: 0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Colors.orange
                      : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isSelected ? Icons.check : Icons.circle_outlined,
                  color: isSelected ? Colors.white : Colors.grey,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isSelected ? Colors.orange.shade700 : Colors.grey.shade700,
                        fontSize: 16,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 切换主题
  Future<void> _switchTheme(String newTheme, BuildContext context) async {
    try {
      // 尝试关闭对话框（如果存在的话）
      try {
        if (Navigator.canPop(context)) {
          Navigator.of(context).pop();
        }
      } catch (e) {
        // 忽略 Navigator 相关错误
      }
      
      // 显示加载提示
      XCMToast.message('正在切换主题...');
      
      // 调用原生端主题切换
      final repository = MSXHostAppRepository();
      await MSXAppThemeUtils().saveAppThemeToLocal(newTheme);
      repository.themeChanged(newTheme == 'light' ? 0 : 1);
      final appInfo = await MSXAppInfoUtils().getAppInfo();
      MSXRequest().appInfo = appInfo;
      
      // 刷新页面状态
      setState(() {});
      
      // 显示切换成功提示
      XCMToast.message('已切换到${_getThemeDisplayName(newTheme)}');
    } catch (e) {
      XCMToast.message('主题切换失败');
    }
  }

  /// 获取主题显示名称
  String _getThemeDisplayName(String theme) {
    switch (theme) {
      case 'light':
        return '🌞 浅色模式';
      case 'dark':
        return '🌙 深色模式';
      default:
        return '🌞 浅色模式';
    }
  }
}
