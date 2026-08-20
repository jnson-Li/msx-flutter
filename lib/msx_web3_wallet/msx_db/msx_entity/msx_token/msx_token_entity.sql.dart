// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'token_entity.dart';

// **************************************************************************
// JcDatabaseAnnotationGenerator
// **************************************************************************

const String tableName = 't_Token';
const String columnId = 'id';
const String columnChain = 'a';
const String columnAddress = 'b';
const String columnUserId = 'c';
const String columnAccount = 'd';
const String columnSymbol = 'u';
const String columnDecimal = 'v';
const String columnName = 'x';
const String columnData = 'w';

/// 数据库表初始化sql
const String tableSql = "CREATE TABLE IF NOT EXISTS `$tableName`"
    "("
    "`$columnId` INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,"
    "`$columnChain` TEXT,"
    "`$columnAddress` TEXT,"
    "`$columnUserId` TEXT,"
    "`$columnAccount` INTEGER,"
    "`$columnSymbol` TEXT,"
    "`$columnDecimal` TEXT,"
    "`$columnName` TEXT,"
    "`$columnData` TEXT"
    ");";
