import 'package:build/build.dart';
import 'package:jc_annotation_generator/src/dao_generator.dart';
import 'src/database_generator.dart';

/// database生成器
Builder dbBuilder(BuilderOptions options) {
  return generatorDbFactoryBuilder(options);
}

/// DAO生成器
Builder daoBuilder(BuilderOptions options) {
  return generatorDaoFactoryBuilder(options);
}
