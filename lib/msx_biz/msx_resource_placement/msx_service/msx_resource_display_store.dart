import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 资源位本地键值存储抽象接口，便于生产环境使用 MMKV、单测环境注入纯内存存储
abstract class MSXResourceKeyValueStore {
  String? readString(String key);
  void writeString(String key, String value);
}

/// 默认 MMKV 存储适配器：若测试或早期环境下 MMKV 尚未初始化，自动降级为内存 Map 并记录告警类型
class MSXMmkvResourceKeyValueStore implements MSXResourceKeyValueStore {
  final Map<String, String> _fallbackMemory = <String, String>{};

  @override
  String? readString(String key) {
    try {
      return MSXMMKVUtil.getString(key);
    } catch (error) {
      logger.w(
        '[MSXMmkvResourceKeyValueStore] fallback memory read: '
        '${error.runtimeType}',
      );
      return _fallbackMemory[key];
    }
  }

  @override
  void writeString(String key, String value) {
    _fallbackMemory[key] = value;
    try {
      MSXMMKVUtil.setString(key, value);
    } catch (error) {
      logger.w(
        '[MSXMmkvResourceKeyValueStore] fallback memory write: '
        '${error.runtimeType}',
      );
    }
  }
}

/// 纯内存键值存储实现（供单元测试和 Widget 测试零外部依赖使用）
class MSXInMemoryResourceKeyValueStore implements MSXResourceKeyValueStore {
  final Map<String, String> storage = <String, String>{};

  @override
  String? readString(String key) => storage[key];

  @override
  void writeString(String key, String value) {
    storage[key] = value;
  }
}

/// 生成按环境与用户双重隔离的本地持久化存储 Key：
/// 1. 携带当前环境命名空间（develop/test/pre/prd），避免 DevTool 切换环境后跨环境串用频控与关闭状态；
/// 2. 未登录统一使用 `guest` 作用域；已登录用户对唯一标识做 SHA-256 摘要截断，禁止将明文 UID 或邮箱写入存储键或日志。
String buildResourceUserScopeKey({
  required bool isLoggedIn,
  int? userId,
  String? userIdStr,
  String? email,
  String? envName,
}) {
  final rawEnv = (envName ?? jcEnv.name).trim().toLowerCase();
  final normalizedEnv = rawEnv.isEmpty ? 'default' : rawEnv;
  final prefix = 'resource_position_display_v1:$normalizedEnv';
  if (!isLoggedIn) {
    return '$prefix:guest';
  }

  final rawIdentifier = (userId != null && userId > 0)
      ? userId.toString()
      : ((userIdStr?.trim().isNotEmpty == true)
          ? userIdStr!.trim()
          : (email?.trim().toLowerCase() ?? ''));

  if (rawIdentifier.isEmpty) {
    return '$prefix:auth_anonymous';
  }

  final digest =
      sha256.convert(utf8.encode('msx_rp_scope:$rawIdentifier')).toString();
  return '$prefix:u_${digest.substring(0, 16)}';
}

/// 进程级资源位展示状态中心：
/// 维护各用户作用域下的弹窗频控、轮转队列与悬浮球关闭记录，并在状态变更时同步通知所有挂载的主 Tab
class MSXResourceDisplayStore extends ChangeNotifier {
  static final MSXResourceDisplayStore instance = MSXResourceDisplayStore();

  MSXResourceKeyValueStore _kvStore;
  final Map<String, MSXResourceDisplayState> _statesByScope =
      <String, MSXResourceDisplayState>{};

  MSXResourceDisplayStore({
    MSXResourceKeyValueStore? kvStore,
  }) : _kvStore = kvStore ?? MSXMmkvResourceKeyValueStore();

  /// 读取指定用户作用域的展示状态（首次访问时自动从持久化层加载并清洗）
  MSXResourceDisplayState getState(String scopeKey) {
    final existing = _statesByScope[scopeKey];
    if (existing != null) return existing;

    final hydrated = _loadFromDisk(scopeKey);
    _statesByScope[scopeKey] = hydrated;
    return hydrated;
  }

  /// 原子更新指定用户作用域的展示状态，仅在内容发生实际变化时写盘并广播通知
  MSXResourceDisplayState updateState(
    String scopeKey,
    MSXResourceDisplayState Function(MSXResourceDisplayState current) updater,
  ) {
    final current = getState(scopeKey);
    final next = updater(current);
    if (identical(current, next)) {
      return current;
    }

    _statesByScope[scopeKey] = next;
    _saveToDisk(scopeKey, next);
    notifyListeners();
    return next;
  }

  MSXResourceDisplayState _loadFromDisk(String scopeKey) {
    try {
      final rawJson = _kvStore.readString(scopeKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        return MSXResourceDisplayState.empty;
      }
      final decoded = jsonDecode(rawJson);
      return MSXResourceDisplayState.sanitizeFromJson(decoded);
    } catch (error) {
      logger.w(
        '[MSXResourceDisplayStore] load corrupted cache fallback empty: '
        '${error.runtimeType}',
      );
      return MSXResourceDisplayState.empty;
    }
  }

  void _saveToDisk(String scopeKey, MSXResourceDisplayState state) {
    try {
      final encoded = jsonEncode(state.toJson());
      _kvStore.writeString(scopeKey, encoded);
    } catch (error) {
      logger.w(
        '[MSXResourceDisplayStore] persist state failed: ${error.runtimeType}',
      );
    }
  }

  @visibleForTesting
  void resetForTesting({MSXResourceKeyValueStore? kvStore}) {
    _statesByScope.clear();
    if (kvStore != null) {
      _kvStore = kvStore;
    }
    notifyListeners();
  }
}
