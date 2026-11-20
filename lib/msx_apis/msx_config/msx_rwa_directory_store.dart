import 'dart:convert';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 目录落盘使用的键值存储，默认走 MMKV，单测可替换为内存实现。
abstract class MSXRwaDirectoryStorage {
  String? read(String key);

  void write(String key, String value);

  void remove(String key);
}

class _MmkvDirectoryStorage implements MSXRwaDirectoryStorage {
  const _MmkvDirectoryStorage();

  @override
  String? read(String key) => MSXMMKVUtil.getString(key);

  @override
  void write(String key, String value) => MSXMMKVUtil.setString(key, value);

  @override
  void remove(String key) => MSXMMKVUtil.remove(key);
}

/// RWA 现货交易对目录的本地快照。
///
/// 目录约 1.8MB（gzip 后约 0.3MB），冷启动后每次都要下载。落盘后冷启动可先用本地
/// 目录绑定首屏，再带上已保存的版本号后台校验；版本一致时服务端只返回很小的响应。
///
/// 快照只含公开的交易对配置，不含用户数据，因此登录、退出不需要清理。
/// 目录内容随线路和语言变化（版本号带语言后缀，名称随语言本地化），所以快照
/// 按「线路 host + 语言」隔离：范围不一致时视为未命中，不会把其他语言或环境的目录
/// 当作当前目录。
class MSXRwaDirectoryStore {
  MSXRwaDirectoryStore({
    MSXRwaDirectoryStorage? storage,
    String Function()? scope,
  })  : _storage = storage ?? defaultStorage,
        _scope = scope ?? defaultScope;

  static const _key = 'rwaSpotDirectorySnapshot';

  /// 默认的 MMKV 存储。
  static const MSXRwaDirectoryStorage defaultStorage = _MmkvDirectoryStorage();

  final MSXRwaDirectoryStorage _storage;
  final String Function() _scope;

  /// 当前隔离范围。仓库用它判断请求返回时线路或语言是否已变化，
  /// 与快照读写用的是同一份范围，二者不会出现不一致。
  String get currentScope => _scope();

  /// 默认隔离范围：线路 host 加语言。目录名称随二者变化。
  static String defaultScope() {
    final host = MSXLineSwitchManager().appHost;
    final lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    return '$host|$lang';
  }

  /// 读取与当前线路、语言一致的快照。没有、范围不一致或内容损坏都返回 null；
  /// 损坏内容会被清除，避免下次启动重复解析失败。
  MSXSpotMarketConfigVersion? load() {
    final String? raw;
    try {
      raw = _storage.read(_key);
    } catch (error) {
      logger.e('RWA 现货目录快照读取失败，异常类型: ${error.runtimeType}');
      return null;
    }
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['scope'] != _scope()) return null;
      final directory = json['directory'];
      if (directory is! Map) throw const FormatException('目录缺失');
      final parsed = MSXSpotMarketConfigVersion.fromJson(
          Map<String, dynamic>.from(directory));
      final symbols = parsed.symbols;
      if (parsed.version == null || symbols == null || symbols.isEmpty) {
        throw const FormatException('快照不完整');
      }
      return parsed;
    } catch (error) {
      logger.e('RWA 现货目录快照损坏，已清除，异常类型: ${error.runtimeType}');
      _removeQuietly();
      return null;
    }
  }

  /// 清除损坏的快照。清理本身失败时只记录异常类型，不能让加载跟着失败：
  /// 调用方拿到 null 后会走网络请求，快照损坏不应该阻断这条回退路径。
  void _removeQuietly() {
    try {
      _storage.remove(_key);
    } catch (error) {
      logger.e('RWA 现货目录快照清除失败，异常类型: ${error.runtimeType}');
    }
  }

  /// 保存完整目录。没有版本号或目录为空的响应不落盘：没有版本就无法校验，
  /// 空目录写入会让下次冷启动首屏变空。
  void save(MSXSpotMarketConfigVersion directory) {
    final symbols = directory.symbols;
    if (directory.version == null || symbols == null || symbols.isEmpty) return;
    try {
      _storage.write(
        _key,
        jsonEncode({'scope': _scope(), 'directory': directory.toJson()}),
      );
    } catch (error) {
      logger.e('RWA 现货目录快照保存失败，异常类型: ${error.runtimeType}');
    }
  }
}
