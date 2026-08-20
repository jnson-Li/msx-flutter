// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tx_entity.dart';

// **************************************************************************
// JcDatabaseAnnotationGenerator
// **************************************************************************

const String tableName = 't_Tx';
const String columnId = 'id';
const String columnSenderAddress = 'a';
const String columnToAddress = 'b';
const String columnChainId = 'c';
const String columnNonce = 'd';
const String columnValue = 'e';
const String columnData = 'f';
const String columnTxHash = 'g';
const String columnChain = 'h';
const String columnTxTime = 'i';
const String columnTokenAddress = 'j';
const String columnSymbol = 'k';
const String columnAmount = 'l';
const String columnTxFee = 'm';
const String columnDecimal = 'n';
const String columnUserId = 'o';
const String columnTxType = 'p';
const String columnTxState = 'q';
const String columnAccount = 'r';

/// 数据库表初始化sql
const String tableSql = "CREATE TABLE IF NOT EXISTS `$tableName`"
    "("
    "`$columnId` INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,"
    "`$columnSenderAddress` TEXT,"
    "`$columnToAddress` TEXT,"
    "`$columnChainId` TEXT,"
    "`$columnNonce` INTEGER,"
    "`$columnValue` TEXT,"
    "`$columnData` TEXT,"
    "`$columnTxHash` TEXT,"
    "`$columnChain` TEXT,"
    "`$columnTxTime` TEXT,"
    "`$columnTokenAddress` TEXT,"
    "`$columnSymbol` TEXT,"
    "`$columnAmount` TEXT,"
    "`$columnTxFee` TEXT,"
    "`$columnDecimal` TEXT,"
    "`$columnUserId` TEXT,"
    "`$columnTxType` TEXT,"
    "`$columnTxState` TEXT,"
    "`$columnAccount` INTEGER"
    ");";
