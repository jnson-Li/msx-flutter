// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_entity.dart';

// **************************************************************************
// JcDatabaseAnnotationGenerator
// **************************************************************************

const String tableName = 't_User';
const String columnId = 'id';
const String columnType = 'a';
const String columnMnemonic = 'b';
const String columnUserId = 'c';
const String columnData = 'u';
const String columnName = 'd';

/// 数据库表初始化sql
const String tableSql = "CREATE TABLE IF NOT EXISTS `$tableName`"
    "("
    "`$columnId` INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,"
    "`$columnType` TEXT,"
    "`$columnMnemonic` TEXT,"
    "`$columnUserId` TEXT,"
    "`$columnData` TEXT,"
    "`$columnName` TEXT"
    ");";
