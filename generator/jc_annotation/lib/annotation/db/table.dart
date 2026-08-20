import 'package:meta/meta_meta.dart';

@Target({TargetKind.classType})
class HTable {
  final String name;

  final List<String>? customPrimaryKey;

  bool get hasCustomPrimaryKey {
    return customPrimaryKey?.isNotEmpty == true;
  }

  const HTable({required this.name, this.customPrimaryKey});
}
