import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// 只豁免可确认的声明；文件名、注释和字符串不决定是否属于逻辑代码。
bool hasExecutableLogic(String source, {String path = 'source.dart'}) {
  final result =
      parseString(content: source, path: path, throwIfDiagnostics: false);
  if (result.errors.isNotEmpty) {
    throw FormatException('无法解析 Dart 文件：$path');
  }
  final visitor = _ExecutableVisitor();
  result.unit.accept(visitor);
  return visitor.found;
}

// 方法、顶层函数、getter/setter、工厂和运行时初始化都需要覆盖率。
// 纯导出、类型声明、抽象成员、const 定义、简单字段/字段形式参数构造可豁免；
// 即使类名是 Model/Enum/Constants，只要包含实现也必须进入合并覆盖率检查。
class _ExecutableVisitor extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {
    found = true;
  }

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    found = true;
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (node.initializers.isNotEmpty || node.redirectedConstructor != null) {
      found = true;
    }
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final declarations = node.parent;
    final value = node.initializer;
    if (declarations is VariableDeclarationList && declarations.isConst) return;
    if (value != null && !_isSimpleLiteral(value)) found = true;
    super.visitVariableDeclaration(node);
  }

  bool _isSimpleLiteral(Expression value) =>
      value is IntegerLiteral ||
      value is DoubleLiteral ||
      value is BooleanLiteral ||
      value is NullLiteral ||
      value is SimpleStringLiteral ||
      value is SymbolLiteral;
}

/// 将单文件解析失败隔离为 unparsed，避免一个文件使整批逻辑文件漏检。
String classifyCoverageSource(String source, {String path = 'source.dart'}) {
  try {
    return hasExecutableLogic(source, path: path) ? 'logic' : 'declaration';
  } on FormatException {
    return 'unparsed';
  }
}

// JSON 输入输出便于 Python 门禁批量分类；单文件解析或读取失败时继续处理其他文件。
// 不输出源码内容或字符串常量；整体协议异常由 Python 按前期告警跳过策略处理。
void main() {
  try {
    final paths = jsonDecode(stdin.readLineSync()!) as List<dynamic>;
    final result = <String, String>{};
    for (final path in paths.cast<String>()) {
      try {
        result[path] =
            classifyCoverageSource(File(path).readAsStringSync(), path: path);
      } catch (_) {
        result[path] = 'unparsed';
      }
    }
    stdout.writeln(jsonEncode(result));
  } catch (_) {
    stderr.writeln('Dart 源码分类失败，请检查文件语法和本地 SDK');
    exitCode = 1;
  }
}
