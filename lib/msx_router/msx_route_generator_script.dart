import 'dart:io';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart';
import 'package:msx/msx_router/msx_route_config_manager.dart';

/// 路由生成器脚本
/// 基于 routes_config.yaml 配置文件生成各种路由相关代码
class MSXRouteGeneratorScript {
  final MSXRouteConfigManager _configManager = MSXRouteConfigManager.instance;

  /// 只更新两种路由测试页的 HTTPS 示例，保留各页面现有布局和路由能力。
  /// 旧生成器的整页模板尚未包含当前 HTTPS 区域，不用它覆盖现有测试页面。
  Future<void> _refreshTestExamples() async {
    final qaWebOrigin = MSXLineSwitchEnv.test.defalutLineList.first.webBaseUrl;
    final exampleOrigin = RegExp(
      r'https?://[^/\s]+(?=/zh-CN/accounts/equity/open-account)',
    );
    for (final path in [
      'lib/msx_router/msx_generated_route_test_page.dart',
      'lib/msx_dev_tool/msx_dev_tool_route_test_widget.dart',
    ]) {
      final file = File(path);
      final current = await file.readAsString();
      final updated = current.replaceAll(
        exampleOrigin, qaWebOrigin,
      );
      if (updated != current) await file.writeAsString(updated);
    }
  }

  /// 生成所有路由定义
  Future<void> generateRouteDefinitions() async {
    try {
      // 生成路由枚举
      await _generateRouteEnums();
      
      // 生成强类型参数类
      await _generateTypedParams();
      
      // 生成路由参数解析器
      await _generateRouteParameterParser();
      
      // 生成路由文档
      await _generateRouteDocumentation();
      
      // 生成路由测试页面
      await _generateRouteTestPage();
      
    } catch (e) {
      rethrow;
    }
  }

  /// 生成路由枚举
  Future<void> _generateRouteEnums() async {
    await _configManager.loadConfig();
    final routes = _configManager.routes;
    final buffer = StringBuffer();
    
    buffer.writeln('/// 自动生成的路由枚举');
    buffer.writeln('/// 基于 routes_config.yaml 配置文件生成');
    buffer.writeln('enum MSXGeneratedRoutePaths {');
    
    for (final entry in routes.entries) {
      final enumName = _toEnumName(entry.key);
      buffer.writeln('  $enumName,');
    }
    
    buffer.writeln('}');
    buffer.writeln('');
    buffer.writeln('/// 路由路径扩展');
    buffer.writeln('extension MSXGeneratedRoutePathsExtension on MSXGeneratedRoutePaths {');
    buffer.writeln('  /// 获取路径');
    buffer.writeln('  String get path {');
    buffer.writeln('    switch (this) {');
    
    for (final entry in routes.entries) {
      final route = entry.value;
      final enumName = _toEnumName(entry.key);
      buffer.writeln('      case MSXGeneratedRoutePaths.$enumName:');
      buffer.writeln('        return \'${route.path}\';');
    }
    
    buffer.writeln('    }');
    buffer.writeln('  }');
    buffer.writeln('}');
    buffer.writeln('');
    buffer.writeln('/// 路由路径工具类');
    buffer.writeln('class MSXGeneratedRoutePathsUtils {');
    buffer.writeln('  /// 根据路径获取枚举值');
    buffer.writeln('  static MSXGeneratedRoutePaths? fromPath(String path) {');
    buffer.writeln('    try {');
    buffer.writeln('      return MSXGeneratedRoutePaths.values.firstWhere((e) => e.path == path);');
    buffer.writeln('    } catch (e) {');
    buffer.writeln('      return null;');
    buffer.writeln('    }');
    buffer.writeln('  }');
    buffer.writeln('}');
    
    await File('lib/router/generated_route_paths.dart').writeAsString(buffer.toString());
  }

  /// 生成强类型参数类
  Future<void> _generateTypedParams() async {
    await _configManager.loadConfig();
    final routes = _configManager.routes;
    final buffer = StringBuffer();
    
    buffer.writeln('/// 自动生成的强类型参数类');
    buffer.writeln('/// 基于 routes_config.yaml 配置文件生成');
    buffer.writeln('');
    
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      final className = _toClassName(routeKey);
      
      if (route.parameters.isEmpty) continue;
      
      buffer.writeln('/// ${route.description}参数');
      buffer.writeln('class ${className}Params {');
      
      // 生成参数字段
      for (final paramEntry in route.parameters.entries) {
        final paramName = paramEntry.key;
        final param = paramEntry.value;
        final fieldName = _toFieldName(paramName);
        final dartType = _getDartType(param.type);
        final nullable = param.required ? '' : '?';
        
        buffer.writeln('  final $dartType$nullable $fieldName;');
      }
      
      buffer.writeln('');
      buffer.writeln('  const ${className}Params({');
      
      // 生成构造函数参数
      for (final paramEntry in route.parameters.entries) {
        final paramName = paramEntry.key;
        final param = paramEntry.value;
        final fieldName = _toFieldName(paramName);
        
        if (param.required) {
          buffer.writeln('    required this.$fieldName,');
        } else {
          buffer.writeln('    this.$fieldName,');
        }
      }
      
      buffer.writeln('  });');
      buffer.writeln('');
      
      // 生成toMap方法
      buffer.writeln('  Map<String, dynamic> toMap() {');
      buffer.writeln('    return {');
      for (final paramEntry in route.parameters.entries) {
        final paramName = paramEntry.key;
        final fieldName = _toFieldName(paramName);
        buffer.writeln('      \'$paramName\': $fieldName,');
      }
      buffer.writeln('    };');
      buffer.writeln('  }');
      buffer.writeln('');
      
      // 生成fromMap方法
      buffer.writeln('  factory ${className}Params.fromMap(Map<String, dynamic> map) {');
      buffer.writeln('    return ${className}Params(');
      for (final paramEntry in route.parameters.entries) {
        final paramName = paramEntry.key;
        final param = paramEntry.value;
        final fieldName = _toFieldName(paramName);
        final dartType = _getDartType(param.type);
        final nullable = param.required ? '' : '?';
        
        if (param.required) {
          buffer.writeln('      $fieldName: map[\'$paramName\'] as $dartType,');
        } else {
          buffer.writeln('      $fieldName: map[\'$paramName\'] as $dartType$nullable,');
        }
      }
      buffer.writeln('    );');
      buffer.writeln('  }');
      buffer.writeln('}');
      buffer.writeln('');
    }
    
    await File('lib/router/generated_typed_params.dart').writeAsString(buffer.toString());
  }

  /// 生成路由文档
  Future<void> _generateRouteDocumentation() async {
    await _configManager.loadConfig();
    final buffer = StringBuffer();
    
    buffer.writeln('# 路由文档');
    buffer.writeln('');
    buffer.writeln('本文档基于 `routes_config.yaml` 配置文件自动生成');
    buffer.writeln('');
    buffer.writeln('## 路由列表');
    buffer.writeln('');
    
    // 按模块分组
    final modules = _configManager.modules.toList()..sort();
    
    for (final module in modules) {
      buffer.writeln('### $module');
      buffer.writeln('');
      
      final moduleRoutes = _configManager.getRoutesByModule(module);
      for (final route in moduleRoutes) {
        buffer.writeln('#### ${route.description}');
        buffer.writeln('');
        buffer.writeln('- **路由键**: `${route.key}`');
        buffer.writeln('- **路径**: `${route.path}`');
        buffer.writeln('- **模块**: `${route.module}`');
        buffer.writeln('- **版本**: `${route.version}`');
        buffer.writeln('- **添加时间**: `${route.addedTime}`');
        buffer.writeln('- **需要认证**: ${route.authRequired ? '是' : '否'}');
        buffer.writeln('- **示例URL**: `${route.urlExample}`');
        
        if (route.parameters.isNotEmpty) {
          buffer.writeln('');
          buffer.writeln('**参数**:');
          buffer.writeln('');
          buffer.writeln('| 参数名 | 类型 | 必填 | 默认值 | 描述 |');
          buffer.writeln('|--------|------|------|--------|------|');
          
          for (final paramEntry in route.parameters.entries) {
            final paramName = paramEntry.key;
            final param = paramEntry.value;
            final defaultValue = param.defaultValue ?? '-';
            buffer.writeln('| $paramName | ${param.type} | ${param.required ? '是' : '否'} | $defaultValue | ${param.description} |');
          }
        }
        
        buffer.writeln('');
        buffer.writeln('---');
        buffer.writeln('');
      }
    }
    
    await File('lib/msx_router/路由清单.md').writeAsString(buffer.toString());
  }



  /// 生成路由参数解析器
  Future<void> _generateRouteParameterParser() async {
    await _configManager.loadConfig();
    final routes = _configManager.routes;
    final buffer = StringBuffer();
    
    buffer.writeln('import \'package:go_router/go_router.dart\';');
    buffer.writeln('import \'generated_typed_params.dart\';');
    buffer.writeln('import \'generated_route_paths.dart\';');
    buffer.writeln('');
    buffer.writeln('/// 路由参数解析器');
    buffer.writeln('/// 提供从查询参数到强类型参数的转换API，无需参数校验');
    buffer.writeln('class MSXRouteParameterParser {');
    buffer.writeln('');
    
    // 为每个有参数的路由生成解析方法
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      
      if (route.parameters.isEmpty) continue;
      
      final className = _toClassName(routeKey);
      final methodName = 'parse${className}Params';
      
      buffer.writeln('  /// 解析${route.description}参数');
      buffer.writeln('  static $className\Params $methodName(GoRouterState state) {');
      buffer.writeln('    final params = state.queryParams;');
      buffer.writeln('    return $className\Params(');
      
      for (final paramEntry in route.parameters.entries) {
        final paramName = paramEntry.key;
        final param = paramEntry.value;
        final fieldName = _toFieldName(paramName);
        
        if (param.type.toLowerCase() == 'int') {
          buffer.writeln('      $fieldName: params[\'$paramName\'] != null ? int.tryParse(params[\'$paramName\']!) : null,');
        } else if (param.type.toLowerCase() == 'double') {
          buffer.writeln('      $fieldName: params[\'$paramName\'] != null ? double.tryParse(params[\'$paramName\']!) : null,');
        } else if (param.type.toLowerCase() == 'bool') {
          buffer.writeln('      $fieldName: params[\'$paramName\'] != null ? params[\'$paramName\']!.toLowerCase() == \'true\' : null,');
        } else {
          if (param.required) {
            buffer.writeln('      $fieldName: params[\'$paramName\'] ?? \'\',');
          } else {
            buffer.writeln('      $fieldName: params[\'$paramName\'],');
          }
        }
      }
      
      buffer.writeln('    );');
      buffer.writeln('  }');
      buffer.writeln('');
    }
    
    // 生成通用解析方法
    buffer.writeln('  /// 通用解析方法 - 根据路由路径解析参数');
    buffer.writeln('  static dynamic parseParamsByPath(String path, GoRouterState state) {');
    buffer.writeln('    switch (path) {');
    
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      
      if (route.parameters.isEmpty) continue;
      
      final className = _toClassName(routeKey);
      final methodName = 'parse${className}Params';
      
      buffer.writeln('      case \'${route.path}\':');
      buffer.writeln('        return $methodName(state);');
    }
    
    buffer.writeln('      default:');
    buffer.writeln('        return null;');
    buffer.writeln('    }');
    buffer.writeln('  }');
    buffer.writeln('');
    
    // 生成使用枚举路径的解析方法
    buffer.writeln('  /// 使用枚举路径解析参数');
    buffer.writeln('  static dynamic parseParamsByEnum(MSXGeneratedRoutePaths routePath, GoRouterState state) {');
    buffer.writeln('    return parseParamsByPath(routePath.path, state);');
    buffer.writeln('  }');
    buffer.writeln('}');
    
    await File('lib/router/generated_route_parameter_parser.dart').writeAsString(buffer.toString());
  }

  /// 生成路由跳转方案
  Future<void> _generateRouteNavigation() async {
    await _configManager.loadConfig();
    final routes = _configManager.routes;
    final buffer = StringBuffer();
    
    buffer.writeln('import \'package:flutter/material.dart\';');
    buffer.writeln('import \'package:go_router/go_router.dart\';');
    buffer.writeln('import \'generated_route_paths.dart\';');
    buffer.writeln('import \'generated_typed_params.dart\';');
    buffer.writeln('');
    buffer.writeln('/// 自动生成的路由跳转方案');
    buffer.writeln('/// 基于 routes_config.yaml 配置文件生成');
    buffer.writeln('class MSXGeneratedRouteNavigation {');
    buffer.writeln('');
    
    // 为每个路由生成跳转方法
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      final className = _toClassName(routeKey);
      
      if (route.parameters.isEmpty) {
        // 无参数的路由
        buffer.writeln('  /// 跳转到${route.description}');
        buffer.writeln('  static void navigateTo${className}(BuildContext context) {');
        buffer.writeln('    context.push(MSXGeneratedRoutePaths.${className}.path);');
        buffer.writeln('  }');
        buffer.writeln('');
      } else {
        // 有参数的路由
        buffer.writeln('  /// 跳转到${route.description}');
        buffer.writeln('  static void navigateTo${className}(BuildContext context, $className\Params params) {');
        buffer.writeln('    final queryString = _buildQueryString(params.toMap());');
        buffer.writeln('    final path = \'${route.path}\$queryString\';');
        buffer.writeln('    context.push(path);');
        buffer.writeln('  }');
        buffer.writeln('');
      }
    }
    
    // 生成构建查询字符串的辅助方法
    buffer.writeln('  /// 构建查询字符串');
    buffer.writeln('  static String _buildQueryString(Map<String, dynamic> params) {');
    buffer.writeln('    if (params.isEmpty) return \'\';');
    buffer.writeln('    final queryParams = <String>[];');
    buffer.writeln('    for (final entry in params.entries) {');
    buffer.writeln('      if (entry.value != null) {');
    buffer.writeln('        queryParams.add(\'\${entry.key}=\${entry.value}\');');
    buffer.writeln('      }');
    buffer.writeln('    }');
    buffer.writeln('    return queryParams.isEmpty ? \'\' : \'?\${queryParams.join(\'&\')}\';');
    buffer.writeln('  }');
    buffer.writeln('}');
    
    await File('lib/router/generated_route_navigation.dart').writeAsString(buffer.toString());
  }

  /// 生成路由测试页面
  Future<void> _generateRouteTestPage() async {
    await _configManager.loadConfig();
    final routes = _configManager.routes;
    final buffer = StringBuffer();
    
    buffer.writeln('import \'package:flutter/material.dart\';');
    buffer.writeln('import \'generated_route_navigation.dart\';');
    buffer.writeln('import \'generated_typed_params.dart\';');
    buffer.writeln('import \'native_route_handler.dart\';');
    buffer.writeln('');
    buffer.writeln('/// 自动生成的路由测试页面');
    buffer.writeln('/// 用于测试配置中的所有路由');
    buffer.writeln('class MSXGeneratedRouteTestPage extends StatefulWidget {');
    buffer.writeln('  const MSXGeneratedRouteTestPage({super.key});');
    buffer.writeln('');
    buffer.writeln('  @override');
    buffer.writeln('  State<MSXGeneratedRouteTestPage> createState() => MSX_GeneratedRouteTestPageState();');
    buffer.writeln('}');
    buffer.writeln('');
    buffer.writeln('class MSX_GeneratedRouteTestPageState extends State<MSXGeneratedRouteTestPage> {');
    buffer.writeln('  final ScrollController _scrollController = ScrollController();');
    buffer.writeln('  final TextEditingController _urlController = TextEditingController();');
    buffer.writeln('');
    buffer.writeln('  @override');
    buffer.writeln('  void dispose() {');
    buffer.writeln('    _scrollController.dispose();');
    buffer.writeln('    _urlController.dispose();');
    buffer.writeln('    super.dispose();');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  @override');
    buffer.writeln('  Widget build(BuildContext context) {');
    buffer.writeln('    return Scaffold(');
    buffer.writeln('      appBar: AppBar(');
    buffer.writeln('        title: const Text(\'路由测试页面\'),');
    buffer.writeln('        backgroundColor: Colors.blue,');
    buffer.writeln('        foregroundColor: Colors.white,');
    buffer.writeln('      ),');
    buffer.writeln('      body: SingleChildScrollView(');
    buffer.writeln('        controller: _scrollController,');
    buffer.writeln('        padding: const EdgeInsets.all(16.0),');
    buffer.writeln('        child: Column(');
    buffer.writeln('          crossAxisAlignment: CrossAxisAlignment.stretch,');
    buffer.writeln('          children: [');
    buffer.writeln('            const Text(');
    buffer.writeln('              \'路由测试页面\',');
    buffer.writeln('              style: TextStyle(');
    buffer.writeln('                fontSize: 24,');
    buffer.writeln('                fontWeight: FontWeight.bold,');
    buffer.writeln('              ),');
    buffer.writeln('            ),');
    buffer.writeln('            const SizedBox(height: 20),');
    buffer.writeln('            _buildUrlTestSection(),');
    buffer.writeln('            const SizedBox(height: 20),');
    buffer.writeln('            _buildRoutesList(),');
    buffer.writeln('            const SizedBox(height: 20),');
    buffer.writeln('          ],');
    buffer.writeln('        ),');
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    
    // 添加URL测试相关方法
    buffer.writeln('  /// 构建URL测试区域');
    buffer.writeln('  Widget _buildUrlTestSection() {');
    buffer.writeln('    return Container(');
    buffer.writeln('      padding: const EdgeInsets.all(16),');
    buffer.writeln('      decoration: BoxDecoration(');
    buffer.writeln('        color: Colors.purple.shade50,');
    buffer.writeln('        borderRadius: BorderRadius.circular(12),');
    buffer.writeln('        border: Border.all(color: Colors.purple.shade200),');
    buffer.writeln('      ),');
    buffer.writeln('      child: Column(');
    buffer.writeln('        crossAxisAlignment: CrossAxisAlignment.start,');
    buffer.writeln('        children: [');
    buffer.writeln('          Row(');
    buffer.writeln('            children: [');
    buffer.writeln('              Icon(Icons.link, color: Colors.purple.shade700),');
    buffer.writeln('              const SizedBox(width: 8),');
    buffer.writeln('              const Text(');
    buffer.writeln('                \'URL 直接测试\',');
    buffer.writeln('                style: TextStyle(');
    buffer.writeln('                  fontSize: 18,');
    buffer.writeln('                  fontWeight: FontWeight.bold,');
    buffer.writeln('                  color: Colors.purple,');
    buffer.writeln('                ),');
    buffer.writeln('              ),');
    buffer.writeln('            ],');
    buffer.writeln('          ),');
    buffer.writeln('          const SizedBox(height: 12),');
    buffer.writeln('          _buildUrlTestInput(),');
    buffer.writeln('          const SizedBox(height: 12),');
    buffer.writeln('          _buildQuickUrlButtons(),');
    buffer.writeln('        ],');
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 构建URL输入框');
    buffer.writeln('  Widget _buildUrlTestInput() {');
    buffer.writeln('    return Column(');
    buffer.writeln('      crossAxisAlignment: CrossAxisAlignment.start,');
    buffer.writeln('      children: [');
    buffer.writeln('        const Text(');
    buffer.writeln('          \'输入要测试的URL:\',');
    buffer.writeln('          style: TextStyle(');
    buffer.writeln('            fontSize: 14,');
    buffer.writeln('            fontWeight: FontWeight.w500,');
    buffer.writeln('          ),');
    buffer.writeln('        ),');
    buffer.writeln('        const SizedBox(height: 8),');
    buffer.writeln('        Row(');
    buffer.writeln('          children: [');
    buffer.writeln('            Expanded(');
    buffer.writeln('              child: TextField(');
    buffer.writeln('                controller: _urlController,');
    buffer.writeln('                decoration: InputDecoration(');
    buffer.writeln('                  hintText: \'msxpro://app.com/wallets/funding-records?index=Withdraw\',');
    buffer.writeln('                  border: OutlineInputBorder(');
    buffer.writeln('                    borderRadius: BorderRadius.circular(8),');
    buffer.writeln('                  ),');
    buffer.writeln('                  contentPadding: const EdgeInsets.symmetric(');
    buffer.writeln('                    horizontal: 12,');
    buffer.writeln('                    vertical: 8,');
    buffer.writeln('                  ),');
    buffer.writeln('                ),');
    buffer.writeln('                style: const TextStyle(');
    buffer.writeln('                  fontSize: 12,');
    buffer.writeln('                  fontFamily: \'monospace\',');
    buffer.writeln('                ),');
    buffer.writeln('              ),');
    buffer.writeln('            ),');
    buffer.writeln('            const SizedBox(width: 8),');
    buffer.writeln('            ElevatedButton(');
    buffer.writeln('              onPressed: _testUrl,');
    buffer.writeln('              style: ElevatedButton.styleFrom(');
    buffer.writeln('                backgroundColor: Colors.purple,');
    buffer.writeln('                foregroundColor: Colors.white,');
    buffer.writeln('                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),');
    buffer.writeln('              ),');
    buffer.writeln('              child: const Text(\'测试\'),');
    buffer.writeln('            ),');
    buffer.writeln('          ],');
    buffer.writeln('        ),');
    buffer.writeln('      ],');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 构建快速URL按钮');
    buffer.writeln('  Widget _buildQuickUrlButtons() {');
    buffer.writeln('    final quickUrls = [');
    
    // 从配置中生成快速URL列表
    for (final entry in routes.entries) {
      final route = entry.value;
      buffer.writeln('      \'${route.urlExample}\',');
    }
    
    buffer.writeln('    ];');
    buffer.writeln('');
    buffer.writeln('    return Column(');
    buffer.writeln('      crossAxisAlignment: CrossAxisAlignment.start,');
    buffer.writeln('      children: [');
    buffer.writeln('        const Text(');
    buffer.writeln('          \'快速测试:\',');
    buffer.writeln('          style: TextStyle(');
    buffer.writeln('            fontSize: 14,');
    buffer.writeln('            fontWeight: FontWeight.w500,');
    buffer.writeln('          ),');
    buffer.writeln('        ),');
    buffer.writeln('        const SizedBox(height: 8),');
    buffer.writeln('        Wrap(');
    buffer.writeln('          spacing: 8,');
    buffer.writeln('          runSpacing: 8,');
    buffer.writeln('          children: quickUrls.map((url) => _buildQuickUrlButton(url)).toList(),');
    buffer.writeln('        ),');
    buffer.writeln('      ],');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 构建快速URL按钮');
    buffer.writeln('  Widget _buildQuickUrlButton(String url) {');
    buffer.writeln('    return InkWell(');
    buffer.writeln('      onTap: () {');
    buffer.writeln('        _urlController.text = url;');
    buffer.writeln('        _testUrl();');
    buffer.writeln('      },');
    buffer.writeln('      child: Container(');
    buffer.writeln('        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),');
    buffer.writeln('        decoration: BoxDecoration(');
    buffer.writeln('          color: Colors.purple.shade100,');
    buffer.writeln('          borderRadius: BorderRadius.circular(16),');
    buffer.writeln('          border: Border.all(color: Colors.purple.shade300),');
    buffer.writeln('        ),');
    buffer.writeln('        child: Text(');
    buffer.writeln('          _getUrlDisplayName(url),');
    buffer.writeln('          style: TextStyle(');
    buffer.writeln('            fontSize: 11,');
    buffer.writeln('            color: Colors.purple.shade700,');
    buffer.writeln('            fontFamily: \'monospace\',');
    buffer.writeln('          ),');
    buffer.writeln('        ),');
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 获取URL显示名称');
    buffer.writeln('  String _getUrlDisplayName(String url) {');
    
    // 为每个路由生成URL显示名称逻辑
    for (final entry in routes.entries) {
      final route = entry.value;
      buffer.writeln('    if (url.contains(\'${route.path}\')) return \'${route.description}\';');
    }
    
    buffer.writeln('    return \'自定义\';');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 测试URL');
    buffer.writeln('  void _testUrl() {');
    buffer.writeln('    final url = _urlController.text.trim();');
    buffer.writeln('    if (url.isEmpty) {');
    buffer.writeln('      _showErrorSnackBar(\'请输入要测试的URL\');');
    buffer.writeln('      return;');
    buffer.writeln('    }');
    buffer.writeln('');
    buffer.writeln('    try {');
    buffer.writeln('      // 直接使用 MSXNativeRouteHandler 处理 URL');
    buffer.writeln('      MSXNativeRouteHandler.handleNativeUri(context, url);');
    buffer.writeln('      _showSuccessSnackBar(\'成功处理 URL: \$url\');');
    buffer.writeln('    } catch (e) {');
    buffer.writeln('      _showErrorSnackBar(\'URL 处理失败: \$e\');');
    buffer.writeln('    }');
    buffer.writeln('  }');
    buffer.writeln('');
    
    // 添加路由列表方法
    buffer.writeln('  /// 构建路由列表');
    buffer.writeln('  Widget _buildRoutesList() {');
    buffer.writeln('    return Column(');
    buffer.writeln('      crossAxisAlignment: CrossAxisAlignment.start,');
    buffer.writeln('      children: [');
    buffer.writeln('        const Text(');
    buffer.writeln('          \'路由列表\',');
    buffer.writeln('          style: TextStyle(');
    buffer.writeln('            fontSize: 18,');
    buffer.writeln('            fontWeight: FontWeight.bold,');
    buffer.writeln('          ),');
    buffer.writeln('        ),');
    buffer.writeln('        const SizedBox(height: 12),');
    buffer.writeln('        ..._getAllRoutes().map((route) => _buildRouteCard(route)),');
    buffer.writeln('      ],');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 获取所有路由');
    buffer.writeln('  List<Map<String, dynamic>> _getAllRoutes() {');
    buffer.writeln('    return [');
    
    // 为每个路由生成路由信息
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      buffer.writeln('      {');
      buffer.writeln('        \'key\': \'$routeKey\',');
      buffer.writeln('        \'path\': \'${route.path}\',');
      buffer.writeln('        \'description\': \'${route.description}\',');
      buffer.writeln('        \'module\': \'${route.module}\',');
      buffer.writeln('        \'urlExample\': \'${route.urlExample}\',');
      buffer.writeln('        \'authRequired\': ${route.authRequired},');
      buffer.writeln('        \'parameters\': ${route.parameters.length},');
      buffer.writeln('      },');
    }
    
    buffer.writeln('    ];');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 构建路由卡片');
    buffer.writeln('  Widget _buildRouteCard(Map<String, dynamic> route) {');
    buffer.writeln('    return Container(');
    buffer.writeln('      margin: const EdgeInsets.only(bottom: 8),');
    buffer.writeln('      decoration: BoxDecoration(');
    buffer.writeln('        color: Colors.white,');
    buffer.writeln('        borderRadius: BorderRadius.circular(8),');
    buffer.writeln('        border: Border.all(color: Colors.grey.shade300),');
    buffer.writeln('        boxShadow: [');
    buffer.writeln('          BoxShadow(');
    buffer.writeln('            color: Colors.grey.shade200,');
    buffer.writeln('            blurRadius: 2,');
    buffer.writeln('            offset: const Offset(0, 1),');
    buffer.writeln('          ),');
    buffer.writeln('        ],');
    buffer.writeln('      ),');
    buffer.writeln('      child: Column(');
    buffer.writeln('        crossAxisAlignment: CrossAxisAlignment.start,');
    buffer.writeln('        children: [');
    buffer.writeln('          Container(');
    buffer.writeln('            padding: const EdgeInsets.all(12),');
    buffer.writeln('            child: Column(');
    buffer.writeln('              crossAxisAlignment: CrossAxisAlignment.start,');
    buffer.writeln('              children: [');
    buffer.writeln('                Row(');
    buffer.writeln('                  children: [');
    buffer.writeln('                    Expanded(');
    buffer.writeln('                      child: Text(');
    buffer.writeln('                        route[\'description\'],');
    buffer.writeln('                        style: const TextStyle(');
    buffer.writeln('                          fontSize: 16,');
    buffer.writeln('                          fontWeight: FontWeight.bold,');
    buffer.writeln('                        ),');
    buffer.writeln('                      ),');
    buffer.writeln('                    ),');
    buffer.writeln('                    if (route[\'authRequired\'] == true)');
    buffer.writeln('                      Container(');
    buffer.writeln('                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),');
    buffer.writeln('                        decoration: BoxDecoration(');
    buffer.writeln('                          color: Colors.red.shade100,');
    buffer.writeln('                          borderRadius: BorderRadius.circular(4),');
    buffer.writeln('                        ),');
    buffer.writeln('                        child: Text(');
    buffer.writeln('                          \'认证\',');
    buffer.writeln('                          style: TextStyle(');
    buffer.writeln('                            fontSize: 10,');
    buffer.writeln('                            color: Colors.red.shade700,');
    buffer.writeln('                          ),');
    buffer.writeln('                        ),');
    buffer.writeln('                      ),');
    buffer.writeln('                  ],');
    buffer.writeln('                ),');
    buffer.writeln('                const SizedBox(height: 4),');
    buffer.writeln('                Text(');
    buffer.writeln('                  route[\'path\'],');
    buffer.writeln('                  style: TextStyle(');
    buffer.writeln('                    fontSize: 12,');
    buffer.writeln('                    color: Colors.grey.shade600,');
    buffer.writeln('                    fontFamily: \'monospace\',');
    buffer.writeln('                  ),');
    buffer.writeln('                ),');
    buffer.writeln('                const SizedBox(height: 4),');
    buffer.writeln('                Text(');
    buffer.writeln('                  \'模块: \${route[\'module\']} | 参数: \${route[\'parameters\']}\',');
    buffer.writeln('                  style: TextStyle(');
    buffer.writeln('                    fontSize: 11,');
    buffer.writeln('                    color: Colors.grey.shade500,');
    buffer.writeln('                  ),');
    buffer.writeln('                ),');
    buffer.writeln('              ],');
    buffer.writeln('            ),');
    buffer.writeln('          ),');
    buffer.writeln('          Container(');
    buffer.writeln('            width: double.infinity,');
    buffer.writeln('            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),');
    buffer.writeln('            decoration: BoxDecoration(');
    buffer.writeln('              color: Colors.blue.shade50,');
    buffer.writeln('              borderRadius: const BorderRadius.only(');
    buffer.writeln('                bottomLeft: Radius.circular(8),');
    buffer.writeln('                bottomRight: Radius.circular(8),');
    buffer.writeln('              ),');
    buffer.writeln('            ),');
    buffer.writeln('            child: Row(');
    buffer.writeln('              children: [');
    buffer.writeln('                Expanded(');
    buffer.writeln('                  child: Text(');
    buffer.writeln('                    route[\'urlExample\'],');
    buffer.writeln('                    style: TextStyle(');
    buffer.writeln('                      fontSize: 10,');
    buffer.writeln('                      color: Colors.blue.shade700,');
    buffer.writeln('                      fontFamily: \'monospace\',');
    buffer.writeln('                    ),');
    buffer.writeln('                    overflow: TextOverflow.ellipsis,');
    buffer.writeln('                  ),');
    buffer.writeln('                ),');
    buffer.writeln('                const SizedBox(width: 8),');
    buffer.writeln('                Row(');
    buffer.writeln('                  children: [');
    buffer.writeln('                    ElevatedButton(');
    buffer.writeln('                      onPressed: () => _testRouteByKey(route[\'key\']),');
    buffer.writeln('                      style: ElevatedButton.styleFrom(');
    buffer.writeln('                        backgroundColor: Colors.blue,');
    buffer.writeln('                        foregroundColor: Colors.white,');
    buffer.writeln('                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),');
    buffer.writeln('                        textStyle: const TextStyle(fontSize: 12),');
    buffer.writeln('                      ),');
    buffer.writeln('                      child: const Text(\'测试\'),');
    buffer.writeln('                    ),');
    buffer.writeln('                  ],');
    buffer.writeln('                ),');
    buffer.writeln('              ],');
    buffer.writeln('            ),');
    buffer.writeln('          ),');
    buffer.writeln('        ],');
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 根据路由键测试路由');
    buffer.writeln('  void _testRouteByKey(String routeKey) {');
    buffer.writeln('    switch (routeKey) {');
    
    // 为每个路由生成测试方法调用
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final className = _toClassName(routeKey);
      buffer.writeln('      case \'$routeKey\':');
      buffer.writeln('        _test${className}Route(context);');
      buffer.writeln('        break;');
    }
    
    buffer.writeln('      default:');
    buffer.writeln('        _showErrorSnackBar(\'未找到路由: \$routeKey\');');
    buffer.writeln('    }');
    buffer.writeln('  }');
    buffer.writeln('');

    
    // 为每个路由生成测试方法
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      final className = _toClassName(routeKey);
      
      buffer.writeln('  /// 测试${route.description}');
      buffer.writeln('  void _test${className}Route(BuildContext context) {');
      
      if (route.parameters.isEmpty) {
        // 无参数的路由
        buffer.writeln('    try {');
        buffer.writeln('      MSXGeneratedRouteNavigation.navigateTo${className}(context);');
        buffer.writeln('      _showSuccessSnackBar(\'成功跳转到${route.description}\');');
        buffer.writeln('    } catch (e) {');
        buffer.writeln('      _showErrorSnackBar(\'跳转失败: \$e\');');
        buffer.writeln('    }');
      } else {
        // 有参数的路由
        buffer.writeln('    try {');
        buffer.writeln('      // 创建测试参数');
        buffer.writeln('      final params = _create${className}TestParams();');
        buffer.writeln('      MSXGeneratedRouteNavigation.navigateTo${className}(context, params);');
        buffer.writeln('      _showSuccessSnackBar(\'成功跳转到${route.description}\');');
        buffer.writeln('    } catch (e) {');
        buffer.writeln('      _showErrorSnackBar(\'跳转失败: \$e\');');
        buffer.writeln('    }');
      }
      
      buffer.writeln('  }');
      buffer.writeln('');
    }
    
    // 为有参数的路由生成参数创建方法
    for (final entry in routes.entries) {
      final routeKey = entry.key;
      final route = entry.value;
      final className = _toClassName(routeKey);
      
      if (route.parameters.isNotEmpty) {
        buffer.writeln('  /// 创建${route.description}的测试参数');
        buffer.writeln('  $className\Params _create${className}TestParams() {');
        buffer.writeln('    return $className\Params(');
        
        // 解析示例链接中的参数
        final exampleParams = _parseExampleUrl(route.urlExample);
        
        for (final paramEntry in route.parameters.entries) {
          final paramName = paramEntry.key;
          final param = paramEntry.value;
          final fieldName = _toFieldName(paramName);
          
          // 从示例链接中获取参数值，如果没有则使用默认值
          final exampleValue = exampleParams[paramName];
          
          if (param.type.toLowerCase() == 'int') {
            final value = exampleValue != null ? int.tryParse(exampleValue) ?? 1 : 1;
            buffer.writeln('      $fieldName: $value, // 测试${param.description}');
          } else if (param.type.toLowerCase() == 'double') {
            final value = exampleValue != null ? double.tryParse(exampleValue) ?? 1.0 : 1.0;
            buffer.writeln('      $fieldName: $value, // 测试${param.description}');
          } else if (param.type.toLowerCase() == 'bool') {
            final value = exampleValue != null ? exampleValue.toLowerCase() == 'true' : true;
            buffer.writeln('      $fieldName: $value, // 测试${param.description}');
          } else {
            final value = exampleValue ?? 'test_$paramName';
            buffer.writeln('      $fieldName: \'$value\', // 测试${param.description}');
          }
        }
        
        buffer.writeln('    );');
        buffer.writeln('  }');
        buffer.writeln('');
      }
    }
    

    buffer.writeln('  /// 显示成功提示');
    buffer.writeln('  void _showSuccessSnackBar(String message) {');
    buffer.writeln('    ScaffoldMessenger.of(context).showSnackBar(');
    buffer.writeln('      SnackBar(');
    buffer.writeln('        content: Text(message),');
    buffer.writeln('        backgroundColor: Colors.green,');
    buffer.writeln('        duration: const Duration(seconds: 2),');
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('');
    buffer.writeln('  /// 显示错误提示');
    buffer.writeln('  void _showErrorSnackBar(String message) {');
    buffer.writeln('    ScaffoldMessenger.of(context).showSnackBar(');
    buffer.writeln('      SnackBar(');
    buffer.writeln('        content: Text(message),');
    buffer.writeln('        backgroundColor: Colors.red,');
    buffer.writeln('        duration: const Duration(seconds: 3),');
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('}');
    
    await File('lib/router/generated_route_test_page.dart').writeAsString(buffer.toString());
  }





  /// 工具方法：转换为枚举名
  String _toEnumName(String key) {
    return key.split('_').map((part) => part[0].toUpperCase() + part.substring(1)).join();
  }

  /// 工具方法：转换为类名
  String _toClassName(String key) {
    return key.split('_').map((part) => part[0].toUpperCase() + part.substring(1)).join();
  }

  /// 工具方法：转换为字段名
  String _toFieldName(String paramName) {
    return paramName;
  }

  /// 工具方法：获取Dart类型
  String _getDartType(String yamlType) {
    switch (yamlType.toLowerCase()) {
      case 'int':
        return 'int';
      case 'double':
        return 'double';
      case 'bool':
        return 'bool';
      case 'string':
      default:
        return 'String';
    }
  }

  /// 解析示例链接中的参数
  Map<String, String> _parseExampleUrl(String urlExample) {
    final params = <String, String>{};
    try {
      final uri = Uri.parse(urlExample);
      params.addAll(uri.queryParameters);
    } catch (e) {
      // 如果解析失败，返回空Map
    }
    return params;
  }
}

/// 主函数，用于命令行执行
void main(List<String> args) async {
  final generator = MSXRouteGeneratorScript();
  
  if (args.isEmpty) {
    // 生成所有
    await generator.generateRouteDefinitions();
  } else {
    // 根据参数生成特定部分
    final command = args[0];
    switch (command) {
      case 'partner-route':
        // 入口迁移脚本位于开发工具目录，可使用已有的 YAML 开发依赖。
        final result = await Process.run(Platform.resolvedExecutable, [
          'run',
          'tool/sync_super_partner_route.dart',
          if (args.contains('--check')) '--check',
        ]);
        stdout.write(result.stdout);
        stderr.write(result.stderr);
        if (result.exitCode != 0) {
          throw ProcessException(Platform.resolvedExecutable, [],
              '超级合伙人路由生成失败', result.exitCode);
        }
        break;
      case 'test-examples':
        await generator._refreshTestExamples();
        break;
      case 'enums':
        await generator._generateRouteEnums();
        break;
      case 'typed-params':
        await generator._generateTypedParams();
        break;
      case 'docs':
        await generator._generateRouteDocumentation();
        break;
      case 'parameter-parser':
        await generator._generateRouteParameterParser();
        break;
      case 'navigation':
        await generator._generateRouteNavigation();
        break;
      case 'test-page':
        await generator._generateRouteTestPage();
        break;
      case 'examples':
        await generator.generateRouteDefinitions();
        break;
      default:
    }
  }
}
