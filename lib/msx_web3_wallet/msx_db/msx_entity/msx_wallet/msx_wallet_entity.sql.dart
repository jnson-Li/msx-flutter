// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_entity.dart';

// **************************************************************************
// JcDatabaseAnnotationGenerator
// **************************************************************************

const String tableName = 't_Wallet';
const String columnId = 'id';
const String columnChainType = 'a';
const String columnAccount = 'b';
const String columnSource = 'c';
const String columnName = 'd';
const String columnAddress = 'u';
const String columnPubKey = 'w';
const String columnPriKey = 'v';
const String columnSolAddress = 'e';
const String columnSolPubKey = 'f';
const String columnSolPriKey = 'g';
const String columnTronAddress = 'h';
const String columnTronPubKey = 'i';
const String columnTronPriKey = 'j';
const String columnIsBackUp = 'x';
const String columnUserId = 'y';
const String columnData = 'z';
const String columnIsVault = 't';

/// 数据库表初始化sql
const String tableSql = "CREATE TABLE IF NOT EXISTS `$tableName`"
    "("
    "`$columnId` INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,"
    "`$columnChainType` TEXT,"
    "`$columnAccount` INTEGER,"
    "`$columnSource` TEXT,"
    "`$columnName` TEXT,"
    "`$columnAddress` TEXT,"
    "`$columnPubKey` TEXT,"
    "`$columnPriKey` TEXT,"
    "`$columnSolAddress` TEXT,"
    "`$columnSolPubKey` TEXT,"
    "`$columnSolPriKey` TEXT,"
    "`$columnTronAddress` TEXT,"
    "`$columnTronPubKey` TEXT,"
    "`$columnTronPriKey` TEXT,"
    "`$columnIsBackUp` TEXT,"
    "`$columnUserId` TEXT,"
    "`$columnData` TEXT,"
    "`$columnIsVault` TEXT"
    ");";
