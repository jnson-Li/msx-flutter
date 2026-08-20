import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_router/msx_generated_route_navigation.dart';
import 'package:msx/msx_router/msx_generated_typed_params.dart';
import 'package:msx/msx_router/msx_route_config_manager.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_routers_host.dart';

/// DevTool 路由测试组件
/// 专门为 DevTool 集成优化的路由测试页面
class MSXDevToolRouteTestWidget extends StatefulWidget {
  const MSXDevToolRouteTestWidget({super.key});

  @override
  State<MSXDevToolRouteTestWidget> createState() => MSX_DevToolRouteTestWidgetState();
}

class MSX_DevToolRouteTestWidgetState extends State<MSXDevToolRouteTestWidget> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _httpsUrlController = TextEditingController();
  List<MSXRouteDefinition> _routes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _urlController.dispose();
    _httpsUrlController.dispose();
    super.dispose();
  }

  /// 加载路由配置
  Future<void> _loadRoutes() async {
    try {
      await MSXRouteConfigManager.instance.loadConfig();
      setState(() {
        _routes = MSXRouteConfigManager.instance.routes.values.toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚀 路由测试'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildUrlTestCard(),
                  const SizedBox(height: 20),
                  _buildStatsCard(),
                  const SizedBox(height: 20),
                  _buildRoutesList(),
                ],
              ),
            ),
    );
  }

  /// 构建页面头部
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.route, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              const Text(
                '路由测试工具',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            '测试配置中的所有路由，支持类型安全的参数传递',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建URL测试卡片
  Widget _buildUrlTestCard() {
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
    // 从路由配置中动态生成快速URL列表
    final quickUrls = _routes.map((route) => route.urlExample).toList();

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
    // 根据路由配置动态匹配显示名称
    for (final route in _routes) {
      if (url.contains(route.path)) {
        return route.description;
      }
    }
    return '自定义';
  }

  /// 测试URL
  void _testUrl() {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      _showTestResult('请输入要测试的URL', false);
      return;
    }

    try {
      // 直接使用 MSXNativeRouteHandler 处理 URL
      MSXNativeRouteHandler.handleNativeUri(context, url);
      _showTestResult('成功处理 URL: $url', true);
      
      // 清空输入框
      _urlController.clear();
      
    } catch (e) {
      _showTestResult('URL 处理失败: $e', false);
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

  /// 构建统计卡片
  Widget _buildStatsCard() {
    final totalRoutes = _routes.length;
    final authRequiredRoutes = _routes.where((r) => r.authRequired).length;
    final modules = _routes.map((r) => r.module).toSet().length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('总路由数', totalRoutes.toString(), Icons.route),
          _buildStatItem('需要认证', authRequiredRoutes.toString(), Icons.security),
          _buildStatItem('模块数', modules.toString(), Icons.category),
        ],
      ),
    );
  }

  /// 构建统计项
  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.green.shade700, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.green.shade600,
          ),
        ),
      ],
    );
  }

  /// 构建路由列表
  Widget _buildRoutesList() {
    // 按模块分组
    final groupedRoutes = <String, List<MSXRouteDefinition>>{};
    for (final route in _routes) {
      groupedRoutes.putIfAbsent(route.module, () => []).add(route);
    }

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
        ...groupedRoutes.entries.map((entry) => _buildModuleSection(entry.key, entry.value)),
      ],
    );
  }

  /// 构建模块分组
  Widget _buildModuleSection(String module, List<MSXRouteDefinition> routes) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              module,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.orange.shade800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...routes.map((route) => _buildRouteCard(route)),
        ],
      ),
    );
  }

  /// 构建路由卡片
  Widget _buildRouteCard(MSXRouteDefinition route) {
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
                        route.description,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (route.authRequired)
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
                  route.path,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontFamily: 'monospace',
                  ),
                ),
                if (route.parameters.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '参数: ${route.parameters.keys.join(', ')}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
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
                    route.urlExample,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.blue.shade700,
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _testRoute(route),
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
          ),
        ],
      ),
    );
  }

  /// 测试路由
  void _testRoute(MSXRouteDefinition route) {
    try {
      // 直接使用 MSXNativeRouteHandler 处理路由的 URL
      MSXNativeRouteHandler.handleNativeUri(context, route.urlExample);
      _showTestResult('成功跳转到${route.description}', true);
    } catch (e) {
      _showTestResult('跳转失败: $e', false);
    }
  }

  /// 显示测试结果
  void _showTestResult(String message, bool isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }
} 