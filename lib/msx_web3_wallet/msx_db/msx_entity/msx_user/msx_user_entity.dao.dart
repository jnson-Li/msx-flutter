// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// JcDaoAnnotationGenerator
// **************************************************************************

import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_base_dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart';
import 'package:sqflite_common/sqlite_api.dart';

class MSXUserDao extends MSXBaseDao<UserEntity> {
  MSXUserDao(Database db) : super(db);

  @override
  String getTableColumnId() {
    return columnId;
  }

  @override
  String getTableName() {
    return tableName;
  }

  @override
  UserEntity createEntry(Map<String, dynamic> map) {
    return UserEntity.fromJson(map);
  }
}
