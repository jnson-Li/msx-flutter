/// 包内默认环境入口；冷启动优先级与 DevTool 规则见 docs/DevTool环境切换与数据清理.md。

enum MSXEnv {
  develop,
  test,
  pre,
  prd, // 线上
}

/// 从环境变量读取 MSXEnv 配置
/// 支持的值: develop, test, pre, prd
/// 未指定参数默认 prd；运行时保存值及 Debug 显式参数由启动流程统一解析。
MSXEnv jcEnv = _getJcEnvFromEnvironment();

/// 从环境变量获取 MSXEnv 配置
MSXEnv _getJcEnvFromEnvironment() {
  const String envValue = String.fromEnvironment('MSXEnv', defaultValue: '');
  const String legacyEnvValue = String.fromEnvironment('MCMEnv', defaultValue: 'prd');
  final String resolved = envValue.isNotEmpty ? envValue : legacyEnvValue;
  switch (resolved.toLowerCase()) {
    case 'develop':
      return MSXEnv.develop;
    case 'test':
      return MSXEnv.test;
    case 'pre':
      return MSXEnv.pre;
    case 'prd':
      return MSXEnv.prd;
    default:
      // 如果环境变量值无效，使用默认的 test 环境
      return MSXEnv.test;
  }
}

///开发环境
bool get isDevelopEnv => jcEnv == MSXEnv.develop;

///测试环境
bool get isTestEnv => jcEnv == MSXEnv.test;

///预发布环境
bool get isPreEnv => jcEnv == MSXEnv.pre;

///线上生产环境
bool get isPrdEnv => jcEnv == MSXEnv.prd;
