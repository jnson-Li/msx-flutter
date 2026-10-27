@Timeout(Duration(minutes: 5))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final userHome =
      Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
  final cache = Directory(
      '${Platform.environment['GRADLE_USER_HOME'] ?? '$userHome/.gradle'}/wrapper/dists/gradle-8.14-bin');
  final executables = cache.existsSync()
      ? cache
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) =>
              file.path.endsWith('/bin/gradle') ||
              file.path.endsWith(r'\bin\gradle.bat'))
          .toList()
      : <File>[];
  final skipReason = executables.isEmpty
      ? '需要本地 Gradle 8.14 缓存；准备 android/gradlew 运行环境后执行本测试文件'
      : false;
  late Directory fixture;

  // 加载真实签名脚本，只用本地 Gradle 注册轻量任务，不解析 Android 依赖或连接外部服务。
  // 凭据均为临时测试值，运行环境屏蔽本机正式变量，断言不输出任何凭据内容。
  setUp(() {
    fixture = Directory.systemTemp.createTempSync('msx-signing-lifecycle-');
    final policy = File('android/gradle/msx-release-signing.gradle.kts')
        .absolute
        .path
        .replaceAll(r'\', '/');
    File('${fixture.path}/settings.gradle.kts')
        .writeAsStringSync('rootProject.name = "signing-fixture"\n');
    File('${fixture.path}/build.gradle.kts').writeAsStringSync('''
apply(from = "$policy")
val names = listOf("assembleDebug", "assembleJuProDebug", "assembleJuTestRelease",
    "assembleJuTestGpRelease", "printNdkVersion", "assembleJuProRelease", "bundleJuProGpRelease")
names.forEach { tasks.register(it) }
tasks.register("publishStable") { dependsOn("bundleJuProGpRelease") }
tasks.register("assertCredentialSources") {
    doLast {
        @Suppress("UNCHECKED_CAST")
        val signing = project.extra["msxReleaseSigning"] as Map<String, String?>
        check(signing["storePassword"] == System.getenv("EXPECTED_STORE")) { "Store source mismatch" }
        check(signing["keyPassword"] == System.getenv("EXPECTED_KEY")) { "Key source mismatch" }
    }
}
defaultTasks("assembleDebug", "assembleJuProDebug", "assembleJuTestRelease", "assembleJuTestGpRelease", "printNdkVersion")
''');
    File('${fixture.path}/key.properties')
        .writeAsStringSync(r'storePassword=\uZZZZ' '\n');
  });
  tearDown(() => fixture.deleteSync(recursive: true));

  Future<ProcessResult> run(List<String> tasks,
      {Map<String, String> environment = const {}}) {
    final studioJava = Directory(
        '/Applications/Android Studio.app/Contents/jbr/Contents/Home');
    return Process.run(executables.first.absolute.path, [
      '--offline',
      '--console=plain',
      '--no-configuration-cache',
      '-p',
      fixture.path,
      ...tasks,
    ], environment: {
      'MSX_ANDROID_KEYSTORE_PATH': '',
      'MSX_ANDROID_STORE_PASSWORD': '',
      'MSX_ANDROID_KEY_ALIAS': '',
      'MSX_ANDROID_KEY_PASSWORD': '',
      if (Platform.environment['JAVA_HOME'] == null && studioJava.existsSync())
        'JAVA_HOME': studioJava.path,
      ...environment,
    });
  }

  void writeCredentials({bool includeKeyPassword = true}) {
    File('${fixture.path}/fixture.jks').writeAsStringSync('fixture-only');
    File('${fixture.path}/key.properties').writeAsStringSync(
      'storeFile=fixture.jks\nstorePassword=fixture-store\n'
      '${includeKeyPassword ? 'keyPassword=fixture-key\n' : ''}',
    );
  }

  group('Android 正式签名生命周期', () {
    test('默认 Debug 测试任务不读取正式 key.properties', () async {
      final result = await run([]);
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect(result.stdout.toString(),
          isNot(contains(':validateMsxReleaseSigning')));
    });

    test('混合测试 Release 与诊断任务不索要正式签名', () async {
      final result = await run(['assembleJuTestRelease', 'printNdkVersion']);
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect(result.stdout.toString(),
          isNot(contains(':validateMsxReleaseSigning')));
    });

    for (final task in [
      'assembleJuProRelease',
      'bundleJuProGpRelease',
      'publishStable'
    ]) {
      test('$task 缺少凭据时在正式任务执行前失败', () async {
        File('${fixture.path}/key.properties').deleteSync();
        final result = await run([task]);
        expect(result.exitCode, isNot(0));
        expect('${result.stdout}\n${result.stderr}',
            contains('Missing Android release signing configuration'));
      });
    }

    test('完整 properties 支持两个正式 Release 渠道', () async {
      writeCredentials();
      final result = await run([
        'assembleJuProRelease',
        'bundleJuProGpRelease',
        'assertCredentialSources'
      ], environment: {
        'EXPECTED_STORE': 'fixture-store',
        'EXPECTED_KEY': 'fixture-key'
      });
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    });

    test('环境变量优先于 properties', () async {
      writeCredentials();
      final result = await run([
        'publishStable',
        'assertCredentialSources'
      ], environment: {
        'MSX_ANDROID_STORE_PASSWORD': 'fixture-env-store',
        'MSX_ANDROID_KEY_PASSWORD': 'fixture-env-key',
        'EXPECTED_STORE': 'fixture-env-store',
        'EXPECTED_KEY': 'fixture-env-key',
      });
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    });

    test('仅环境变量且证书文件存在时正式校验通过', () async {
      File('${fixture.path}/key.properties').deleteSync();
      final keyFile = File('${fixture.path}/fixture.jks')
        ..writeAsStringSync('fixture-only');
      final result = await run([
        'assembleJuProRelease'
      ], environment: {
        'MSX_ANDROID_KEYSTORE_PATH': keyFile.path,
        'MSX_ANDROID_STORE_PASSWORD': 'fixture-env-store',
        'MSX_ANDROID_KEY_PASSWORD': 'fixture-env-key',
      });
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    });

    test('部分凭据及缺失证书不能通过正式校验', () async {
      writeCredentials(includeKeyPassword: false);
      File('${fixture.path}/fixture.jks').deleteSync();
      final result = await run(['assembleJuProRelease']);
      expect(result.exitCode, isNot(0));
      final output = '${result.stdout}\n${result.stderr}';
      expect(output, contains('keyPassword (MSX_ANDROID_KEY_PASSWORD)'));
      expect(output, contains('storeFile (MSX_ANDROID_KEYSTORE_PATH)'));
      expect(output.contains('fixture-store'), isFalse);
    });
  }, skip: skipReason);
}
