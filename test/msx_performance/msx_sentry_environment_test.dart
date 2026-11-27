import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:sentry/sentry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalEnvironment = jcEnv;

  tearDown(() async {
    await Sentry.close();
    jcEnv = originalEnvironment;
  });

  // 默认测试显式注入无效域名的客户端 DSN，不依赖 CI 编译参数或真实服务。
  for (final environment in MSXEnv.values) {
    test('${environment.name} 按实际环境决定是否初始化 Sentry', () async {
      await Sentry.close();
      jcEnv = environment;
      await MSXSentryHomePerformance.initialize(
          dsn: 'https://public@example.invalid/1');
      final allowed = environment == MSXEnv.pre || environment == MSXEnv.prd;
      expect(Sentry.isEnabled, allowed);
    });
  }
  test('允许上报的环境未配置 DSN 时仍不初始化', () async {
    for (final environment in [MSXEnv.pre, MSXEnv.prd]) {
      await Sentry.close();
      jcEnv = environment;
      await MSXSentryHomePerformance.initialize(dsn: '');
      expect(Sentry.isEnabled, isFalse);
    }
  });
}
