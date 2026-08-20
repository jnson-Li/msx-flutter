import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/msx_user_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart' as user;

extension MSXUserEntityExtension on user.UserEntity {
  String displayName(BuildContext context) {
    if (name.startsWith("[[mnemonic]]")) {
      return name.replaceFirst("[[mnemonic]]", context.l10n().mnemonic);
    }
    return name;
  }
}

extension MSXUserDaoExtension on MSXUserDao {
  Future<user.UserEntity?> getUserByUserId(String userId) async {
    List<Map<String, Object?>> queryData =
        await db.query(getTableName(), where: '"${user.columnUserId}" = ?', whereArgs: [userId]);
    if (queryData.isEmpty) {
      return null;
    }
    return createEntry(queryData.first);
  }

  Future<user.UserEntity?> getUserByMn(String mn) async {
    List<Map<String, Object?>> queryData =
    await db.query(getTableName(), where: '"${user.columnMnemonic}" = ?', whereArgs: [mn]);
    if (queryData.isEmpty) {
      return null;
    }
    return createEntry(queryData.first);
  }

  Future<List<user.UserEntity?>> getAllUsers() async {
    List<Map<String, Object?>> queryData = await db.query(getTableName());
    if (queryData.isEmpty) {
      return [];
    }
    List<user.UserEntity> userList = [];
    for (int i = 0; i < queryData.length; i++) {
      user.UserEntity tempUserEntity = createEntry(queryData[i]);
      userList.add(tempUserEntity);
    }
    return userList;
  }

  Future<void> updateUserDataByUserId(String userId, String data) async {
    await db.rawUpdate(
        'UPDATE ${getTableName()} SET ${user.columnData} = ? WHERE ${user.columnUserId} = ?', [data, userId]);
  }

  Future<void> removeUserDataByUserId(String userId) async {
    await db.delete(getTableName(), where: '"${user.columnUserId}" = ?', whereArgs: [userId]);
  }
}
