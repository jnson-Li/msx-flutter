import 'dart:ffi' show Pointer, Void;

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';

/// 用固定的确认偏好挂载真实交易弹窗，不访问原生存储。
class OrderActionTestMmkv extends MMKVPluginPlatform {
  OrderActionTestMmkv({bool preference = false}) {
    _preference = preference;
  }

  // MSXMMKVUtil 缓存默认实例，因此每个场景更新同一个读取值。
  static bool _preference = false;

  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, __) => 1;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() =>
      (_, __, ___) => _preference ? 1 : 0;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) encodeBoolFunc() =>
      (_, __, value) {
        _preference = value != 0;
        return 1;
      };
}
