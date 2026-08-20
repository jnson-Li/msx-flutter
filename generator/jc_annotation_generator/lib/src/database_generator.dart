import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:built_collection/built_collection.dart';
import 'package:dart_style/dart_style.dart';
import 'package:source_gen/source_gen.dart';
import 'package:code_builder/code_builder.dart';
import 'package:source_helper/source_helper.dart';
import 'package:jc_annotation/jc_annotation.dart' as jc;

import 'utils.dart';

Map<String, String> dart2DbType = {
  'int': "INTEGER",
  'String': 'TEXT',
};

/// 注解解析
const _primaryKeyChecker = TypeChecker.fromRuntime(jc.HPrimaryKey);
const _columnInfoChecker = TypeChecker.fromRuntime(jc.HColumnInfo);

Builder generatorDbFactoryBuilder(BuilderOptions options) {
  return PartBuilder([JcDatabaseAnnotationGenerator()], ".sql.dart");
}

class JcDatabaseAnnotationGenerator extends GeneratorForAnnotation<jc.HTable> {
  @override
  String generateForAnnotatedElement(Element element, ConstantReader annotation, BuildStep buildStep) {
    if (element is ClassElement) {
      return _generateSql(element, annotation, buildStep);
    }
    final name = element.displayName;
    throw InvalidGenerationSourceError(
      'Generator cannot target `$name`.',
      todo: 'Remove the [Table] annotation from `$name`.',
    );
  }

  String _generateSql(ClassElement element, ConstantReader annotation, BuildStep buildStep) {
    var table = jc.HTable(
      name: annotation.peek("name")?.stringValue ?? '',
      customPrimaryKey: annotation.peek("customPrimaryKey")?.listValue.map((e) => e.toStringValue()!).toList(),
    );
    List<FieldElement> fields = getAllFieldElement(element);
    final lib = Library((lib) {
      lib.body
        ..add(_genTableField(table))
        ..addAll(_genColumnField(table, fields, annotation))
        ..add(_genTableCreateSqlField(fields, annotation, table));
    });

    final emitter = DartEmitter();
    return DartFormatter(pageWidth: 120).format([lib.accept(emitter)].join('\n\n'));
  }

  List<Field> _genColumnField(jc.HTable table, List<FieldElement> fields, ConstantReader annotation) {
    var columnFields = <Field>[];
    for (var e in fields) {
      columnFields.add(Field((f) {
        f
          ..name = "column${e.name.pascal}"
          ..type = refer("String")
          ..modifier = FieldModifier.constant
          ..assignment = Code(escapeDartString(e.newName));
      }));
    }
    return columnFields;
  }

  Field _genTableField(table) {
    return Field((f) {
      f
        ..name = 'tableName'
        ..type = refer("String")
        ..modifier = FieldModifier.constant
        ..assignment = Code(escapeDartString(table.name!));
    });
  }

  Field _genTableCreateSqlField(List<FieldElement> fields, ConstantReader annotation, jc.HTable table) {
    var sqlFields = <String>[];
    _fillFields(fields, sqlFields, table);
    if (table.hasCustomPrimaryKey) {
      var items = table.customPrimaryKey!.map((e) => "`$e`").toList();
      sqlFields.add("PRIMARY KEY (${items.join(",")})");
    }
    for (int i = 0; i < sqlFields.length; i++) {
      if (i != sqlFields.length - 1) {
        sqlFields[i] = "${sqlFields[i]},";
      }
    }
    // String sql = "CREATE TABLE IF NOT EXISTS \$tableName (\"  \"${sqlFields.join(',\"  \"')});";
    String sql = [
      "CREATE TABLE IF NOT EXISTS `\$tableName`",
      '(',
      ...sqlFields,
      ');',
    ].join('"  "');
    return Field((f) {
      f
        ..name = 'tableSql'
        ..type = refer("String")
        ..modifier = FieldModifier.constant
        ..docs = ListBuilder(["/// 数据库表初始化sql"])
        ..assignment = Code("\"$sql\"");
    });
  }

  void _fillFields(List<FieldElement>? fields, sqlFields, table) {
    if (fields == null) {
      return;
    }
    for (var e in fields) {
      sqlFields.add(e.genDatabaseField(table));
    }
  }
}

extension FieldElementExt on FieldElement {
  String get newName {
    DartObject? obj = _columnInfoChecker.firstAnnotationOf(this);
    String? newName;
    if (obj != null) {
      var reader = ConstantReader(obj);
      newName = reader.peek("name")?.stringValue;
    }

    return newName ?? name;
  }

  /// 创建表的field部分;
  String genDatabaseField(jc.HTable table) {
    if (table.hasCustomPrimaryKey) {
      var dbType = dart2DbType[type.element?.name] ?? dart2DbType['String'];
      return "`\$column${name.pascal}` $dbType".trim();
    }
    DartObject? obj = _primaryKeyChecker.firstAnnotationOf(this);
    String info = '';
    if (obj != null) {
      var reader = ConstantReader(obj);
      var autoGenerate = reader.peek("autoGenerate")?.boolValue ?? false;
      info = 'NOT NULL PRIMARY KEY ${autoGenerate ? "AUTOINCREMENT" : ""}';
    }
    var dbType = dart2DbType[type.element?.name] ?? dart2DbType['String'];

    return "`\$column${name.pascal}` $dbType $info".trim();
  }
}
