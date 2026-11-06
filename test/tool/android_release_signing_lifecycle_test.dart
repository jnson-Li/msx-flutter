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
  final studioJava = Directory(
      '/Applications/Android Studio.app/Contents/jbr/Contents/Home');
  final javaHome = Platform.environment['JAVA_HOME'] ??
      (studioJava.existsSync() ? studioJava.path : null);

  // 共享轻量 Gradle 工程及其缓存，只加载真实签名脚本，不解析 Android 依赖或联网。
  // 每例重置凭据文件并隔离环境变量，保留独立任务图校验，避免复用工程导致串扰。
  setUpAll(() {
    fixture = Directory.systemTemp.createTempSync('msx-signing-lifecycle-');
    final policy = File('android/gradle/msx-release-signing.gradle.kts')
        .absolute
        .path
        .replaceAll(r'\', '/');
    File('${fixture.path}/settings.gradle.kts')
        .writeAsStringSync('rootProject.name = "signing-fixture"\n');
    File('${fixture.path}/build.gradle.kts').writeAsStringSync('''
val originalUserHome = System.getProperty("user.home")
System.setProperty("user.home", file("developer-home").absolutePath)
try {
    apply(from = "$policy")
} finally {
    System.setProperty("user.home", originalUserHome)
}
@Suppress("UNCHECKED_CAST")
val configuredSigning = (project.extra["msxReleaseSigning"] as Map<String, String?>).toMap()
val names = listOf("assembleDebug", "assembleMSXProDebug", "assembleMSXTestRelease", "bundleMSXProRelease",
    "assembleMSXTestPlayRelease", "printNdkVersion", "assembleMSXProRelease", "bundleMSXProPlayRelease")
names.forEach { tasks.register(it) }
tasks.register("publishStable") { dependsOn("bundleMSXProPlayRelease") }
tasks.register("assertCredentialSources") {
    doLast {
        @Suppress("UNCHECKED_CAST")
        val signing = project.extra["msxReleaseSigning"] as Map<String, String?>
        check(signing["storePassword"] == System.getenv("EXPECTED_STORE")) { "Store source mismatch" }
        check(signing["keyPassword"] == System.getenv("EXPECTED_KEY")) { "Key source mismatch" }
    }
}
tasks.register("assertStorePath") {
    doLast {
        check(rootProject.file(configuredSigning.getValue("storeFile")!!).canonicalPath ==
            System.getenv("EXPECTED_STORE_FILE")) { "Configured store path mismatch" }
    }
}
// 模拟 Android 插件在配置阶段固定签名参数，不能等任务图就绪后再注入本地文件。
tasks.register("assertConfiguredCredentialSources") {
    doLast {
        check(configuredSigning["storeFile"] == "fixture.jks") { "Configured store path mismatch" }
        check(configuredSigning["storePassword"] == System.getenv("EXPECTED_STORE")) { "Configured store source mismatch" }
        check(configuredSigning["keyPassword"] == System.getenv("EXPECTED_KEY")) { "Configured key source mismatch" }
    }
}
defaultTasks("assembleDebug", "assembleMSXProDebug", "assembleMSXTestRelease", "assembleMSXTestPlayRelease", "printNdkVersion")
''');
  });
  tearDownAll(() => fixture.deleteSync(recursive: true));

  setUp(() {
    final localKey = File(
        '${fixture.path}/developer-home/.config/msx-fastlane/android/msx.jks');
    if (localKey.existsSync()) localKey.deleteSync();
    final keyFile = File('${fixture.path}/fixture.jks');
    if (keyFile.existsSync()) keyFile.deleteSync();
    File('${fixture.path}/key.properties')
        .writeAsStringSync(r'storePassword=\uZZZZ' '\n');
  });

  Future<ProcessResult> run(List<String> tasks,
      {Map<String, String> environment = const {}, Directory? project}) {
    return Process.run(executables.first.absolute.path, [
      '--offline',
      '--daemon',
      '--console=plain',
      '--no-configuration-cache',
      '-p',
      (project ?? fixture).path,
      ...tasks,
    ], environment: {
      'MSX_ANDROID_KEYSTORE_PATH': '',
      'MSX_ANDROID_STORE_PASSWORD': '',
      'MSX_ANDROID_KEY_ALIAS': '',
      'MSX_ANDROID_KEY_PASSWORD': '',
      'MSX_ANDROID_UNSIGNED_AAB': '',
      if (javaHome != null) 'JAVA_HOME': javaHome,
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

  // 执行应用中实际的 Release ABI 覆盖块，以 Flutter 的三架构默认值模拟插件行为。
  // 非拆分包只能保留 arm64；拆分包继续让 Flutter 按目标平台决定各输出。
  // ABI 场景使用独立工程，避免覆盖共享签名工程的任务定义，破坏后续用例或产生顺序依赖。
  for (final split in [false, true]) {
    test('Release ABI overrides Flutter defaults only without splits: $split',
        () async {
      final abiFixture =
          Directory.systemTemp.createTempSync('msx-release-abi-');
      addTearDown(() => abiFixture.deleteSync(recursive: true));
      File('${fixture.path}/settings.gradle.kts')
          .copySync('${abiFixture.path}/settings.gradle.kts');
      final source = File('android/app/build.gradle.kts').readAsStringSync();
      final releaseStart = source.indexOf('getByName("release")',
          source.indexOf('    buildTypes {'));
      final release = source.substring(releaseStart,
          source.indexOf('getByName("debug")', releaseStart));
      final block = RegExp(r'if \(!splitPerAbi\) \{[^}]+\}')
          .firstMatch(release)?.group(0);
      expect(block, isNotNull,
          reason: 'Release must override the buildType ABI defaults');
      File('${abiFixture.path}/build.gradle.kts').writeAsStringSync('''
class FixtureNdk {
    val abiFilters = mutableSetOf("armeabi-v7a", "arm64-v8a", "x86_64")
}
val ndk = FixtureNdk()
val splitPerAbi = $split
$block
tasks.register("assertReleaseAbi") {
    doLast {
        val expected = ${split ? 'setOf("armeabi-v7a", "arm64-v8a", "x86_64")' : 'setOf("arm64-v8a")'}
        check(ndk.abiFilters == expected) { "Release ABI mismatch" }
    }
}
''');
      final result = await run(['assertReleaseAbi'], project: abiFixture);
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    }, skip: skipReason);
  }

  group('Android 正式签名生命周期', () {
    for (final configuredPath in [null, '~/.config/msx-fastlane/android/msx.jks']) {
      test('用户目录证书在配置阶段就绪 storeFile=$configuredPath', () async {
        final localKey = File(
            '${fixture.path}/developer-home/.config/msx-fastlane/android/msx.jks');
        localKey.parent.createSync(recursive: true);
        localKey.writeAsStringSync('fixture-only');
        File('${fixture.path}/key.properties').writeAsStringSync(
          '${configuredPath == null ? '' : 'storeFile=$configuredPath\n'}'
          'storePassword=fixture-store\nkeyPassword=fixture-key\n',
        );
        final result = await run(['publishStable', 'assertStorePath'],
            environment: {'EXPECTED_STORE_FILE': localKey.resolveSymbolicLinksSync()});
        expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      });
    }

    test('用户目录缺少证书时正式签名失败且不输出凭据', () async {
      File('${fixture.path}/key.properties').writeAsStringSync(
          'storePassword=fixture-store\nkeyPassword=fixture-key\n');
      final result = await run(['publishStable']);
      final output = '${result.stdout}\n${result.stderr}';
      expect(result.exitCode, isNot(0));
      expect(output, contains('storeFile (MSX_ANDROID_KEYSTORE_PATH)'));
      expect(output, isNot(contains('fixture-store')));
      expect(output, isNot(contains('fixture-key')));
    });

    // 无签名模式必须不读取本机凭据，并且不能扩散到 APK 或测试渠道。
    for (final task in ['bundleMSXProRelease', 'bundleMSXProPlayRelease']) {
      test('$task 显式无签名时忽略损坏的本地凭据', () async {
        final result = await run([task, 'assertCredentialSources'], environment: {
          'MSX_ANDROID_UNSIGNED_AAB': 'true',
          'MSX_ANDROID_STORE_PASSWORD': 'fixture-env-store',
          'MSX_ANDROID_KEY_PASSWORD': 'fixture-env-key',
        });
        expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
        expect(result.stdout.toString(),
            isNot(contains(':validateMsxReleaseSigning')));
      });
    }

    for (final tasks in [
      ['assembleMSXProRelease'],
      ['bundleMSXProPlayRelease', 'assembleMSXProRelease'],
      ['assembleMSXTestRelease'],
    ]) {
      test('无签名配置拒绝非纯正式 AAB 任务 $tasks', () async {
        final result = await run(tasks, environment: {
          'MSX_ANDROID_UNSIGNED_AAB': 'true',
        });
        expect(result.exitCode, isNot(0));
        expect('${result.stdout}\n${result.stderr}',
            contains('Unsigned mode only supports formal Release AAB'));
      });
    }

    test('无签名参数非法值直接失败', () async {
      final result = await run(['bundleMSXProPlayRelease'], environment: {
        'MSX_ANDROID_UNSIGNED_AAB': 'tru',
      });
      expect(result.exitCode, isNot(0));
      expect('${result.stdout}\n${result.stderr}',
          contains('MSX_ANDROID_UNSIGNED_AAB must be true or false'));
    });

    test('显式关闭无签名模式仍要求正式凭据', () async {
      File('${fixture.path}/key.properties').deleteSync();
      final result = await run(['bundleMSXProPlayRelease'], environment: {
        'MSX_ANDROID_UNSIGNED_AAB': 'false',
      });
      expect(result.exitCode, isNot(0));
      expect('${result.stdout}\n${result.stderr}',
          contains('Missing Android release signing configuration'));
    });

    test('默认 Debug 测试任务不因损坏的正式配置而失败', () async {
      final result = await run([]);
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect(result.stdout.toString(),
          isNot(contains(':validateMsxReleaseSigning')));
    });

    test('正式签名在配置阶段就绪，支持自定义本地证书路径', () async {
      writeCredentials();
      final result = await run([
        'bundleMSXProPlayRelease',
        'assertConfiguredCredentialSources',
      ], environment: {
        'EXPECTED_STORE': 'fixture-store',
        'EXPECTED_KEY': 'fixture-key',
      });
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    });

    test('损坏的本地配置在正式校验时明确失败且不输出凭据', () async {
      final result = await run(['bundleMSXProPlayRelease']);
      expect(result.exitCode, isNot(0));
      final output = '${result.stdout}\n${result.stderr}';
      expect(output, contains('Invalid Android release signing configuration'));
      expect(output, isNot(contains(r'\uZZZZ')));
    });

    test('混合测试 Release 与诊断任务不索要正式签名', () async {
      final result = await run(['assembleMSXTestRelease', 'printNdkVersion']);
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect(result.stdout.toString(),
          isNot(contains(':validateMsxReleaseSigning')));
    });

    for (final task in [
      'assembleMSXProRelease',
      'bundleMSXProPlayRelease',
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
        'assembleMSXProRelease',
        'bundleMSXProPlayRelease',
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

    for (final relative in [false, true]) {
      test('CI 证书路径覆盖本机用户目录配置 relative=$relative', () async {
        writeCredentials();
        final keyFile = File('${fixture.path}/fixture.jks');
        File('${fixture.path}/key.properties').writeAsStringSync(
            'storeFile=~/.config/msx-fastlane/android/missing.jks\n'
            'storePassword=fixture-store\nkeyPassword=fixture-key\n');
        final result = await run(['publishStable', 'assertStorePath'],
            environment: {
          'MSX_ANDROID_KEYSTORE_PATH': relative ? 'fixture.jks' : keyFile.path,
          'EXPECTED_STORE_FILE': keyFile.resolveSymbolicLinksSync(),
        });
        expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      });
    }

    test('仅环境变量且证书文件存在时正式校验通过', () async {
      File('${fixture.path}/key.properties').deleteSync();
      final keyFile = File('${fixture.path}/fixture.jks')
        ..writeAsStringSync('fixture-only');
      final result = await run([
        'assembleMSXProRelease'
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
      final result = await run(['assembleMSXProRelease']);
      expect(result.exitCode, isNot(0));
      final output = '${result.stdout}\n${result.stderr}';
      expect(output, contains('keyPassword (MSX_ANDROID_KEY_PASSWORD)'));
      expect(output, contains('storeFile (MSX_ANDROID_KEYSTORE_PATH)'));
      expect(output.contains('fixture-store'), isFalse);
    });
  }, skip: skipReason);
}
