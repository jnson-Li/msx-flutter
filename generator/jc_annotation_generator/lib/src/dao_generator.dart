import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:built_collection/built_collection.dart';
import 'package:dart_style/dart_style.dart';
import 'package:jc_annotation_generator/src/utils.dart';
import 'package:code_builder/code_builder.dart';
import 'package:jc_annotation/jc_annotation.dart' as jc;

import 'package:source_gen/source_gen.dart' as gen;

Map<String, String> dart2DbType = {
  'int': "INTEGER",
  'String': 'TEXT',
};

/// 注解解析
const _primaryKeyChecker = gen.TypeChecker.fromRuntime(jc.HPrimaryKey);
const _columnInfoChecker = gen.TypeChecker.fromRuntime(jc.HColumnInfo);

Builder generatorDaoFactoryBuilder(BuilderOptions options) {
  return gen.LibraryBuilder(
    JcDaoAnnotationGenerator(),
    generatedExtension: '.dao.dart',
  );
}

class JcDaoAnnotationGenerator extends gen.GeneratorForAnnotation<jc.HTable> {
  @override
  String generateForAnnotatedElement(Element element, gen.ConstantReader annotation, BuildStep buildStep) {
    if (element is ClassElement) {
      return _generateClass(element, annotation, buildStep);
    }
    final name = element.displayName;
    throw gen.InvalidGenerationSourceError(
      'Generator cannot target `$name`.',
      todo: 'Remove the [Table] annotation from `$name`.',
    );
  }

  String _generateClass(ClassElement element, gen.ConstantReader annotation, BuildStep buildStep) {
    var table = jc.HTable(name: annotation.peek("name")?.stringValue ?? '');
    final lib = Library((lib) {
      lib.body
        ..add(_genImports(element))
        ..add(
          _genTableDAOClass(
            element,
            annotation,
            table,
          ),
        );
    });

    final emitter = DartEmitter();
    return DartFormatter(pageWidth: 120).format([lib.accept(emitter)].join('\n\n'));
  }

  Code _genImports(ClassElement element) {
    return Code(
      "import '${flutterBaseDao.url}';\n"
      "import '${element.source.uri.toString()}';\n"
      "import '${flutterDatabase.url}';",
    );
  }

// UserDao(Database db) : super(db);

  Class _genTableDAOClass(ClassElement element, gen.ConstantReader annotation, table) {
    String name = element.displayName.replaceAll('Entity', '');
    return Class((f) {
      f
        ..name = name + 'Dao'
        ..extend = dartClass(
          flutterBaseDao,
          refer(element.name, element.source.uri.toString()),
        )
        ..constructors = ListBuilder<Constructor>([
          Constructor(
            (p0) {
              p0.requiredParameters.add(Parameter(
                (p) => p
                  ..name = 'db'
                  ..type = flutterDatabase,
              ));
              p0.initializers = ListBuilder([
                const Code("super(db)"),
              ]);
            },
          )
        ])
        ..methods = ListBuilder([
          _genColumnId(element),
          _genTableName(element),
          _genCreate(element),
        ]);
    });
  }

  Method _genColumnId(ClassElement element) {
    return Method((m) {
      m
        ..name = 'getTableColumnId'
        ..returns = dartString
        ..body = Block((b) {
          b.addExpression(
            const CodeExpression(
              Code('return columnId'),
            ),
          );
        })
        ..docs = ListBuilder(["@override"]);
    });
  }

  Method _genTableName(ClassElement element) {
    return Method((m) {
      m
        ..name = 'getTableName'
        ..returns = dartString
        ..body = Block((b) {
          b.addExpression(
            const CodeExpression(
              Code('return tableName'),
            ),
          );
        })
        ..docs = ListBuilder(["@override"]);
    });
  }

  Method _genCreate(ClassElement element) {
    return Method((m) {
      m
        ..name = 'createEntry'
        ..returns = refer(element.name, element.source.uri.toString())
        ..requiredParameters.add(
          Parameter(
            (p) => p
              ..name = 'map'
              ..type = dartMap2(
                dartString,
                dartDynamic,
              ),
          ),
        )
        ..body = Block((b) {
          b.addExpression(
            CodeExpression(
              Code(
                'return ${element.name}.fromJson(map)',
              ),
            ),
            // refer(element.name, element.source.uri.toString())
          );
        })
        ..docs = ListBuilder(["@override"]);
    });
  }

  // @override
  // String getTableColumnId() {
  //   return dapp.columnId;
  // }

  // @override
  // String getTableName() {
  //   return dapp.tableName;
  // }

  // @override
  // dapp.DAppEntity createEntry(Map<String, Object?> map) {
  //   return dapp.DAppEntity.fromJson(map);
  // }
}
