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
///
/// 序列化由本类自己负责，不复用 [MSXSpotMarketConfig.toJson]：后者是为其他用途写的，
/// 缺少集合竞价字段，用来落盘会让这些字段在冷启动后全部丢失（版本一致时服务端不再
/// 返回目录，丢掉的字段也补不回来）。
class MSXRwaDirectoryStore {
  MSXRwaDirectoryStore({
    MSXRwaDirectoryStorage? storage,
    String Function()? scope,
  })  : _storage = storage ?? defaultStorage,
        _scope = scope ?? defaultScope;

  /// 快照键。格式升级时换键，旧键的快照不会被读到，也不会占用新格式。
  static const _key = 'rwaSpotDirectorySnapshot2';

  /// 旧版本（没有格式号、序列化有损）使用的键。读到后直接清除。
  static const _legacyKey = 'rwaSpotDirectorySnapshot';

  /// 版本 3 改存不按 assetType 筛选的完整目录。旧分类目录的服务端版本号
  /// 可能与完整目录相同，必须失效后重新拉取，避免一直沿用缺少币对的快照。
  static const _format = 3;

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

  /// 读取与当前线路、语言一致的快照。没有、范围不一致、格式号不匹配或内容损坏都返回 null；
  /// 损坏内容会被清除，避免下次启动重复解析失败。旧版有损快照也在这里清除。
  MSXSpotMarketConfigVersion? load() {
    _dropLegacy();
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
      if (json is! Map) throw const FormatException('快照结构错误');
      // 格式号不匹配视为旧快照：字段集合不同，不能当作当前目录使用。
      if (json['format'] != _format) throw const FormatException('快照格式过期');
      if (json['scope'] != _scope()) return null;
      final directory = json['directory'];
      if (directory is! Map) throw const FormatException('目录缺失');
      final parsed = _decodeDirectory(Map<String, dynamic>.from(directory));
      final symbols = parsed.symbols;
      if (parsed.version == null || symbols == null || symbols.isEmpty) {
        throw const FormatException('快照不完整');
      }
      return parsed;
    } catch (error) {
      logger.e('RWA 现货目录快照损坏，已清除，异常类型: ${error.runtimeType}');
      _removeQuietly(_key);
      return null;
    }
  }

  /// 清除旧版有损快照。清理失败只记录，不影响本次加载。
  void _dropLegacy() {
    try {
      if (_storage.read(_legacyKey) != null) _storage.remove(_legacyKey);
    } catch (error) {
      logger.e('RWA 现货目录旧快照清除失败，异常类型: ${error.runtimeType}');
    }
  }

  /// 清除损坏的快照。清理本身失败时只记录异常类型，不能让加载跟着失败：
  /// 调用方拿到 null 后会走网络请求，快照损坏不应该阻断这条回退路径。
  void _removeQuietly(String key) {
    try {
      _storage.remove(key);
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
        jsonEncode({
          'format': _format,
          'scope': _scope(),
          'directory': _encodeDirectory(directory),
        }),
      );
    } catch (error) {
      logger.e('RWA 现货目录快照保存失败，异常类型: ${error.runtimeType}');
    }
  }

  /// 目录序列化成接口原始字段名，恢复时直接走 [MSXSpotMarketConfig.fromJson]，
  /// 保证和网络响应走同一条解析路径。覆盖 fromJson 读取的全部字段，
  /// 包括 toJson 缺失的集合竞价字段；公司名放回 ext_info，与接口位置一致。
  static Map<String, dynamic> _encodeDirectory(
      MSXSpotMarketConfigVersion directory) {
    return {
      'version': directory.version,
      'time': directory.time,
      'symbols': [
        for (final item in directory.symbols ?? const <MSXSpotMarketConfig>[])
          _encodeSymbol(item),
      ],
    };
  }

  static Map<String, dynamic> _encodeSymbol(MSXSpotMarketConfig item) {
    return {
      'id': item.id,
      'symbol': item.symbol,
      'state': item.state?.value,
      'stateTime': item.stateTime,
      'tradingEnabled': item.tradingEnabled,
      'openapiEnabled': item.openapiEnabled,
      'nextStateTime': item.nextStateTime,
      'nextState': item.nextState?.value,
      'depthMergePrecision': item.depthMergePrecision,
      'baseCurrency': item.baseCurrency,
      'baseCurrencyPrecision': item.baseCurrencyPrecision,
      'baseCurrencyId': item.baseCurrencyId,
      'quoteCurrency': item.quoteCurrency,
      'quoteCurrencyPrecision': item.quoteCurrencyPrecision,
      'quoteCurrencyId': item.quoteCurrencyId,
      'pricePrecision': item.pricePrecision,
      'quantityPrecision': item.quantityPrecision,
      'orderTypes': item.orderTypes?.map((e) => e.value).toList(),
      'timeInForces': item.timeInForces?.map((e) => e.value).toList(),
      'displayWeight': item.displayWeight,
      'displayLevel': item.displayLevel?.value,
      'plates': item.plates,
      'filters': item.filters?.map((e) => e.toJson()).toList(),
      'type': item.type,
      'market': item.market,
      'displayName': item.displayName,
      'isListing': item.isListing,
      'listingAllowCancel': item.listingAllowCancel,
      'listingStartTime': item.listingStartTime,
      'listingEndTime': item.listingEndTime,
      'ext_info': {
        'company_name_zh': item.companyNameZh,
        'company_name_en': item.companyNameEn,
        'company_name': item.companyName,
        'lang_company_name': item.langCompanyName,
      },
    };
  }

  static MSXSpotMarketConfigVersion _decodeDirectory(
      Map<String, dynamic> json) {
    return MSXSpotMarketConfigVersion.fromJson(json);
  }
}
