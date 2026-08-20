import 'package:jc_annotation/annotation/db/column.dart';

// flutter packages pub run build_runner build --delete-conflicting-outputs
abstract class MSXBaseEntity<T> {
  ///数据库主键
  @HPrimaryKey(autoGenerate: true)
  int? id;

  MSXBaseEntity({this.id});

  Map<String, dynamic> toJson();

  Map<String, Object?> toMap() {
    return toJson()..removeWhere((key, value) => value == null);
  }
}
