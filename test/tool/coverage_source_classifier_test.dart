import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/classify_coverage_sources.dart';

void main() {
  // 门禁已暂停，不在默认单测中执行分类器；保留用例供手工回归或恢复功能时使用。
  // RUN_COVERAGE_GATE_TESTS=1 fvm flutter test test/tool/coverage_source_classifier_test.dart
  group('覆盖率源码分类（已暂停）', _registerClassifierTests,
      skip: Platform.environment['RUN_COVERAGE_GATE_TESTS'] == '1'
          ? false
          : '已暂停覆盖率门禁及其源码分类测试');
}

void _registerClassifierTests() {
  // 豁免必须来自语法树的声明结构，不能被字符串、注释或常量类名误导。
  final declarations = [
    '',
    '// void run() {}',
    '/* class C { int read() => 1; } */',
    "export 'other.dart';",
    'typedef Result = void Function(int);',
    'abstract class Api { int read(); }',
    'class Empty {}',
    'enum State { ready, done }',
    'const title = "class Fake { void run() {} }";',
    'class Values { static const count = 3; }',
    'class Model { final int count; const Model(this.count); }',
    'class Model { int count = 0; String label = "hello"; }',
  ];
  for (final source in declarations) {
    test('纯声明豁免：$source', () {
      expect(hasExecutableLogic(source), isFalse);
    });
  }

  final implementations = [
    'void run() {}',
    'int read() => 1;',
    'class Model { int read() => 1; }',
    'abstract class Api { int read() => 1; }',
    'class Values { int get count => 1; }',
    'class Value { set count(int n) {} }',
    'extension Value on int { int twice() => this * 2; }',
    'enum Kind { ready; int get id => 1; }',
    'class Item { Item() {} }',
    'class Item { final int n; Item(int v) : n = v + 1; }',
    'class Item { factory Item() = Other; }',
    'final current = load();',
    'class Item { final current = load(); }',
    'final callback = () => 1;',
    r'class Value { static final text = "${DateTime.now()}"; }',
  ];
  for (final source in implementations) {
    test('存在可执行逻辑必须检查：$source', () {
      expect(hasExecutableLogic(source), isTrue);
    });
  }
  test('语法错误在解析层抛错，分类协议转换为 unparsed', () {
    expect(() => hasExecutableLogic('class Broken {'), throwsFormatException);
    expect(classifyCoverageSource('class Broken {'), 'unparsed');
    expect(classifyCoverageSource('void run() {}'), 'logic');
    expect(classifyCoverageSource('enum Kind { first }'), 'declaration');
  });
}
