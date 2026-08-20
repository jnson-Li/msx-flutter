import 'package:json_annotation/json_annotation.dart';

part 'jc_refer.g.dart';

class JcRefer {
  static const dynamicRefer = '{"symbol":"dynamic","url":"dart:core"}';
  static const dynamicReferN = '{"symbol":"dynamic","url":"dart:core","isNullable":true}';
  static const intRefer = '{"symbol":"int","url":"dart:core"}';
  static const intReferN = '{"symbol":"int","url":"dart:core","isNullable":true}';
  static const doubleRefer = '{"symbol":"double","url":"dart:core"}';
  static const doubleReferN = '{"symbol":"double","url":"dart:core","isNullable":true}';
  static const futureRefer = '{"symbol":"Future","url":"dart:core"}';
  static const futureReferN = '{"symbol":"Future","url":"dart:core","isNullable":true}';
  static const mapRefer = '{"symbol":"Map","url":"dart:core"}';
  static const mapReferN = '{"symbol":"Map","url":"dart:core","isNullable":true}';
  static const boolRefer = '{"symbol":"bool","url":"dart:core"}';
  static const boolReferN = '{"symbol":"bool","url":"dart:core","isNullable":true}';
  static const stringRefer = '{"symbol":"String","url":"dart:core"}';
  static const stringReferN = '{"symbol":"String","url":"dart:core","isNullable":true}';
  static const bigIntRefer = '{"symbol":"BigInt","url":"dart:core"}';
  static const bigIntReferN = '{"symbol":"BigInt","url":"dart:core","isNullable":true}';
  static const colorRefer = '{"symbol":"Color","url":"dart:ui"}';
  static const colorReferN = '{"symbol":"Color","url":"dart:ui","isNullable":true}';
}

@JsonSerializable()
class JcReferJson {
  String? symbol;
  String? url;
  bool? isNullable;
  JcReferJson? bound;
  List<JcReferJson>? types;

  JcReferJson({this.symbol, this.url, this.isNullable, this.bound, this.types});

  factory JcReferJson.fromJson(Map<String, dynamic> json) => _$JcReferJsonFromJson(json);

  Map<String, dynamic> toJson() => _$JcReferJsonToJson(this)..removeWhere((key, value) => value == null);
}
