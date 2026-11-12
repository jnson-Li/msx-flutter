# 项目数据存储架构文档

## 目录

1. [存储概览](#1-存储概览)
2. [SQLite 数据库（Web3 钱包）](#2-sqlite-数据库web3-钱包)
3. [MMKV 存储（主要 KV 存储）](#3-mmkv-存储主要-kv-存储)
4. [加密 MMKV 实例（Web3 敏感数据）](#4-加密-mmkv-实例web3-敏感数据)
5. [Flutter Secure Storage（生物识别密码）](#5-flutter-secure-storage生物识别密码)
6. [AES 文件加密](#6-aes-文件加密)
7. [文件系统存储](#7-文件系统存储)
8. [运行时内存存储](#8-运行时内存存储)
9. [加密与安全机制](#9-加密与安全机制)

---

## 1. 存储概览

| 存储方式 | 用途 | 文件位置 |
|---|---|---|
| **SQLite (sqflite)** | Web3 钱包数据（用户、钱包、Token、交易） | `JU_WALLET.db` |
| **MMKV (默认实例)** | 用户信息、App 设置、交易偏好、K线参数等 | `lib/msx_untils/msx_mmkv_util.dart` |
| **MMKV (加密实例)** | Web3 钱包密钥、选中链/钱包、DApp 历史等 | `lib/msx_web3_wallet/msx_service/msx_web3_account_service.dart` |
| **Flutter Secure Storage** | Web3 生物识别密码（Android） | `lib/msx_web3_wallet/msx_service/msx_web3_account_biometric.dart` |
| **AES 文件加密** | Web3 生物识别密码（iOS）、字符串加解密 | `lib/msx_aes_file/msx_aes_file.dart` |
| **文件系统** | 用户行为日志、Web3 文件导出、缓存清理 | `path_provider` |
| **内存单例** | 当前用户信息、Token、RiskToken | `lib/msx_manager/msx_case/msx_user_info_case.dart` |

### 初始化顺序（`main.dart`）

```
1. MMKV.initialize()                    → main.dart:110
2. MSXDateBase.initDataBase()           → main.dart:263
3. Riverpod Provider 初始化             → main.dart:213-222
```

---

## 2. SQLite 数据库（Web3 钱包）

### 2.1 基本信息

- **数据库名**: `JU_WALLET.db`（测试: `JU_WALLET_TEST.db`）
- **当前版本**: `5`
- **初始化位置**: `lib/msx_web3_wallet/msx_db/msx_database.dart`
- **路径**: `getDatabasesPath()/JU_WALLET.db`

### 2.2 数据库初始化流程

```dart
// lib/msx_web3_wallet/msx_db/msx_database.dart
class MSXDateBase {
  static Future<void> initDataBase() async {
    jcDateBase = MSXDateBase();
    await jcDateBase._initDateBase();
  }

  _initDateBase() async {
    var path = await _getDbPath();
    // 注册迁移
    MSXMigrationUtils.addMigration(MSXMigration1To2());
    MSXMigrationUtils.addMigration(MSXMigration2To3());
    MSXMigrationUtils.addMigration(MSXMigration3To4());
    MSXMigrationUtils.addMigration(MSXMigration4To5());
    // 打开数据库
    db = await openDatabase(path,
        version: dbVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade);
  }
}
```

### 2.3 表结构

#### t_User（用户身份表）

| 列名 | 实体字段 | 类型 | 说明 |
|---|---|---|---|
| `id` | `id` | INTEGER (PK, AUTO) | 主键 |
| `a` | `type` | TEXT | 用户类型（main/import） |
| `b` | `mnemonic` | TEXT | **AES 加密的助记词** |
| `c` | `userId` | TEXT | 用户 ID |
| `d` | `name` | TEXT | 助记词名称（如 `[[mnemonic]]1`） |
| `u` | `data` | TEXT | 扩展数据 |

**实体文件**: `lib/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart`

#### t_Wallet（钱包表）

| 列名 | 实体字段 | 类型 | 说明 |
|---|---|---|---|
| `id` | `id` | INTEGER (PK, AUTO) | 主键 |
| `a` | `chainType` | TEXT | 链类型（ETH/SOL/TRON） |
| `b` | `account` | INTEGER | 账户序号 |
| `c` | `source` | TEXT | 钱包来源（create/import/hardware） |
| `d` | `name` | TEXT | 钱包名称（如 `[[account]]1`） |
| `u` | `address` | TEXT | EVM 地址 |
| `w` | `pubKey` | TEXT | EVM 公钥 |
| `v` | `priKey` | TEXT | **AES 加密的 EVM 私钥** |
| `e` | `solAddress` | TEXT | Solana 地址 |
| `f` | `solPubKey` | TEXT | Solana 公钥 |
| `g` | `solPriKey` | TEXT | **AES 加密的 Solana 私钥** |
| `h` | `tronAddress` | TEXT | TRON 地址 |
| `i` | `tronPubKey` | TEXT | TRON 公钥 |
| `j` | `tronPriKey` | TEXT | **AES 加密的 TRON 私钥** |
| `x` | `isBackUp` | TEXT | 是否已备份 |
| `y` | `userId` | TEXT | 关联用户 ID |
| `z` | `data` | TEXT | 扩展数据 |
| `t` | `isVault` | TEXT | 是否保险库账户（默认 `false`） |

**实体文件**: `lib/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart`

#### t_Token（自定义 Token 表）

| 列名 | 实体字段 | 类型 | 说明 |
|---|---|---|---|
| `id` | `id` | INTEGER (PK, AUTO) | 主键 |
| `a` | `chain` | TEXT | 链名称 |
| `b` | `address` | TEXT | Token 合约地址 |
| `c` | `userId` | TEXT | 用户 ID |
| `d` | `account` | INTEGER | 账户序号 |
| `u` | `symbol` | TEXT | Token 符号 |
| `v` | `decimal` | TEXT | 精度 |
| `x` | `name` | TEXT | Token 名称 |
| `w` | `data` | TEXT | 扩展数据 |

**实体文件**: `lib/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart`

#### t_Tx（交易记录表）

| 列名 | 实体字段 | 类型 | 说明 |
|---|---|---|---|
| `id` | `id` | INTEGER (PK, AUTO) | 主键 |
| `a` | `senderAddress` | TEXT | 发送方地址 |
| `b` | `toAddress` | TEXT | 接收方地址 |
| `c` | `chainId` | TEXT | 链 ID |
| `d` | `nonce` | INTEGER | 交易 nonce |
| `e` | `value` | TEXT | 交易金额 |
| `f` | `data` | TEXT | 交易数据 |
| `g` | `txHash` | TEXT | 交易哈希 |
| `h` | `chain` | TEXT | 链名称 |
| `i` | `txTime` | TEXT | 交易时间 |
| `j` | `tokenAddress` | TEXT | Token 地址 |
| `k` | `symbol` | TEXT | Token 符号 |
| `l` | `amount` | TEXT | 数量 |
| `m` | `txFee` | TEXT | 手续费 |
| `n` | `decimal` | TEXT | 精度 |
| `o` | `userId` | TEXT | 用户 ID |
| `p` | `txType` | TEXT | 交易类型（dApp/transfer） |
| `q` | `txState` | TEXT | 交易状态（pending/success/failure/missing） |
| `r` | `account` | INTEGER | 账户序号 |

**实体文件**: `lib/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart`

### 2.4 DAO 层

**DAO 入口**: `lib/msx_web3_wallet/msx_db/msx_dao.dart`

```dart
class MSXDao {
  static MSXDao ins = MSXDao._();
  MSXUserDao get user => _userDao ??= MSXUserDao(MSXDateBase.jcDateBase.db);
  MSXWalletDao get wallet => _walletDao ??= MSXWalletDao(MSXDateBase.jcDateBase.db);
  MSXTokenDao get token => _tokenDao ??= MSXTokenDao(MSXDateBase.jcDateBase.db);
  MSXTxDao get tx => _txDao ??= MSXTxDao(MSXDateBase.jcDateBase.db);
}
```

**使用示例**:
```dart
// 插入钱包
await MSXDao.ins.wallet.insert(walletEntity);
// 查询用户所有钱包
List<WalletEntity> wallets = await MSXDao.ins.wallet.getAllWalletsByUserId(userId);
// 删除交易记录
await MSXDao.ins.tx.removeByByUserId(userId: userId, account: account);
```

**BaseDao 提供的方法**（`lib/msx_web3_wallet/msx_db/msx_dao/msx_base_dao.dart`）:

| 方法 | 说明 |
|---|---|
| `insert(T t)` | 插入，返回带 id 的实体 |
| `insertOrUpdate(T t)` | 有 id 则更新，无则插入 |
| `update(T t)` | 更新 |
| `updateList(List<T> list)` | 批量更新（事务） |
| `getEntityById(int id)` | 按 ID 查询 |
| `getAllEntity()` | 查询全部 |
| `queryEntities(Map params, {limit, orderBy})` | 条件查询 |
| `remove(T t)` | 删除单条 |
| `removeAll()` | 删除全部 |

### 2.5 数据库迁移

迁移框架定义在 `lib/msx_web3_wallet/msx_db/msx_migration/msx_base_migration.dart`：

| 版本 | 迁移文件 | 内容 |
|---|---|---|
| 1 → 2 | `msx_migration_1_2.dart` | 新增 `t_Tx` 交易记录表 |
| 2 → 3 | `msx_migration_2_3.dart` | `t_Tx`/`t_Token` 新增 `account` 列；`t_Wallet`/`t_User` 新增 `name` 列；填充默认名称 |
| 3 → 4 | `msx_migration_3_4.dart` | `t_Wallet` 新增 Solana 和 TRON 地址/公钥/私钥列（6 列） |
| 4 → 5 | `msx_migration_4_5.dart` | `t_Wallet` 新增 `isVault` 列（保险库标识） |

---

## 3. MMKV 存储（主要 KV 存储）

### 3.1 封装工具类

**文件**: `lib/msx_untils/msx_mmkv_util.dart`（422 行）

`MSXMMKVUtil` 是项目的 MMKV 封装层，提供静态方法：

| 方法 | 类型 | 说明 |
|---|---|---|
| `initialize({rootDir, groupDir, logLevel})` | `Future<String>` | 初始化 MMKV |
| `setString(key, value, {instanceId})` | `bool` | 存储字符串 |
| `getString(key, {defaultValue, instanceId})` | `String?` | 读取字符串 |
| `setBool(key, value, {instanceId})` | `bool` | 存储布尔值 |
| `getBool(key, {defaultValue, instanceId})` | `bool?` | 读取布尔值 |
| `setInt(key, value, {instanceId})` | `bool` | 存储整数 |
| `getInt(key, {defaultValue, instanceId})` | `int?` | 读取整数 |
| `setDouble(key, value, {instanceId})` | `bool` | 存储浮点数 |
| `getDouble(key, {defaultValue, instanceId})` | `double?` | 读取浮点数 |
| `setStringList(key, value, {instanceId})` | `bool` | 存储字符串列表（JSON 序列化） |
| `getStringList(key, {instanceId})` | `List<String>?` | 读取字符串列表 |
| `setObject(key, object, {instanceId})` | `bool` | 存储对象（JSON 序列化） |
| `getObject(key, fromJson, {instanceId})` | `T?` | 读取对象 |
| `setObjectList(key, objects, {instanceId})` | `bool` | 存储对象列表 |
| `getObjectList(key, fromJson, {instanceId})` | `List<T>?` | 读取对象列表 |
| `remove(key, {instanceId})` | `bool` | 删除单个 key |
| `removeAll(keys, {instanceId})` | `int` | 批量删除 |
| `clearAll({keepSpace, instanceId})` | `void` | 清空所有数据 |
| `containsKey(key, {instanceId})` | `bool` | 检查 key 是否存在 |
| `getAllKeys({filterExpire, instanceId})` | `List<String>` | 获取所有 key |

所有方法均有对应的 `Async` 异步版本（如 `setStringAsync`、`getStringAsync`）。

### 3.2 实例管理

```dart
// 默认实例（未加密）
static MMKV get defaultInstance {
  _defaultInstance ??= MMKV.defaultMMKV();
  return _defaultInstance!;
}

// 加密实例（通过 id 和 cryptKey 创建）
static MMKV getInstance({required String id, String? cryptKey, ...}) {
  if (_instances.containsKey(id)) return _instances[id]!;
  final instance = MMKV(id, mode: mode, cryptKey: cryptKey, ...);
  _instances[id] = instance;
  return instance;
}
```

### 3.3 全量 Key 清单

以下所有 Key 均存储在 **默认 MMKV 实例**（未加密）中，除非另有说明。

#### 3.3.1 用户与认证

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `jc-userinfo` | String (JSON) | `msx_user_info_manager.dart` | 21 | 用户信息 JSON（含 token，**明文存储**） |
| `kGesturePasswordValueKey` | String | `msx_str_constants.dart` | 10 | Android 手势密码（AES 加密后存储） |
| `kLocalAuthIsOpen` | bool | `msx_str_constants.dart` | 16 | iOS 本地认证开关（Face ID/Touch ID） |
| `hasFinger` | bool | `msx_str_constants.dart` | 18 | Android 指纹/生物识别开关 |
| `userNameVisible` | bool | `msx_user_center_prefs.dart` | 10 | 用户名是否显示 |
| `securityTipVisible` | bool | `msx_user_center_prefs.dart` | 22 | 安全提示是否显示 |
| `kRegisterGuideTimestamp` | int | `msx_futures_keys.dart` | 92 | 注册引导页显示时间戳 |
| `kIsFromRegisterGuideKey` | int | `msx_futures_keys.dart` | 94 | 是否来自注册引导（0/1） |

#### 3.3.2 登录历史

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `loginUser-Cache` | String (JSON) | `msx_login_repository.dart` | 66 | 登录历史（loginType, userName, country） |
| `prompt_local_auth` | — | `msx_login_repository.dart` | 68 | 本地认证提示 |

#### 3.3.3 App 设置与本地化

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `language_code` | String | `msx_localization_utils.dart` | 58 | 用户选择的语言代码 |
| `is_user_setting_language` | bool | `msx_localization_utils.dart` | 59 | 是否手动设置过语言 |
| `app_theme` | String | `msx_app_theme_utils.dart` | 31 | App 主题偏好（light/dark/system） |
| `flutter_up_down_color_settings` | String | `msx_str_constants.dart` | 12 | 涨跌颜色方案（绿涨红跌/红涨绿跌） |
| `convertCurrency` | String | `msx_convert_repository.dart` | 20 | 法币转换单位（USD/CNY 等） |

#### 3.3.4 钱包与资产显示

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `isVisibleMarginNoAsset` | bool | `msx_wallet_prefs.dart` | 8 | 显示/隐藏零资产保证金账户 |
| `isVisibleNoOverViewAsset` | bool | `msx_wallet_prefs.dart` | 14 | 显示/隐藏零资产总览账户 |
| `asset_isEyes` | bool | `msx_wallet_prefs.dart` | 27 | 隐藏/显示资产金额（隐私开关） |
| `isVisibleNoSpotAsset` | bool | `msx_wallet_prefs.dart` | 40 | 显示/隐藏零资产现货账户 |
| `isVisibleFuturesUNoAsset` | bool | `msx_wallet_prefs.dart` | 60,67 | 显示/隐藏零资产 U 本位合约 |
| `isVisibleFuturesBNoAsset` | bool | `msx_wallet_prefs.dart` | 73,79 | 显示/隐藏零资产币本位合约 |
| `isVisibleFinancialNoAsset` | bool | `msx_wallet_prefs.dart` | 86,93 | 显示/隐藏零资产理财账户 |
| `kRechargeNoMoreList` | StringList (JSON) | `msx_str_constants.dart` | 20 | 充值方式"不再显示"列表 |

#### 3.3.5 现货交易偏好

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `spot-symbol` | String | `msx_spot_trade_prefs.dart` | 19 | 上次选择的现货交易对 |
| `margin-symbol` | String | `msx_spot_trade_prefs.dart` | 20 | 上次选择的杠杆交易对 |
| `etf-symbol` | String | `msx_spot_trade_prefs.dart` | 17 | 上次选择的 ETF 交易对 |
| `limitOrderPopup` | bool | `msx_spot_trade_prefs.dart` | 95 | 限价单确认弹窗 |
| `marketOrderPopup` | bool | `msx_spot_trade_prefs.dart` | 111 | 市价单确认弹窗 |
| `profitOrderPopup` | bool | `msx_spot_trade_prefs.dart` | 127 | 止盈止损单确认弹窗 |
| `trackOrderPopup` | bool | `msx_spot_trade_prefs.dart` | 143 | 追踪单确认弹窗 |
| `spotOrderLayout` | String | `msx_spot_trade_prefs.dart` | 159 | 现货下单面板布局（left/right） |
| `clickInputPrice` | bool | `msx_spot_trade_prefs.dart` | 175 | 点击 K 线填充价格 |
| `depthBringAmount` | bool | `msx_spot_trade_prefs.dart` | 191 | 点击深度带入数量 |
| `continuouslyPlacingOrders` | bool | `msx_spot_trade_prefs.dart` | 207 | 连续下单开关 |
| `spotTradeOrdersSelect` | bool | `msx_spot_trade_prefs.dart` | 226 | 当前订单隐藏其他币对（现货） |
| `leverTradeOrdersSelect` | bool | `msx_spot_trade_prefs.dart` | 227 | 当前订单隐藏其他币对（杠杆） |
| `spotTradeAssetsSelect` | bool | `msx_spot_trade_prefs.dart` | 246 | 隐藏零资产筛选 |
| `tradeHistorySelectCancelBtn` | bool | `msx_spot_trade_prefs.dart` | 262 | 交易历史显示撤单按钮 |
| `showIndent` | bool | `msx_spot_trade_prefs.dart` | 278 | 显示缩进数字 |
| `spotDepthType` | int | `msx_spot_trade_prefs.dart` | 339 | 现货深度显示类型（0-3） |
| `auscmShowTime` | String | `msx_spot_trade_prefs.dart` | 42 | AUSCM 行情弹窗显示时间 |
| `auscmNotShow` | bool | `msx_spot_trade_prefs.dart` | 55 | 今日不再显示 AUSCM 弹窗 |
| `xfrShowTime` | String | `msx_spot_trade_prefs.dart` | 69 | XFR 行情弹窗显示时间 |
| `xfrNotShow` | bool | `msx_spot_trade_prefs.dart` | 82 | 今日不再显示 XFR 弹窗 |
| `tradeFinancialTipsHideUntil` | int | `msx_spot_trade_prefs.dart` | 311 | 理财提示隐藏截止时间戳（直接 `MMKV.defaultMMKV()`） |

#### 3.3.6 链上交易偏好（Web3 DEX）

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `onChain-symbol` | String (JSON) | `msx_on_chain_pres.dart` | 13 | 上次选择的链上交易对（Map） |
| `onChainLimitOrderPopup` | bool | `msx_on_chain_pres.dart` | 29 | 链上限价单确认弹窗 |
| `onChainMarketOrderPopup` | bool | `msx_on_chain_pres.dart` | 45 | 链上市价单确认弹窗 |
| `onChainTradeLayout` | String | `msx_on_chain_pres.dart` | 61 | 链上下单面板布局 |
| `OnChainTradeOrdersSelect` | bool | `msx_on_chain_pres.dart` | 125 | 链上订单隐藏当前币对 |
| `OnChainRiskNoticeAlterFlag` | String (JSON) | `msx_on_chain_risk_notice_manager.dart` | 15 | 风险提示抑制标记（直接 `MMKV.defaultMMKV()`） |

#### 3.3.7 合约交易偏好

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `kJCOpenDrawerIndex` | int | `msx_futures_keys.dart` | 13 | 合约抽屉最后打开索引 |
| `kJCCoinSelectedPrice` | int | `msx_futures_keys.dart` | 11 | 选择的价格类型（最新/标记） |
| `kJCCurrentDepthChoose` | int | `msx_futures_keys.dart` | 15 | 当前深度显示选择 |
| `kJCOrderLayoutType` | int | `msx_futures_keys.dart` | 17 | 合约下单布局类型 |
| `kJCFuturesTpSlBoxChooseUType` | bool | `msx_futures_keys.dart` | 19 | 止盈止损弹窗 U 本位选项 |
| `kJCFuturesTpSlBoxChooseCType` | bool | `msx_futures_keys.dart` | 21 | 止盈止损弹窗币本位选项 |
| `kJCFuturesTpSlBoxChooseSimUType` | bool | `msx_futures_keys.dart` | 23 | 模拟止盈止损 U 本位选项 |
| `kJCFuturesTpSlBoxChooseSimCType` | bool | `msx_futures_keys.dart` | 25 | 模拟止盈止损币本位选项 |
| `kJCFuturesTpSlModeWidget` | bool | `msx_futures_keys.dart` | 27 | 止盈止损模式弹窗"不再显示" |
| `kJCFuturesCouponsNoPrompt` | bool | `msx_futures_keys.dart` | 29 | 优惠券弹窗"不再提示" |
| `kJCFuturesModifyOrderDialog` | bool | `msx_futures_keys.dart` | 31 | 改单确认弹窗"不再显示" |
| `kJCIsShowReveresDialogType` | int | `msx_futures_keys.dart` | 9 | 反向开仓弹窗状态 |
| `kFuturesSettingsLimitOrderIsOn` | bool | `msx_futures_keys.dart` | 35 | 合约限价单确认弹窗开关 |
| `kFuturesSettingsMarketOrderIsOn` | bool | `msx_futures_keys.dart` | 37 | 合约市价单确认弹窗开关 |
| `kFuturesSettingsPlanOrderIsOn` | bool | `msx_futures_keys.dart` | 39 | 合约计划单确认弹窗开关 |
| `kFuturesSettingsTrackOrderIsOn` | bool | `msx_futures_keys.dart` | 41 | 合约追踪单确认弹窗开关 |
| `kFuturesSettingsKlineIsOn` | bool | `msx_futures_keys.dart` | 43 | 点击 K 线填充价格（合约） |
| `kContinuouslyPlacingOrdersIsOn` | bool | `msx_futures_keys.dart` | 47 | 连续下单开关（合约） |
| `profitAlertsIsOn` | bool | `msx_futures_keys.dart` | 49 | 盈利提醒通知开关 |
| `kTradePageShowKchartPosition` | int | `msx_futures_keys.dart` | 52 | K 线图位置（0=顶部/1=底部） |
| `kTrackingOrdersTipsIsOn` | bool | `msx_futures_keys.dart` | 66 | 合约限价跟单提示"不再显示" |
| `kFuturesShowPowerSubsidy` | bool | `msx_futures_keys.dart` | 68 | 显示算力补贴标识 |
| `kFuturesPlateListCacheUBased` | StringList (JSON) | `msx_futures_keys.dart` | 60 | U 本位合约板块列表缓存 |
| `kFuturesPlateListCacheCBased` | StringList (JSON) | `msx_futures_keys.dart` | 62 | 币本位合约板块列表缓存 |
| `kFuturesPositionOrdersLeaderSort` | StringList (JSON) | `msx_futures_keys.dart` | 58 | 持仓/订单/跟单排序配置 |
| `cacheKey_SymbolName_coinType${coinType.value}` | String | `msx_futures_keys.dart` | 5 | 各市场类型最后选择的合约名称（动态 key） |

#### 3.3.8 合约搜索历史

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `kFuturesDrawerSearchHistoryDataUBased` | StringList (JSON) | `msx_futures_keys.dart` | 54 | U 本位合约搜索历史 |
| `kFuturesDrawerSearchHistoryDataCBased` | StringList (JSON) | `msx_futures_keys.dart` | 56 | 币本位合约搜索历史 |

#### 3.3.9 跟单交易

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `noTips` | bool | `msx_copy_trade_prefs.dart` | 13 | 跟单"不再提示" |
| `futuresCanCopy` | bool | `msx_copy_trade_prefs.dart` | 31 | 合约跟单筛选：显示可跟单交易员 |
| `spotCanCopy` | bool | `msx_copy_trade_prefs.dart` | 31 | 现货跟单筛选：显示可跟单交易员 |
| `futuresRecentDays` | String | `msx_copy_trade_prefs.dart` | 51 | 合约跟单时间范围选择 |
| `spotRecentDays` | String | `msx_copy_trade_prefs.dart` | 51 | 现货跟单时间范围选择 |
| `futuresSortType` | String | `msx_copy_trade_prefs.dart` | 73 | 合约跟单排序类型 |
| `spotSortType` | String | `msx_copy_trade_prefs.dart` | 73 | 现货跟单排序类型 |
| `futuresSortDirection` | String | `msx_copy_trade_prefs.dart` | 76 | 合约跟单排序方向（asc/desc） |
| `spotSortDirection` | String | `msx_copy_trade_prefs.dart` | 76 | 现货跟单排序方向（asc/desc） |

#### 3.3.10 股票交易偏好

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `stock-symbol` | String | `msx_stock_trade_prefs.dart` | 11 | 上次选择的股票交易对 |
| `stockTradeOrdersSelect` | bool | `msx_stock_trade_prefs.dart` | 29 | 股票订单隐藏其他标的 |
| `stockTradeAssetsSelect` | bool | `msx_stock_trade_prefs.dart` | 46 | 隐藏零资产股票 |
| `stockLimitOrderPopup` | bool | `msx_stock_trade_prefs.dart` | 62 | 股票限价单确认弹窗 |
| `stockMarketOrderPopup` | bool | `msx_stock_trade_prefs.dart` | 78 | 股票市价单确认弹窗 |
| `stockClickInputPrice` | bool | `msx_stock_trade_prefs.dart` | 94 | 点击 K 线填充股票价格 |
| `stockDepthBringAmount` | bool | `msx_stock_trade_prefs.dart` | 110 | 点击深度带入股票数量 |
| `stockContinuouslyPlacingOrders` | bool | `msx_stock_trade_prefs.dart` | 126 | 股票连续下单 |
| `stockOrderLayout` | String | `msx_stock_trade_prefs.dart` | 142 | 股票下单面板布局 |

#### 3.3.11 K 线图表

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `lastPriceDisplay` | bool | `msx_kline_prefs.dart` | 38 | 显示最新价 |
| `countDownDisplay` | bool | `msx_kline_prefs.dart` | 50 | 显示倒计时 |
| `depthPriceDisplay` | bool | `msx_kline_prefs.dart` | 62 | 显示深度价格 |
| `currentEntrustDisplay` | bool | `msx_kline_prefs.dart` | 74 | 显示当前委托 |
| `historyEntrustDisplay` | bool | `msx_kline_prefs.dart` | 86 | 显示历史委托 |
| `holdPosDisplay` | bool | `msx_kline_prefs.dart` | 98 | 显示持仓 |
| `chartHeight` | double | `msx_kline_prefs.dart` | 110 | K 线图高度（默认 330） |
| `klineLandStyle` | int | `msx_kline_prefs.dart` | 122 | K 线阳线样式索引 |
| `CrossFloatingLayer` | int | `msx_kline_prefs.dart` | 134 | 十字光标样式 |
| `scaleStyle` | int | `msx_kline_prefs.dart` | 146 | 缩放样式（柱状/线状） |
| `ma` | String (JSON) | `msx_kline_indicator_prefs.dart` | 37 | MA 指标参数 |
| `ema` | String (JSON) | `msx_kline_indicator_prefs.dart` | 53 | EMA 指标参数 |
| `boll` | String (JSON) | `msx_kline_indicator_prefs.dart` | 69 | BOLL 指标参数 |
| `sar` | String (JSON) | `msx_kline_indicator_prefs.dart` | 85 | SAR 指标参数 |
| `macd` | String (JSON) | `msx_kline_indicator_prefs.dart` | 101 | MACD 指标参数 |
| `kdj` | String (JSON) | `msx_kline_indicator_prefs.dart` | 117 | KDJ 指标参数 |
| `rsi` | String (JSON) | `msx_kline_indicator_prefs.dart` | 133 | RSI 指标参数 |
| `wr` | String (JSON) | `msx_kline_indicator_prefs.dart` | 149 | WR 指标参数 |
| `obv` | String (JSON) | `msx_kline_indicator_prefs.dart` | 165 | OBV 指标参数 |
| `stochRSI` | String (JSON) | `msx_kline_indicator_prefs.dart` | 181 | StochRSI 指标参数 |
| `spotSelectedInterval` | String | `msx_k_line_data_prefs.dart` | 39 | 选择的 K 线时间周期（现货） |
| `futuresSelectedInterval` | String | `msx_k_line_data_prefs.dart` | 80 | 选择的 K 线时间周期（合约） |
| `onChainSelectedInterval` | String | `msx_k_line_data_prefs.dart` | 50 | 选择的 K 线时间周期（链上） |
| `stockSelectedInterval` | String | `msx_k_line_data_prefs.dart` | 44 | 选择的 K 线时间周期（股票） |
| `spotSortIntervals` | StringList (JSON) | `msx_k_line_data_prefs.dart` | 95 | 时间周期排序（现货） |
| `futuresSortIntervals` | StringList (JSON) | `msx_k_line_data_prefs.dart` | 148 | 时间周期排序（合约） |
| `onChainSortIntervals` | StringList (JSON) | `msx_k_line_data_prefs.dart` | 109 | 时间周期排序（链上） |
| `stockSortIntervals` | StringList (JSON) | `msx_k_line_data_prefs.dart` | 102 | 时间周期排序（股票） |
| `mainStates` | StringList (JSON) | `msx_k_line_data_prefs.dart` | 177 | 主图指标状态（ma/ema/boll/sar） |
| `secondaryStates` | StringList (JSON) | `msx_k_line_data_prefs.dart` | 225 | 副图指标状态（vol/macd/kdj/rsi/wr/obv/stochrsi） |
| `klineDrawLinesKey` | String (JSON) | `msx_k_line_keys.dart` | 2 | K 线图用户画线数据 |
| `klineDrawToolkitLastOffsetKey` | StringList (JSON) | `msx_k_line_keys.dart` | 5 | 画线工具最后位置 [dx, dy] |

#### 3.3.12 行情自选

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `optionalSymbolList` | String (JSON) | `msx_quota_prefs.dart` | 11 | 现货自选列表 |
| `optionalSymbolListFutures` | String (JSON) | `msx_futures_quota_prefs.dart` | 13 | 合约自选列表 |
| `stocksOptionalSymbolList` | String (JSON) | `msx_stocks_favorite_prefs.dart` | 10 | 股票自选列表 |
| `onChainOptionalCacheNewKey` | String (JSON) | `msx_on_chain_quota_prefs.dart` | 13 | 链上自选列表（当前 key） |
| `onChainOptionalSymbolList` | String (JSON) | `msx_on_chain_quota_prefs.dart` | 12 | 链上自选列表（旧 key，已迁移） |

#### 3.3.13 服务端配置缓存

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `spotMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 22 | 现货市场配置 |
| `currencyConfig` | String (JSON) | `msx_config_prefs.dart` | 45 | 币种配置 |
| `leverMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 68 | 杠杆市场配置 |
| `uFuturesMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 98 | U 本位合约配置 |
| `bFuturesMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 98 | 币本位合约配置 |
| `etfMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 123 | ETF 市场配置 |
| `p2pMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 150 | P2P/OTC 市场配置 |
| `currencyConvert` | String (JSON) | `msx_config_prefs.dart` | 177 | 币种转换价格映射 |
| `stocksMarketConfig` | String (JSON) | `msx_config_prefs.dart` | 200 | 股票市场配置 |

#### 3.3.14 首页

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `kAdShowHistoryKeyV2` | String | `msx_home_ad_util.dart` | 15 | 上次广告/Banner 显示配置 |
| `kAdShowHistoryKey` | StringList (JSON) | `msx_home_ad_util.dart` | 63 | 广告/Banner 显示历史 ID |
| `home_card_config` | String (JSON) | `msx_home_card_storage_service.dart` | 9 | 首页卡片布局配置（直接 `MMKV.defaultMMKV()`） |
| `homeRankingIndexCacheKey` | String | `msx_market_ranking_list_controller.dart` | 38 | 首页行情排行标签索引 |
| `home_community_discover` | String (JSON) | `msx_home_community_cache.dart` | 10 | 首页社区发现缓存（直接 `MMKV.defaultMMKV()`） |
| `home_community_announcements` | String (JSON) | `msx_home_community_cache.dart` | 11 | 首页社区公告缓存 |
| `${item.path}_isNewFlag` | bool | `msx_home_bar.dart` | 164 | 首页操作项新标（动态 key） |

#### 3.3.15 搜索历史

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `HOME_SEARCH_HISTORY_KEY` | StringList (JSON) | `msx_search_repository.dart` | 128 | 首页搜索历史 |

#### 3.3.16 P2P / 支付

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `chooseP2pFait` | String | `msx_p2p_data_store.dart` | 4 | 上次选择的 P2P 法币 |
| `P2P_PRICE_NOTIFICATION_FAIT_KEY` | String | `msx_p2p_data_store.dart` | 5 | P2P 价格通知法币 |
| `buyOnboardingGuide` | bool | `msx_p2p_keys.dart` | 1 | 买入 P2P 新手引导 |
| `sellOnboardingGuide` | bool | `msx_p2p_keys.dart` | 2 | 卖出 P2P 新手引导 |
| `p2p_purchase_cancel_tip` | bool | `msx_p2p_purchase_buy_dialog.dart` | 8 | P2P 购买取消提示"不再显示" |
| `apply_jucard_info` | String (JSON) | `msx_cexcard_prefs.dart` | 20 | JuCard 申请信息缓存 |

#### 3.3.17 通知

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `SpotReadPopularActivityIdsV2` | StringList (JSON) | `msx_notification_popular_activity_utils.dart` | 8 | 已读现货热门活动通知 ID |
| `FuturesReadPopularActivityIdsV2` | StringList (JSON) | `msx_notification_popular_activity_utils.dart` | 9 | 已读合约热门活动通知 ID |

#### 3.3.18 App 基础设施

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `msx_check_version_last_alert_build` | int | `msx_version_reminder_store.dart` | 8 | 上次版本检查弹窗 build 号；全新 App 仅使用 MSX 键 |
| `msx_check_version_last_alert_timestamp` | int | `msx_version_reminder_store.dart` | 9 | 上次版本检查弹窗时间戳；同一 build 七天内不重复提醒 |
| `rate_app_last_shown_timestamp` | int | `msx_rate_app_store_manager.dart` | 23 | 上次评分弹窗显示时间戳 |
| `set-country-time` | int | `msx_home_repository.dart` | 471 | 上次国家选择弹窗显示时间 |

#### 3.3.19 开发工具

| Key | 类型 | 文件 | 行号 | 说明 |
|---|---|---|---|---|
| `jc_env` | — | `msx_dev_tool_sp.dart` | 51 | 环境配置 |
| `api_pip_id` | — | `msx_dev_tool_sp.dart` | 61 | API 管道 ID |
| `proxy_ip` | — | `msx_dev_tool_sp.dart` | 71 | 代理 IP |
| `proxy_port` | — | `msx_dev_tool_sp.dart` | 81 | 代理端口 |
| `dev_tool_open`（历史键，已停用） | — | — | — | 不再读写；关闭调试工具仅本次运行生效，下次进程启动恢复，仍受包类型限制 |

---

## 4. 加密 MMKV 实例（Web3 敏感数据）

### 4.1 实例配置

```dart
// lib/msx_web3_wallet/msx_service/msx_web3_account_service.dart:38
final _secureStorage = MMKV(mmkvMapId, cryptKey: mmkvKey);

// lib/msx_web3_wallet/msx_service/msx_web3_account_const.dart
const String mmkvMapId = "szClo3Qdh8";
const String mmkvKey = "8yeQPlM3vrBzca6NMSdjRSc8L4OeBIuZboxhh81JQos=";
```

### 4.2 加密 MMKV Key 清单

| Key | 类型 | 行号 | 说明 |
|---|---|---|---|
| `keyAES` ("aes") | String | 623-629 | **加密后的 AES 密钥**（用于解密钱包私钥/助记词） |
| `keySelectedChain` | String | 672,699 | 当前选中的链 ID |
| `keySelectWallet` | String (JSON) | 704-711 | 当前选中的钱包（{userId, account}） |
| `keyWalletIndex` | int | 743-750 | 钱包名称序号 |
| `keyMnemonicIndex` | int | 762-769 | 助记词名称序号 |
| `keyBiometricIndex` | int | 771-778 | 生物识别开关（0=关闭, 1=开启） |
| `keyInventDappModel` | String (JSON) | 831-833,942 | DApp 访问历史 |
| `keyCollectDappModel` | String (JSON) | 836-903 | DApp 收藏列表 |
| `keySearchHistoryMode` | String (JSON) | 906-939 | DApp 搜索历史 |
| `key60DayDate` | int | 956-963 | 60 天数据清理时间戳 |
| `keyAddressBook` | String (JSON) | 971-1135 | 地址簿 |

### 4.3 使用方式

```dart
// 写入
_secureStorage.encodeString(keyAES, encryptedKey);
_secureStorage.encodeInt(keyBiometricIndex, 1);

// 读取
String? aesKey = _secureStorage.decodeString(keyAES);
int? index = _secureStorage.decodeInt(keyBiometricIndex, defaultValue: 0);

// 清空（钱包重置时调用）
await _secureStorage.clearAll();
```

---

## 5. Flutter Secure Storage（生物识别密码）

### 5.1 配置

```dart
// lib/msx_web3_wallet/msx_service/msx_web3_account_biometric.dart:14-17
final androidStorage = FlutterSecureStorage(
    aOptions: const AndroidOptions(
      encryptedSharedPreferences: true,  // Android: 使用 EncryptedSharedPreferences
    ));
```

### 5.2 密钥派生

```dart
String get secretKey {
  return MSXAppInfoManager().appInfo?.deviceId ?? "0m6BDFl0Ekq8kAI4PVI8XEsnKNkWoGxA";
  //                                    fallback 硬编码                                   ↑
}
```

### 5.3 保存密码

```dart
Future<bool> savePwd(String pwd) async {
  if (Platform.isAndroid) {
    // Android: SHA-512(secretKey) 作为存储 key
    final bytesSecretKey = utf8.encode(secretKey);
    final key = sha512.convert(bytesSecretKey).toString();
    await androidStorage.write(key: key, value: pwd);
  } else {
    // iOS: AES 文件加密存储到 Documents 目录
    final encryptor = MSXAESFileEncryptor(secretKey);
    var encryptedFile = await encryptor.encryptAndWrite(pwd);
    return encryptedFile.success;
  }
}
```

### 5.4 读取密码

```dart
Future<String> _getPwd() async {
  if (Platform.isAndroid) {
    final bytesSecretKey = utf8.encode(secretKey);
    final key = sha512.convert(bytesSecretKey).toString();
    return await androidStorage.read(key: key);
  } else {
    final encryptor = MSXAESFileEncryptor(secretKey);
    final decryptedContent = await encryptor.readAndDecrypt();
    return decryptedContent.decryptedContent;
  }
}
```

---

## 6. AES 文件加密

### 6.1 实现

**文件**: `lib/msx_aes_file/msx_aes_file.dart`（201 行）

```dart
class MSXAESFileEncryptor {
  static const int _keyLength = 32;
  static const int _ivLength = 16;
  static const int _chunkSize = 1024;

  MSXAESFileEncryptor(String secretKey) {
    // 密钥派生: SHA-512(secretKey) → 取前 32 字节
    final processedKey = _processKey(secretKey);
    _encrypter = Encrypter(AES(processedKey, mode: AESMode.cbc));
    // 文件名: MD5(secretKey)
    final name = md5.convert(utf8.encode(secretKey)).toString();
    setFileName(name);
  }
}
```

### 6.2 加密文件操作

| 方法 | 说明 |
|---|---|
| `encryptAndWrite(String content)` | 加密字符串并写入文件（IV 前置 + 分块写入） |
| `readAndDecrypt()` | 读取文件并解密 |
| `encrypt(String plaintext)` | 加密字符串，返回 base64（IV + 密文） |
| `decrypt(String encryptedText)` | 解密 base64 字符串 |

### 6.3 文件位置

加密文件存储在 `getApplicationDocumentsDirectory()` 目录下，文件名为密钥的 MD5 哈希值。

### 6.4 使用场景

- **iOS Web3 密码存储**: `MSXWeb3AccountBiometric` 通过 `MSXAESFileEncryptor` 加密密码写入文件
- **手势密码加密**: `msx_string_extension.dart` 中使用 `MSXAESFileEncryptor` 的 `encrypt/decrypt` 方法加解密手势密码

---

## 7. 文件系统存储

### 7.1 用户行为日志

**文件**: `lib/msx_tracker/msx_user_tracker.dart`

- **路径**: `Documents/user_behavior_logs/`
- **分区**: 按天/时分区存储
- **加密**: 上传时使用 PointyCastle AES 加密打包成 ZIP
- **上传**: 加密后上传到服务器
- **清理**: 支持 flush 逻辑，定期清理过期日志

### 7.2 Web3 文件导出

**文件**: `lib/msx_web3_wallet/msx_util/msx_write_file_utils.dart`

### 7.3 缓存清理

**文件**: `lib/msx_preferences_setting/msx_ui/msx_preferences_setting_main.dart`

清理内容包括 temp 目录缓存等。

---

## 8. 运行时内存存储

### 8.1 用户信息单例

```dart
// lib/msx_manager/msx_case/msx_user_info_case.dart
class MSXUserInfoCase {
  static final MSXUserInfoCase _instance = MSXUserInfoCase._internal();
  MSXUserInfoModel? _userInfoCase;   // 当前用户信息
  String? _riskToken;                // 风控 Token

  // 启动时从 MMKV 恢复，登录/退出时更新
}
```

### 8.2 Riverpod 状态

```dart
// main.dart:213-222
// App 信息、用户信息等通过 Riverpod StateNotifierProvider 管理
// 数据从 MMKV 恢复到内存，运行时读取内存
```

### 8.3 GetX Controller

- 各页面的 GetX Controller 持有局部状态
- 行情、订单等高频数据通过内存缓存

---

## 9. 加密与安全机制

### 9.1 Web3 钱包加密链路

```
用户密码 (pwd)
    ↓ PBKDF2 (MD5(pwd), 5000 iterations, salt="JuWallet")
AES 密钥 (aesKey)
    ↓ Web3Crypto.encrypt(aesKey, pwd, pwd, "JuWallet")
加密后的 AES 密钥 → 存入加密 MMKV (key="aes")
    ↓ Web3Crypto.encryptWithKey(私钥/助记词, aesKey, pwd)
加密后的私钥/助记词 → 存入 SQLite (priKey/mnemonic 字段)
```

### 9.2 加密层级

| 层级 | 加密方式 | 存储位置 |
|---|---|---|
| 钱包私钥/助记词 | Web3Crypto AES（密钥派生自用户密码） | SQLite `t_Wallet.priKey` / `t_User.mnemonic` |
| AES 密钥本身 | Web3Crypto（密码+salt 加密） | 加密 MMKV `key="aes"` |
| 生物识别密码 | Android: FlutterSecureStorage; iOS: AES 文件加密 | EncryptedSharedPreferences / Documents 目录 |
| 用户行为日志 | PointyCastle AES 打包 ZIP | 文件系统（加密后上传） |

### 9.3 密码验证

```dart
// msx_web3_account_service.dart:636-645
bool checkPsw(String psw) {
  var aesKey = _getAesKey();  // 从加密 MMKV 读取
  if (aesKey == null) return false;
  Web3Crypto.decrypt(aesKey, psw, psw, keyEncryptSalt);  // 尝试解密
  return true;  // 不抛异常则密码正确
}
```

### 9.4 重置密码流程

1. 用旧密码解密 AES 密钥
2. 遍历所有钱包，用旧 AES 密钥解密私钥
3. 用新密码派生新 AES 密钥
4. 用新 AES 密钥重新加密所有私钥
5. 用新密码加密新 AES 密钥，存入加密 MMKV

### 9.5 ⚠️ 安全注意事项

| 风险项 | 说明 |
|---|---|
| **用户会话 Token 明文存储** | `jc-userinfo` 存储在未加密的默认 MMKV 中 |
| **加密 MMKV cryptKey 硬编码** | `msx_web3_account_const.dart:4` |
| **手势密码 AES 密钥硬编码** | `msx_string_extension.dart` 中为 `'Test123454321'` |
| **Web3 密码 salt 硬编码** | `msx_web3_account_const.dart:2` 为 `"JuWallet"` |
| **生物识别 fallback secretKey 硬编码** | `msx_web3_account_biometric.dart:20` |

---

## 10. 依赖清单

| 依赖 | 版本 | 用途 |
|---|---|---|
| `mmkv` | ^1.3.11 | 主要 KV 存储 |
| `sqflite` | (transitive) | Web3 钱包数据库 |
| `flutter_secure_storage` | ^9.2.4 | 生物识别密码存储 |
| `encrypt` | ^5.0.1 | AES 加密 |
| `crypto` | ^3.0.6 | SHA/MD5 哈希 |
| `pointycastle` | ^3.9.1 | RSA + AES 日志加密 |
| `path_provider` | ^2.1.3 | 文件路径（Documents/Temp） |
| `local_auth` | ^2.3.0 | Face ID/指纹认证 |
| `cached_network_image` | ^3.3.1 | 网络图片缓存 |
| `flutter_archive` | ^6.0.3 | 日志 ZIP 打包 |
| `saver_gallery` | ^3.0.6 | 保存图片到相册 |

> 注：项目**不使用** Hive、Isar、GetStorage、Drift、SharedPreferences（仅作为传递依赖存在）。
