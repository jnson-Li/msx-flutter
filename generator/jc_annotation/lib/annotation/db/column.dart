import 'package:meta/meta_meta.dart';
import 'package:json_annotation/json_annotation.dart';

@Target({TargetKind.field})
class HPrimaryKey {
  final bool autoGenerate;

  const HPrimaryKey({this.autoGenerate = true});
}

typedef HColumnInfo = JsonKey;
