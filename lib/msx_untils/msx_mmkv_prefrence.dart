// utils/mmkv_preferences_wrapper.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mmkv/mmkv.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
//兼容provider的
class MSXMMKVPreferences {
  final MMKV _mmkv;
  MSXMMKVPreferences(this._mmkv);

  bool? getBool(String key) => _mmkv.decodeBool(key);
  Future<bool> setBool(String key, bool value) async => _mmkv.encodeBool(key, value);//本来不想写一步方法的，不过先写上吧，玩万一呢
  bool setBoolSync(String key, bool value) => _mmkv.encodeBool(key, value);


  int? getInt(String key) => _mmkv.decodeInt(key);
  Future<bool> setInt(String key, int value) async => _mmkv.encodeInt(key, value);
  bool setIntSync(String key, int value) => _mmkv.encodeInt(key, value);


  String? getString(String key) => _mmkv.decodeString(key);
  Future<bool> setString(String key, String value) async => _mmkv.encodeString(key, value);
  bool setStringSync(String key, String value) => _mmkv.encodeString(key, value);


  double? getDouble(String key) => _mmkv.decodeDouble(key);
  Future<bool> setDouble(String key, double value) async => _mmkv.encodeDouble(key, value);
  bool setDoubleSync(String key, double value) => _mmkv.encodeDouble(key, value);

  List<String>? getStringList(String key) {
    final json = _mmkv.decodeString(key);
    if (json == null) return null;
    try {
      return (jsonDecode(json) as List).cast<String>();
    } catch (e) {
      return null;
    }
  }

  Future<bool> setStringList(String key, List<String> value) async {
    return _mmkv.encodeString(key, jsonEncode(value));
  }
  bool setStringListSync(String key, List<String> value) {
    return _mmkv.encodeString(key, jsonEncode(value));
  }

  Future<bool> remove(String key) async {
    _mmkv.removeValue(key);
    return true;
  }

  Future<bool> clear() async {
    _mmkv.clearAll();
    return true;
  }

  bool containsKey(String key) => _mmkv.containsKey(key);
  Set<String> getKeys() => _mmkv.allKeys.toSet();

}

/// Provider 定义
final mmkvPreferenceProvider = Provider<MSXMMKVPreferences>((ref) {
  return MSXMMKVPreferences(MSXMMKVUtil.defaultInstance);
},
);