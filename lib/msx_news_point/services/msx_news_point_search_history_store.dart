import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 搜索历史底层存储（便于单元测试注入内存实现）
abstract class MSXNewsPointHistoryStorage {
  String? read(String key);
  void write(String key, String value);
}

/// 默认使用 MMKV 持久化
class MSXNewsPointMMKVHistoryStorage implements MSXNewsPointHistoryStorage {
  const MSXNewsPointMMKVHistoryStorage();

  @override
  String? read(String key) => MSXMMKVUtil.getString(key);

  @override
  void write(String key, String value) => MSXMMKVUtil.setString(key, value);
}

/// 麦点搜索历史
///
/// 规则：
/// - 对齐首页搜索历史：属于设备级偏好存储，不区分账号，退出登录与切换账号不清理；
/// - 关键词去首尾空白、忽略大小写去重，最近一次搜索置顶，最多保留 [maxCount]（50）条。
class MSXNewsPointSearchHistoryStore {
  static const String storageKey = 'msx_news_point_search_history';
  static const int maxCount = 50;

  final MSXNewsPointHistoryStorage _storage;

  MSXNewsPointSearchHistoryStore(
      {MSXNewsPointHistoryStorage storage =
          const MSXNewsPointMMKVHistoryStorage()})
      : _storage = storage;

  /// 读取历史，存储不可用或内容损坏时返回空列表并记录诊断信息
  List<String> read() {
    final String? raw;
    try {
      raw = _storage.read(storageKey);
    } catch (error) {
      // 存储读取失败不影响搜索功能，只记录错误类型
      debugPrint(
          'MSXNewsPointSearchHistoryStore storage read failed: ${error.runtimeType}');
      return [];
    }
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .take(maxCount)
          .toList();
    } on FormatException catch (error) {
      // 历史只是辅助数据，损坏时按空历史处理；只记录长度，不输出关键词原文
      debugPrint(
          'MSXNewsPointSearchHistoryStore read failed: ${error.runtimeType}, length=${raw.length}');
      return [];
    }
  }

  /// 记录一次搜索，返回更新后的历史；空关键词不记录；忽略大小写去重并置顶
  List<String> add(String keyword) {
    final trimmed = keyword.trim();
    final history = read();
    if (trimmed.isEmpty) return history;
    final lower = trimmed.toLowerCase();
    history
      ..removeWhere((e) => e.toLowerCase() == lower)
      ..insert(0, trimmed);
    final result = history.take(maxCount).toList();
    _write(result);
    return result;
  }

  /// 清空历史
  void clear() => _write(const <String>[]);

  /// 写入失败时只记录错误类型，不中断搜索流程
  void _write(List<String> history) {
    try {
      _storage.write(storageKey, jsonEncode(history));
    } catch (error) {
      debugPrint(
          'MSXNewsPointSearchHistoryStore storage write failed: ${error.runtimeType}, count=${history.length}');
    }
  }
}
