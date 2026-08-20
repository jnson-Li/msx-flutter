import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:mmkv/mmkv.dart';

/// 存储工具类
class MSXMMKVUtil {
  static bool _isInitialized = false;
  static MMKV? _defaultInstance;
  static final Map<String, MMKV> _instances = {};

  static Future<String> initialize({
    String? rootDir,
    String? groupDir,
    MMKVLogLevel logLevel = MMKVLogLevel.Debug,
  }) async {
    try {
      final rootDirPath = await MMKV.initialize(
        rootDir: rootDir,
        groupDir: groupDir,
        logLevel: logLevel,
      );

      _isInitialized = true;
      return rootDirPath;
    } catch (e) {
      rethrow;
    }
  }

  /// 检查是否已初始化
  static void _checkInitialized() {
    if (!_isInitialized) {
      throw Exception('MMKV 未初始化');
    }
  }

  static MMKV get defaultInstance {
    _checkInitialized();
    _defaultInstance ??= MMKV.defaultMMKV();
    return _defaultInstance!;
  }

  static MMKV getInstance({
    required String id,
    String? cryptKey,
    MMKVMode mode = MMKVMode.SINGLE_PROCESS_MODE,
    String? rootDir,
    int expectedCapacity = 0,
  }) {
    _checkInitialized();

    if (_instances.containsKey(id)) {
      return _instances[id]!;
    }

    final instance = MMKV(
      id,
      mode: mode,
      cryptKey: cryptKey,
      rootDir: rootDir,
      expectedCapacity: expectedCapacity,
    );

    _instances[id] = instance;
    return instance;
  }


  static Future<bool> setStringAsync(String key, String value, {String? instanceId}) async {
    return await _runAsync(() => setString(key, value, instanceId: instanceId));
  }

  static bool setString(String key, String value, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    return mmkv.encodeString(key, value);
  }

  static Future<String?> getStringAsync(String key, {String? defaultValue, String? instanceId}) async {
    return await _runAsync(() => getString(key, defaultValue: defaultValue, instanceId: instanceId));
  }

  static String? getString(String key, {String? defaultValue, String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    // 检查key是否存在
    if (!mmkv.containsKey(key)) {
      return defaultValue;  // key不存在，返回默认值
    }

    // key存在，获取值（可能为null）
    return mmkv.decodeString(key);
  }

  static Future<bool> setIntAsync(String key, int value, {String? instanceId}) async {
    return await _runAsync(() => setInt(key, value, instanceId: instanceId));
  }

  static bool setInt(String key, int value, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    return mmkv.encodeInt(key, value);
  }

  static Future<int?> getIntAsync(String key, {int? defaultValue, String? instanceId}) async {
    return await _runAsync(() => getInt(key, defaultValue: defaultValue, instanceId: instanceId));
  }

  static int? getInt(String key, {int? defaultValue, String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    // 检查key是否存在
    if (!mmkv.containsKey(key)) {
      return defaultValue;  // key不存在，返回默认值
    }

    // key存在，获取值
    return mmkv.decodeInt(key);
  }


  static bool setBool(String key, bool value, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    return mmkv.encodeBool(key, value);
  }


  static bool? getBool(String key, {bool? defaultValue, String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;


    if (!mmkv.containsKey(key)) {
      return defaultValue;  // key不存在，返回默认值
    }

    // key存在，获取值
    return mmkv.decodeBool(key, defaultValue: false);
  }

  /// 保存 double
  static bool setDouble(String key, double value, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    return mmkv.encodeDouble(key, value);
  }

  /// 获取 double
  static double? getDouble(String key, {double? defaultValue, String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    // 检查key是否存在
    if (!mmkv.containsKey(key)) {
      return defaultValue;  // key不存在，返回默认值
    }

    // key存在，获取值
    return mmkv.decodeDouble(key);
  }


   //// 异步方法（按理说应该用不到，先写一下，以防万一） ////

  static Future<bool> setBoolAsync(String key, bool value, {String? instanceId}) async {
    return await _runAsync(() => setBool(key, value, instanceId: instanceId));
  }


  static Future<bool?> getBoolAsync(String key, {bool? defaultValue, String? instanceId}) async {
    return await _runAsync(() => getBool(key, defaultValue: defaultValue, instanceId: instanceId));
  }


  static Future<bool> setDoubleAsync(String key, double value, {String? instanceId}) async {
    return await _runAsync(() => setDouble(key, value, instanceId: instanceId));
  }


  static Future<double?> getDoubleAsync(String key, {double? defaultValue, String? instanceId}) async {
    return await _runAsync(() => getDouble(key, defaultValue: defaultValue, instanceId: instanceId));
  }

  static bool setStringList(String key, List<String> value, {String? instanceId}) {
    _checkInitialized();
    final jsonString = jsonEncode(value);
    return setString(key, jsonString, instanceId: instanceId);
  }


  static Future<bool> setStringListAsync(String key, List<String> value, {String? instanceId}) async {
    return await _runAsync(() => setStringList(key, value, instanceId: instanceId));
  }


  static List<String>? getStringList(String key, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    // 检查key是否存在
    if (!mmkv.containsKey(key)) {
      return null;  // key不存在，返回null
    }

    // key存在，获取值
    final jsonString = mmkv.decodeString(key);
    if (jsonString == null) return null;

    try {
      final list = jsonDecode(jsonString) as List;
      return list.map((e) => e.toString()).toList();
    } catch (e) {
      return null;
    }
  }


  static Future<List<String>?> getStringListAsync(String key, {String? instanceId}) async {
    return await _runAsync(() => getStringList(key, instanceId: instanceId));
  }



  /// 保存对象
  static bool setObject<T>(String key, T object, {String? instanceId}) {
    _checkInitialized();
    try {
      final jsonString = jsonEncode(object);
      return setString(key, jsonString, instanceId: instanceId);
    } catch (e) {
      return false;
    }
  }

  /// 异步保存对象
  static Future<bool> setObjectAsync<T>(String key, T object, {String? instanceId}) async {
    return await _runAsync(() => setObject(key, object, instanceId: instanceId));
  }

  /// 获取对象（同步）
  static T? getObject<T>(String key, T Function(Map<String, dynamic>) fromJson, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    // 检查key是否存在
    if (!mmkv.containsKey(key)) {
      return null;  // key不存在，返回null
    }

    try {
      final jsonString = mmkv.decodeString(key);
      if (jsonString == null) return null;

      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      return fromJson(jsonMap);
    } catch (e) {
      return null;
    }
  }

  /// 异步获取对象
  static Future<T?> getObjectAsync<T>(String key, T Function(Map<String, dynamic>) fromJson, {String? instanceId}) async {
    return await _runAsync(() => getObject(key, fromJson, instanceId: instanceId));
  }

  /// 保存对象列表（同步）
  static bool setObjectList<T>(String key, List<T> objects, {String? instanceId}) {
    _checkInitialized();
    try {
      final jsonList = objects.map((obj) => jsonEncode(obj)).toList();
      final jsonString = jsonEncode(jsonList);
      return setString(key, jsonString, instanceId: instanceId);
    } catch (e) {
      return false;
    }
  }

  /// 保存对象列表 异步
  static Future<bool> setObjectListAsync<T>(String key, List<T> objects, {String? instanceId}) async {
    return await _runAsync(() => setObjectList(key, objects, instanceId: instanceId));
  }

  /// 获取对象列表（同步）
  static List<T>? getObjectList<T>(String key, T Function(Map<String, dynamic>) fromJson, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    // 检查key是否存在
    if (!mmkv.containsKey(key)) {
      return null;  // key不存在，返回null
    }

    try {
      final jsonString = mmkv.decodeString(key);
      if (jsonString == null) return null;

      final jsonList = jsonDecode(jsonString) as List;
      return jsonList.map((json) {
        final jsonMap = jsonDecode(json as String) as Map<String, dynamic>;
        return fromJson(jsonMap);
      }).toList();
    } catch (e) {
      return null;
    }
  }

  /// 异步获取对象列表
  static Future<List<T>?> getObjectListAsync<T>(String key, T Function(Map<String, dynamic>) fromJson, {String? instanceId}) async {
    return await _runAsync(() => getObjectList(key, fromJson, instanceId: instanceId));
  }


  /// 删除 key，返回是否删除成功
  static bool remove(String key, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    if (!mmkv.containsKey(key)) {
      return true;
    }

    mmkv.removeValue(key);
    final isRemoved = !mmkv.containsKey(key);

    if (isRemoved && instanceId != null) {
      _tryCleanupInstance(instanceId);
    }

    return isRemoved;
  }

  /// 异步删除 key
  static Future<bool> removeAsync(String key, {String? instanceId}) async {
    return await _runAsync(() => remove(key, instanceId: instanceId));
  }

  /// 批量删除，返回成功删除的数量（同步）
  static int removeAll(List<String> keys, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;

    final beforeCount = mmkv.allKeys.length;
    mmkv.removeValues(keys);
    final afterCount = mmkv.allKeys.length;

    return beforeCount - afterCount;
  }

  /// 异步批量删除
  static Future<int> removeAllAsync(List<String> keys, {String? instanceId}) async {
    return await _runAsync(() => removeAll(keys, instanceId: instanceId));
  }

  /// 清空所有数据（同步
  static void clearAll({bool keepSpace = false, String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    mmkv.clearAll(keepSpace: keepSpace);
  }

  /// 异步清空所有数据
  static Future<void> clearAllAsync({bool keepSpace = false, String? instanceId}) async {
    await _runAsync(() => clearAll(keepSpace: keepSpace, instanceId: instanceId));
  }



  /// 检查 key 是否存在（同步）
  static bool containsKey(String key, {String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    return mmkv.containsKey(key);
  }

  /// 异步检查 key 是否存在
  static Future<bool> containsKeyAsync(String key, {String? instanceId}) async {
    return await _runAsync(() => containsKey(key, instanceId: instanceId));
  }

  /// 获取所有 key（同步）
  static List<String> getAllKeys({bool filterExpire = false, String? instanceId}) {
    _checkInitialized();
    final mmkv = instanceId != null ? getInstance(id: instanceId) : defaultInstance;
    return filterExpire ? mmkv.allNonExpiredKeys : mmkv.allKeys;
  }

  /// 异步获取所有 key
  static Future<List<String>> getAllKeysAsync({bool filterExpire = false, String? instanceId}) async {
    return await _runAsync(() => getAllKeys(filterExpire: filterExpire, instanceId: instanceId));
  }


  /// 运行在异步上下文中
  static Future<T> _runAsync<T>(T Function() action) async {
    return await Future.microtask(action);
  }


  static void _tryCleanupInstance(String instanceId) {
    try {
      final mmkv = _instances[instanceId];
      if (mmkv != null && mmkv.allKeys.isEmpty) {
        _instances.remove(instanceId);
      }
    } catch (e) {
    }
  }

  /// 获取根目录
  static String get rootDir => MMKV.rootDir;

  /// 获取页面大小
  static int get pageSize => MMKV.pageSize;

  /// 获取版本号
  static String get version => MMKV.version;
}