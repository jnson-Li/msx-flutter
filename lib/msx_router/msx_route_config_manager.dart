import 'dart:io';
import 'package:yaml/yaml.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

/// 路由参数定义
class MSXRouteParameter {
  final String type;
  final bool required;
  final String? defaultValue;
  final String description;

  MSXRouteParameter({
    required this.type,
    required this.required,
    this.defaultValue,
    required this.description,
  });

  factory MSXRouteParameter.fromYaml(dynamic yaml) {
    final yamlMap = yaml as YamlMap;
    return MSXRouteParameter(
      type: yamlMap['type']?.toString() ?? 'string',
      required: yamlMap['required'] == true,
      defaultValue: yamlMap['default']?.toString(),
      description: yamlMap['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'required': required,
      'default': defaultValue,
      'description': description,
    };
  }
}

/// 路由定义
class MSXRouteDefinition {
  final String key;
  final String path;
  final Map<String, MSXRouteParameter> parameters;
  final String urlExample;
  final String module;
  final String description;
  final String addedTime;
  final String version;
  final bool authRequired;

  MSXRouteDefinition({
    required this.key,
    required this.path,
    required this.parameters,
    required this.urlExample,
    required this.module,
    required this.description,
    required this.addedTime,
    required this.version,
    this.authRequired = false,
  });

  factory MSXRouteDefinition.fromYaml(String key, dynamic yaml) {
    final parameters = <String, MSXRouteParameter>{};
    final paramsYaml = yaml['parameters'] as YamlMap? ?? YamlMap();
    
    for (final entry in paramsYaml.entries) {
      parameters[entry.key.toString()] = MSXRouteParameter.fromYaml(entry.value);
    }

    final yamlMap = yaml as YamlMap;
    return MSXRouteDefinition(
      key: key,
      path: yamlMap['path']?.toString() ?? '',
      parameters: parameters,
      urlExample: yamlMap['url_example']?.toString() ?? '',
      module: yamlMap['module']?.toString() ?? '',
      description: yamlMap['description']?.toString() ?? '',
      addedTime: yamlMap['added_time']?.toString() ?? '',
      version: yamlMap['version']?.toString() ?? '',
      authRequired: yamlMap['auth_required'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'path': path,
      'parameters': parameters.map((k, v) => MapEntry(k, v.toJson())),
      'urlExample': urlExample,
      'module': module,
      'description': description,
      'addedTime': addedTime,
      'version': version,
      'authRequired': authRequired,
    };
  }

  /// 生成完整URL
  String generateUrl([Map<String, dynamic>? parameters]) {
    final queryParams = <String>[];
    
    for (final entry in this.parameters.entries) {
      final paramName = entry.key;
      final param = entry.value;
      
      dynamic value;
      if (parameters != null && parameters.containsKey(paramName)) {
        value = parameters[paramName];
      } else if (param.defaultValue != null) {
        value = param.defaultValue;
      } else if (param.required) {
        throw ArgumentError('Required parameter "$paramName" is missing');
      }
      
      if (value != null) {
        queryParams.add('$paramName=${Uri.encodeComponent(value.toString())}');
      }
    }
    
    final queryString = queryParams.isNotEmpty ? '?${queryParams.join('&')}' : '';
    return '${MSXRouteScheme.baseUri}$path$queryString';
  }

  /// 验证参数
  Map<String, dynamic> validateParameters(Map<String, dynamic> parameters) {
    final validated = <String, dynamic>{};
    
    for (final entry in this.parameters.entries) {
      final paramName = entry.key;
      final param = entry.value;
      
      if (parameters.containsKey(paramName)) {
        final value = parameters[paramName];
        validated[paramName] = _validateParameterValue(param, value);
      } else if (param.required) {
        throw ArgumentError('Required parameter "$paramName" is missing');
      } else if (param.defaultValue != null) {
        validated[paramName] = _validateParameterValue(param, param.defaultValue);
      }
    }
    
    return validated;
  }

  dynamic _validateParameterValue(MSXRouteParameter param, dynamic value) {
    switch (param.type.toLowerCase()) {
      case 'int':
        if (value is int) return value;
        if (value is String) {
          final intValue = int.tryParse(value);
          if (intValue != null) return intValue;
        }
        throw ArgumentError('Parameter "${param.description}" must be an integer');
      
      case 'double':
        if (value is double) return value;
        if (value is int) return value.toDouble();
        if (value is String) {
          final doubleValue = double.tryParse(value);
          if (doubleValue != null) return doubleValue;
        }
        throw ArgumentError('Parameter "${param.description}" must be a number');
      
      case 'bool':
        if (value is bool) return value;
        if (value is String) {
          final lowerValue = value.toLowerCase();
          if (lowerValue == 'true') return true;
          if (lowerValue == 'false') return false;
        }
        throw ArgumentError('Parameter "${param.description}" must be a boolean');
      
      case 'string':
      default:
        return value.toString();
    }
  }
}

/// 路由配置管理器
class MSXRouteConfigManager {
  static final MSXRouteConfigManager instance = MSXRouteConfigManager._internal();
  MSXRouteConfigManager._internal();

  final Map<String, MSXRouteDefinition> _routes = {};
  bool _isLoaded = false;

  /// 获取所有路由
  Map<String, MSXRouteDefinition> get routes => Map.unmodifiable(_routes);

  /// 加载配置文件
  Future<void> loadConfig() async {
    if (_isLoaded) return;

    try {
      final file = File('lib/router/routes_config.yaml');
      final yamlString = await file.readAsString();
      final yaml = loadYaml(yamlString);
      
      _routes.clear();
      final routesYaml = yaml['routes'] as YamlMap;
      
      for (final entry in routesYaml.entries) {
        _routes[entry.key.toString()] = MSXRouteDefinition.fromYaml(
          entry.key.toString(),
          entry.value,
        );
      }
      
      _isLoaded = true;
    } catch (e) {
      rethrow;
    }
  }

  /// 根据路径获取路由定义
  MSXRouteDefinition? getRouteByPath(String path) {
    return _routes.values.firstWhere(
      (route) => route.path == path,
      orElse: () => throw StateError('Route not found for path: $path'),
    );
  }

  /// 根据键获取路由定义
  MSXRouteDefinition? getRouteByKey(String key) {
    return _routes[key];
  }

  /// 获取所有模块
  Set<String> get modules {
    return _routes.values.map((route) => route.module).toSet();
  }

  /// 根据模块获取路由
  List<MSXRouteDefinition> getRoutesByModule(String module) {
    return _routes.values.where((route) => route.module == module).toList();
  }

  /// 获取需要认证的路由
  List<MSXRouteDefinition> get authRequiredRoutes {
    return _routes.values.where((route) => route.authRequired).toList();
  }

  /// 导出为JSON
  Map<String, dynamic> toJson() {
    return {
      'routes': _routes.map((k, v) => MapEntry(k, v.toJson())),
    };
  }

  /// 重新加载配置
  Future<void> reload() async {
    _isLoaded = false;
    await loadConfig();
  }
}
