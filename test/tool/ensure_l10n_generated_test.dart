import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/ensure_l10n_generated.dart';

void main() {
  late Directory root;
  late L10nGenerationState state;
  late int generations;

  void write(String path, String value) {
    final file = File('${root.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(value);
  }

  // 使用隔离目录和假生成器验证缓存状态流转，不访问网络或修改真实生成代码。
  Future<void> generate() async {
    generations++;
    for (final path in [
      'l10n.dart',
      'intl/messages_all.dart',
      'intl/messages_all_locales.dart',
      'intl/messages_en.dart',
      'intl/messages_zh_CN.dart',
    ]) {
      write('lib/l10n/generated/$path', '// generation $generations');
    }
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync('l10n-state-test-');
    state = L10nGenerationState(root);
    generations = 0;
    write('lib/l10n/intl_en.arb', '{"hello":"Hello"}');
    write('lib/l10n/intl_zh_CN.arb', '{"hello":"你好"}');
    write('pubspec.yaml', 'dependencies:\n  lokalise_flutter_sdk: ^1.2.1');
    write('pubspec.lock', 'packages:\n  lokalise_flutter_sdk:\n    version: 1.3.4');
    write('.dart_tool/package_graph.json', jsonEncode({'packages': [
      {'name': 'dart_style', 'dependencies': ['analyzer']},
      {'name': 'analyzer', 'dependencies': []},
    ]}));
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('首次生成写入本机凭据，未改变时跳过', () async {
    expect(state.isCurrent(), isFalse);
    expect(await state.ensure(generate), isTrue);
    expect(state.isCurrent(), isTrue);
    expect(await state.ensure(generate), isFalse);
    expect(generations, 1);
  });

  test('已有产物和已更新的团队清单不能代替本机生成凭据', () async {
    await generate();
    write('lib/l10n/l10n_manifest.json', '{"arbFiles":"new hashes"}');
    expect(await state.ensure(generate), isTrue);
    expect(generations, 2);
  });

  test('拉取新的 ARB 和清单后，旧的本机产物必须重新生成', () async {
    await state.ensure(generate);
    write('lib/l10n/intl_en.arb', '{"hello":"Updated"}');
    write('lib/l10n/l10n_manifest.json', '{"arbFiles":"updated hashes"}');
    expect(state.isCurrent(), isFalse);
    expect(await state.ensure(generate), isTrue);
  });

  test('依赖声明不变但锁定版本变化时重新生成', () async {
    await state.ensure(generate);
    write('pubspec.lock', 'packages:\n  lokalise_flutter_sdk:\n    version: 1.3.5');
    expect(await state.ensure(generate), isTrue);
  });

  // 无关构建/依赖变更不能触发生成，但生成器约束、间接依赖和本地覆盖必须触发。
  test('版本号、打包脚本和无关依赖变化不重新生成', () async {
    await state.ensure(generate);
    write('pubspec.yaml', '''
version: 2.0.0+123
scripts:
  buildIos: flutter build ipa
dependencies:
  lokalise_flutter_sdk: ^1.2.1
  dio: ^5.0.0
''');
    write('pubspec.lock', 'packages:\n  dio:\n    version: 5.9.0\n  lokalise_flutter_sdk:\n    version: 1.3.4');
    expect(state.staleReasons(), isEmpty);
    expect(await state.ensure(generate), isFalse);
    expect(generations, 1);
  });

  test('生成器约束与本地 override 变化使缓存失效', () async {
    await state.ensure(generate);
    write('pubspec.yaml', 'dependencies:\n  lokalise_flutter_sdk: ^1.3.0');
    expect(state.staleReasons(), contains('输入变化：generator.declaration/lokalise_flutter_sdk'));
    await state.ensure(generate);
    write('pubspec_overrides.yaml', 'dependency_overrides:\n  intl: 0.20.1');
    expect(state.staleReasons(), contains('输入变化：generator.declaration/intl'));
  });

  test('生成器间接依赖变化使缓存失效，锁文件字段顺序不影响结果', () async {
    write('pubspec.lock', 'packages:\n  analyzer:\n    version: 6.0.0\n    source: hosted');
    await state.ensure(generate);
    write('pubspec.lock', 'packages:\n  analyzer:\n    dependency: "direct dev"\n    source: hosted\n    version: 6.0.0');
    expect(state.isCurrent(), isTrue);
    write('pubspec.lock', 'packages:\n  analyzer:\n    version: 6.0.1\n    source: hosted');
    expect(state.staleReasons(), contains('输入变化：generator.lock/analyzer'));
  });

  test('旧版缓存只迁移一次，并显示具体失效原因', () async {
    await state.ensure(generate);
    final saved = jsonDecode(state.stamp.readAsStringSync()) as Map;
    saved['schemaVersion'] = 1;
    state.stamp.writeAsStringSync(jsonEncode(saved));
    expect(state.staleReasons().single, contains('缓存规则已更新'));
    expect(await state.ensure(generate), isTrue);
    expect(await state.ensure(generate), isFalse);
    write('lib/l10n/intl_en.arb', '{"hello":"new"}');
    expect(state.staleReasons(), contains('输入变化：lib/l10n/intl_en.arb'));
  });

  test('缺少依赖图时提示修复而不认证未知依赖', () async {
    await state.ensure(generate);
    File('${root.path}/.dart_tool/package_graph.json').deleteSync();
    expect(state.staleReasons().single, contains('fvm flutter pub get'));
    await expectLater(state.ensure(generate), throwsStateError);
  });

  test('无关配置在生成过程中变化不导致错误失效', () async {
    expect(await state.ensure(() async {
      await generate();
      write('pubspec.yaml', 'version: 9.0.0+2\ndependencies:\n  lokalise_flutter_sdk: ^1.2.1');
    }), isTrue);
    expect(state.isCurrent(), isTrue);
  });

  test('配置解析错误不输出依赖原文', () async {
    await state.ensure(generate);
    write('pubspec.yaml', 'dependencies: [private-source-placeholder');
    expect(state.isCurrent(), isFalse);
    await expectLater(state.ensure(generate), throwsA(isA<FormatException>()
        .having((error) => error.message, 'message', isNot(contains('private-source-placeholder')))));
  });

  test('生成配置变化时重新生成', () async {
    await state.ensure(generate);
    write('lok-l10n.yaml', 'output-class: Localized');
    expect(state.isCurrent(), isFalse);
  });

  test('任意分语言产物丢失、被修改或清空都使凭据失效', () async {
    for (final modification in ['delete', 'change', 'empty']) {
      await state.ensure(generate);
      final file =
          File('${root.path}/lib/l10n/generated/intl/messages_zh_CN.dart');
      if (modification == 'delete') {
        file.deleteSync();
      } else {
        file.writeAsStringSync(modification == 'empty' ? '' : '// stale');
      }
      expect(state.isCurrent(), isFalse, reason: modification);
    }
  });

  test('新增或删除语言使凭据失效，缺少新增语言产物不能记录成功', () async {
    await state.ensure(generate);
    write('lib/l10n/intl_ja.arb', '{"hello":"こんにちは"}');
    expect(state.isCurrent(), isFalse);
    await expectLater(state.ensure(generate), throwsStateError);
    expect(state.stamp.existsSync(), isFalse);
    write('lib/l10n/generated/intl/messages_ja.dart', '// Japanese');
    await state.ensure(generate);
    File('${root.path}/lib/l10n/intl_ja.arb').deleteSync();
    expect(state.isCurrent(), isFalse);
  });

  test('生成失败会失效旧凭据，下一次必须重试', () async {
    await state.ensure(generate);
    await expectLater(
      state.ensure(() async => throw StateError('generator failed'),
          force: true),
      throwsStateError,
    );
    expect(state.stamp.existsSync(), isFalse);
    expect(await state.ensure(generate), isTrue);
  });

  test('生成过程中输入变化不能写入成功凭据', () async {
    await expectLater(state.ensure(() async {
      await generate();
      write('lib/l10n/intl_en.arb', '{"hello":"Concurrent update"}');
    }), throwsStateError);
    expect(state.stamp.existsSync(), isFalse);
  });

  test('损坏凭据触发重新生成，强制模式不会跳过', () async {
    await state.ensure(generate);
    state.stamp.writeAsStringSync('invalid json');
    expect(await state.ensure(generate), isTrue);
    expect(await state.ensure(generate, force: true), isTrue);
    expect(generations, 3);
  });
}
