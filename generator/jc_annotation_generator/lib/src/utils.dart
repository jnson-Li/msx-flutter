import 'dart:convert';

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:code_builder/code_builder.dart' hide FunctionType;
import 'package:dart_style/dart_style.dart';
import 'package:jc_annotation/jc_annotation.dart';
import 'package:source_gen/source_gen.dart';

const _columnInfoChecker = TypeChecker.fromRuntime(HColumnInfo);

TypeReference referType(String name, [String? uri]) {
  return TypeReference((b) => b
    ..symbol = name
    ..url = uri);
}

TypeReference listify(Reference r, {bool isNullableType = false}) {
  return TypeReference((b) => b
    ..symbol = 'List'
    ..isNullable = isNullableType
    ..types.add(r));
}

TypeReference dartMap2(Reference k, Reference v) {
  return TypeReference((t) => t
    ..symbol = dartMap.symbol
    ..url = dartMap.url
    ..types.add(k)
    ..types.add(v));
}

String? uriFromDartType(DartType dartType) {
  String? uri = dartType.element?.source?.uri.toString();
  if (uri?.contains("dart:") == true) {
    int i = uri!.indexOf("/");
    if (i > 0) {
      uri = uri.substring(0, i);
    }
  }
  return uri;
}

TypeReference dartFuture2(Reference k) {
  return TypeReference((t) => t
    ..symbol = dartFuture.symbol
    ..url = dartFuture.url
    ..types.add(k));
}

TypeReference fieldReferType(FieldElement element) {
  var dartTypeStr = element.type.toString();
  bool nullable = dartTypeStr.endsWith("?");
  String symbol = dartTypeStr.replaceAll("?", "");
  return TypeReference((t) => t
    ..symbol = symbol
    ..isNullable = nullable);
}

TypeReference classReferType(ClassElement element) {
  return referType(element.name, element.source.uri.toString());
}

TypeReference dartClass(Reference classEntity, Reference T) {
  return TypeReference(
    (t) => t
      ..symbol = classEntity.symbol
      ..url = classEntity.url
      ..types.add(T),
  );
}

final assertRef = referType('assert', 'dart:core');
final dartFuture = referType('Future', 'dart:core');
final dartInt = referType('int', 'dart:core');
final dartMap = referType('Map', 'dart:core');
final dartBool = referType('bool', 'dart:core');
final dartString = referType('String', 'dart:core');
final bigInt = referType('BigInt', 'dart:core');
final uint8List = referType('Uint8List', 'dart:typed_data');
final dartDynamic = referType('dynamic', 'dart:core');
final listType = listify(dartDynamic);
final dartVoid = referType('void', 'dart:core');
final dartObject = referType('Object', 'dart:core');

final flutterBaseDao = refer("BaseDao", 'package:msx/web3_wallet/db/dao/base_dao.dart');
final flutterDatabase = refer("Database", 'package:sqflite_common/sqlite_api.dart');

String formatCode(Library lib) {
  final emitter = DartEmitter(allocator: Allocator.simplePrefixing(), useNullSafetySyntax: true);
  String code = DartFormatter(pageWidth: 120).format([lib.accept(emitter)].join('\n\n'));
  return code;
}

String formatCodeByString(String code1) {
  Library lib = Library((l) => l.body..add(CodeExpression(Code(code1))));
  return formatCode(lib);
}

List<FieldElement> getAllFieldElement(ClassElement element) {
  var sqlFields = <FieldElement>[];
  var supertype = element.supertype;
  while (supertype != null) {
    sqlFields.addAll(getValidFieldElement(supertype.element, supertype.element.fields));
    supertype = supertype.element.supertype;
  }
  sqlFields.addAll(getValidFieldElement(element, element.fields));
  return sqlFields;
}

/// 获取有效的fields
List<FieldElement> getValidFieldElement(InterfaceElement element, List<FieldElement> fields) {
  if (element.name == 'Object') {
    return [];
  }
  // fields.removeWhere((f) => isIgnoreField(f));
  return List<FieldElement>.from(fields)..removeWhere((f) => isIgnoreField(f));
}

/// 是否是忽略改field
bool isIgnoreField(FieldElement field) {
  DartObject? obj = _columnInfoChecker.firstAnnotationOf(field);
  bool ignore = false;
  if (obj != null) {
    var reader = ConstantReader(obj);
    ignore = reader.peek("ignore")?.boolValue ?? false;
  }
  return ignore;
}
