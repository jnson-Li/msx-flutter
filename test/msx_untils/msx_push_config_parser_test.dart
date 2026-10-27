import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// 真实 Ruby 生成器使用临时目录里的配置，避免测试修改实际 SDK 参数或生成产物。
Future<ProcessResult> generate(String source, String root,
    {Map<String, String> defines = const {'MSXEnv': 'test'},
    bool asciiLocale = false}) async {
  await Directory('$root/scripts').create(recursive: true);
  await Directory('$root/lib/msx_untils').create(recursive: true);
  await File('scripts/generate_push_config.rb')
      .copy('$root/scripts/generate_push_config.rb');
  await File('$root/lib/msx_untils/msx_intercom_config.dart')
      .writeAsString(source);
  return Process.run(
    'ruby',
    [
      if (asciiLocale) '-EUS-ASCII',
      '$root/scripts/generate_push_config.rb',
      '$root/PushConfig.plist'
    ],
    environment: {
      if (asciiLocale) 'LANG': 'C',
      if (asciiLocale) 'LC_ALL': 'C',
      'DART_DEFINES': defines.entries
          .map((entry) =>
              base64Encode(utf8.encode('${entry.key}=${entry.value}')))
          .join(','),
    },
  );
}

const base = '''
const intercomWorkspaceOverride = 'auto';
const intercomTestAndroidApiKey = 'test-android';
const intercomTestIosApiKey = 'test-ios';
const intercomProductionAppId = 'formal';
const intercomProductionAndroidApiKey = 'formal-android';
const intercomProductionIosApiKey = 'formal-ios';
const mtpushAppKey = 'test-mt';
const mtpushDevelopmentChannel = 'developer-default';
const mtpushProductionChannel = 'production';
''';

// 从实际 Gradle 文件提取正则做契约验证；这里只覆盖匹配规则，不替代 Android 构建。
String androidValue(String source, String name) {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();
  final rawPatterns =
      RegExp(r'Regex\("""([\s\S]*?)"""').allMatches(gradle).toList();
  final comments = RegExp(rawPatterns[0].group(1)!);
  final active = source.replaceAllMapped(
      comments,
      (match) => match[0]!.startsWith("'")
          ? match[0]!
          : match[0]!.replaceAll(RegExp(r'[^\r\n]'), ' '));
  final pattern = rawPatterns[1]
      .group(1)!
      .replaceAll(r'${Regex.escape(name)}', RegExp.escape(name));
  final matches = RegExp(pattern, multiLine: true).allMatches(active).toList();
  if (matches.length != 1) throw StateError('Invalid configuration definition');
  return matches.single.group(1)!;
}

void main() {
  test('generator handles UTF-8 source and existing output under ASCII locale',
      () async {
    // 重现 Xcode 的 ASCII 默认编码；覆盖中文注释、UTF-8 输出以及已有文件的再次读取。
    final directory =
        await Directory.systemTemp.createTemp('push-parser-encoding');
    addTearDown(() => directory.delete(recursive: true));
    const source =
        "// 中文配置注释\nconst intercomTestAppId = '测试-workspace';\n$base";
    for (var attempt = 0; attempt < 2; attempt++) {
      final result = await generate(source, directory.path, asciiLocale: true);
      expect(result.exitCode, 0,
          reason: 'UTF-8 configuration generation failed under ASCII locale');
      final plist =
          await File('${directory.path}/PushConfig.plist').readAsString();
      expect(
          plist.contains(
              '<key>intercomAppId</key><string>测试-workspace</string>'),
          isTrue);
    }
  });
  // 执行真实生成器，覆盖独立配置、命令行优先级及非法参数阻止构建。
  // 按 4fe8c24c 的环境约定，auto 在 pre/prd 使用正式工作区，develop/test 仍使用测试工作区。
  for (final scenario in [
    {'code': 'auto', 'env': 'develop', 'expected': 'test'},
    {'code': 'auto', 'env': 'test', 'expected': 'test'},
    {'code': 'auto', 'env': 'pre', 'expected': 'formal'},
    {'code': 'auto', 'env': 'prd', 'expected': 'formal'},
    {
      'code': 'auto',
      'env': 'pre',
      'define': 'production',
      'expected': 'formal'
    },
    {'code': 'production', 'env': 'test', 'expected': 'formal'},
    {'code': 'test', 'env': 'pre', 'expected': 'test'},
    {'code': 'production', 'env': 'test', 'define': 'test', 'expected': 'test'},
    {
      'code': 'test',
      'env': 'develop',
      'define': 'production',
      'expected': 'formal'
    },
    {'code': 'production', 'env': 'test', 'define': 'auto', 'expected': 'test'},
    {'code': 'auto', 'env': 'test', 'define': '', 'expected': 'test'},
    {'code': 'invalid', 'env': 'test'},
    {'code': 'auto', 'env': 'test', 'define': 'invalid'},
  ]) {
    test('Intercom override policy: $scenario', () async {
      final directory =
          await Directory.systemTemp.createTemp('intercom-override');
      addTearDown(() => directory.delete(recursive: true));
      final overrideSource = base.replaceFirst(
          "intercomWorkspaceOverride = 'auto'",
          "intercomWorkspaceOverride = '${scenario['code']}'");
      final source = "const intercomTestAppId = 'test';\n$overrideSource";
      final result = await generate(source, directory.path, defines: {
        'MSXEnv': scenario['env']!,
        if (scenario.containsKey('define'))
          'INTERCOM_WORKSPACE': scenario['define']!,
      });
      final output = File('${directory.path}/PushConfig.plist');
      if (!scenario.containsKey('expected')) {
        expect(result.exitCode, isNot(0));
        expect(output.existsSync(), isFalse);
        return;
      }
      expect(result.exitCode, 0,
          reason: 'Workspace override generation failed');
      final plist = await output.readAsString();
      final expected = scenario['expected']!;
      expect(
          plist.contains('<key>intercomAppId</key><string>$expected</string>'),
          isTrue);
      expect(
          plist.contains(
              '<key>intercomIosApiKey</key><string>$expected-ios</string>'),
          isTrue);
      expect(
          plist.contains(
              '<key>mtpushChannel</key><string>developer-default</string>'),
          isTrue);
    });
  }
  const sources = [
    "// const intercomTestAppId = 'formal';\nconst intercomTestAppId = 'test';\n",
    "/*\nconst intercomTestAppId = 'formal';\n*/\nconst intercomTestAppId =\n  'test';\n",
    "  // const intercomTestAppId = 'formal';\n  const intercomTestAppId = 'test'; // selected\n",
  ];
  for (var i = 0; i < sources.length; i++) {
    test('both readers ignore inactive definitions: case $i', () async {
      final directory = await Directory.systemTemp.createTemp('push-parser');
      addTearDown(() => directory.delete(recursive: true));
      final result = await generate(sources[i] + base, directory.path);
      expect(result.exitCode, 0, reason: 'Configuration generation failed');
      final plist =
          await File('${directory.path}/PushConfig.plist').readAsString();
      expect(plist, contains('<key>intercomAppId</key><string>test</string>'));
      expect(androidValue(sources[i], 'intercomTestAppId'), 'test');
    });
  }
  for (final source in [
    "// const intercomTestAppId = 'formal';\n",
    "const intercomTestAppId = 'a';\nconst intercomTestAppId = 'b';\n",
  ]) {
    test(
        'both readers reject missing or duplicate active definition: ${source.length}',
        () async {
      final directory =
          await Directory.systemTemp.createTemp('push-parser-invalid');
      addTearDown(() => directory.delete(recursive: true));
      final result = await generate(source + base, directory.path);
      expect(result.exitCode, isNot(0));
      expect(File('${directory.path}/PushConfig.plist').existsSync(), isFalse);
      expect(() => androidValue(source, 'intercomTestAppId'), throwsStateError);
    });
  }
  test('comment markers within string values are preserved', () async {
    const source = "const intercomTestAppId = 'test//marker';\n";
    final directory =
        await Directory.systemTemp.createTemp('push-parser-string');
    addTearDown(() => directory.delete(recursive: true));
    expect((await generate(source + base, directory.path)).exitCode, 0);
    expect(androidValue(source, 'intercomTestAppId'), 'test//marker');
  });
  test('Android SDK and variant channel readers share the corrected parser',
      () {
    final source = File('android/app/build.gradle.kts').readAsStringSync();
    expect(source, contains('readPushClientConstant(intercomConfig, name)'));
    expect(source, contains('readPushClientConstant(pushClientSource, name)'));
  });
}
