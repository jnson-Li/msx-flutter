import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_directory_store.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

/// RWA 币种配置的本地快照，按资产类型（`assetType`）各存一份。
///
/// 币种配置约 200KB（gzip 后约 28KB），冷启动后每次都要下载。落盘后冷启动可先用本地
/// 币种绑定图标和名称，再带上已保存的版本号后台校验；版本一致时服务端只返回约 150 字节。
///
/// 快照只含公开的币种配置，不含用户数据，因此登录、退出不需要清理。名称随语言本地化，
/// 所以和交易对目录一样按「线路 host + 语言」隔离：范围不一致时视为未命中。
class MSXRwaCurrencyStore {
  MSXRwaCurrencyStore({
    MSXRwaDirectoryStorage? storage,
    String Function()? scope,
  })  : _storage = storage ?? MSXRwaDirectoryStore.defaultStorage,
        _scope = scope ?? MSXRwaDirectoryStore.defaultScope;

  static const _keyPrefix = 'rwaCurrencySnapshot_';

  final MSXRwaDirectoryStorage _storage;
  final String Function() _scope;

  /// 当前隔离范围，与快照读写使用同一份。
  String get currentScope => _scope();

  String _key(int assetType) => '$_keyPrefix$assetType';

  /// 读取与当前线路、语言一致的快照。没有、范围不一致或内容损坏都返回 null；
  /// 损坏内容会被清除，避免下次启动重复解析失败。
  MSXCurrencyConfigVersion? load(int assetType) {
    final String? raw;
    try {
      raw = _storage.read(_key(assetType));
    } catch (error) {
      logger.e('RWA 币种快照读取失败，异常类型: ${error.runtimeType}');
      return null;
    }
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['scope'] != _scope()) return null;
      final data = json['data'];
      if (data is! Map) throw const FormatException('币种数据缺失');
      final parsed =
          MSXCurrencyConfigVersion.fromJson(Map<String, dynamic>.from(data));
      final currencies = parsed.currencies;
      if (parsed.version == null || currencies == null || currencies.isEmpty) {
        throw const FormatException('快照不完整');
      }
      return parsed;
    } catch (error) {
      logger.e('RWA 币种快照损坏，已清除，异常类型: ${error.runtimeType}');
      _removeQuietly(assetType);
      return null;
    }
  }

  /// 清除损坏的快照。清理本身失败时只记录异常类型，不能让加载跟着失败：
  /// 调用方拿到 null 后会走网络请求，快照损坏不应该阻断这条回退路径。
  void _removeQuietly(int assetType) {
    try {
      _storage.remove(_key(assetType));
    } catch (error) {
      logger.e('RWA 币种快照清除失败，异常类型: ${error.runtimeType}');
    }
  }

  /// 保存完整响应。没有版本号或币种为空的响应不落盘：没有版本就无法校验，
  /// 空列表写入会让下次冷启动没有图标。保存的是接口原始 JSON，避免模型缺字段时丢数据。
  void save(int assetType, Map<String, dynamic> response) {
    final version = response['version'];
    final currencies = response['currencies'];
    if (version == null || currencies is! List || currencies.isEmpty) return;
    try {
      _storage.write(
        _key(assetType),
        jsonEncode({'scope': _scope(), 'data': response}),
      );
    } catch (error) {
      logger.e('RWA 币种快照保存失败，异常类型: ${error.runtimeType}');
    }
  }
}

/// 带版本校验和落盘的 RWA 币种配置。
///
/// 一个实例对应一种 `assetType`。冷启动时 [peek] 可同步读到落盘币种，[load] 带上已保存的
/// 版本请求；同版本响应省略币种时保留本地配置。并发调用共享同一次请求。
class MSXRwaCurrencyCache {
  MSXRwaCurrencyCache({
    required this.assetType,
    required Future<dynamic> Function(String? version) fetch,
    MSXRwaCurrencyStore? store,
    String Function()? scope,
  })  : _fetch = fetch,
        _store = store ?? MSXRwaCurrencyStore(),
        _scopeOverride = scope;

  final int assetType;
  final Future<dynamic> Function(String? version) _fetch;
  final MSXRwaCurrencyStore _store;

  /// 币种名称随语言本地化，范围（线路 host + 语言）变化后内存币种和版本都失效。
  /// 未显式传入时沿用 store 的范围，保证与快照读写一致，也不会在没有原生存储的
  /// 环境里额外读取线路与语言。
  final String Function()? _scopeOverride;
  String _scope() => _scopeOverride?.call() ?? _store.currentScope;
  String? _cacheScope;

  Map<String, MSXCurrencyConfig> _currencies = const {};
  String? _version;
  bool _restored = false;
  Future<Map<String, MSXCurrencyConfig>>? _inflight;

  /// 同步读取当前可用币种。首次调用会从本地快照恢复，不发网络请求，build 中调用是安全的。
  Map<String, MSXCurrencyConfig> peek() {
    _restore();
    return _currencies;
  }

  /// 范围变化后丢弃旧范围的币种与版本，并允许从新范围的快照重新恢复。
  void _invalidateOnScopeChange() {
    final current = _scope();
    final cached = _cacheScope;
    if (cached == null) {
      _cacheScope = current;
      return;
    }
    if (cached == current) return;
    _cacheScope = current;
    _currencies = const {};
    _version = null;
    _restored = false;
  }

  void _restore() {
    _invalidateOnScopeChange();
    if (_restored) return;
    _restored = true;
    final snapshot = _store.load(assetType);
    final list = snapshot?.currencies;
    if (snapshot == null || list == null) return;
    _currencies = _toMap(list);
    _version = snapshot.version;
  }

  /// 加载币种。并发调用共享同一次请求；失败时向外抛出，已有币种仍可通过 [peek] 读取。
  Future<Map<String, MSXCurrencyConfig>> load() {
    _restore();
    final inflight = _inflight;
    if (inflight != null) return inflight;
    final loading = _request();
    _inflight = loading;
    return loading.whenComplete(() {
      if (identical(_inflight, loading)) _inflight = null;
    });
  }

  /// 范围变化后最多为新范围重试的次数，避免范围反复变化时无限循环。
  static const _maxScopeRetries = 3;

  /// 发起请求。返回时范围已变则丢弃响应并为新范围重试。
  ///
  /// 重试在本方法内部循环完成，不会再调用 [load]：[load] 会返回已登记的在途 Future，
  /// 重试若回头调用它就会等待自己。并发调用方共享的仍是同一个 [_inflight]，
  /// 所以他们拿到的是重试后的结果，而不是被丢弃的旧范围结果。
  Future<Map<String, MSXCurrencyConfig>> _request() async {
    var allowVersionOnly = true;
    for (var attempt = 0; attempt < _maxScopeRetries; attempt++) {
      final bool completed;
      try {
        completed = await _requestOnce(allowVersionOnly: allowVersionOnly);
      } on _BaselineLostException {
        // 基线在请求期间丢失：不带版本重试一次，拿到完整币种。
        allowVersionOnly = false;
        continue;
      }
      if (completed) return _currencies;
      // 范围已变：失效旧范围状态，并从新范围的快照恢复后再请求一次。
      _invalidateOnScopeChange();
      _restore();
    }
    return _currencies;
  }

  /// 发起一次请求。返回 false 表示响应属于旧范围，已被丢弃。
  ///
  /// [allowVersionOnly] 为 false 时请求不带版本，用来在基线丢失后拉完整币种。
  Future<bool> _requestOnce({bool allowVersionOnly = true}) async {
    final requestedVersion = allowVersionOnly ? _version : null;
    // 请求发出时的范围。返回后范围已变，这份响应属于旧范围，不保存也不进入内存。
    final requestScope = _scope();
    final result = await _fetch(requestedVersion);
    if (requestScope != _scope()) {
      _invalidateOnScopeChange();
      return false;
    }
    if (result is! Map) {
      throw StateError('RWA 币种配置响应格式错误');
    }
    final response = Map<String, dynamic>.from(result);
    final config = MSXCurrencyConfigVersion.fromJson(response);
    final currencies = config.currencies;
    // 同版本且币种为空或省略表示无更新，必须保留本地的名称和图标；
    // 只有拿到完整币种才替换，并落盘。
    final versionOnly = requestedVersion != null &&
        requestedVersion == config.version &&
        (currencies == null || currencies.isEmpty);
    // "版本一致"只有在本地基线（已校验的币种）仍然存在时才成立：请求期间基线
    // 可能被清掉，此时没有可沿用的币种，不能把空表当成有效结果。
    if (versionOnly && _currencies.isEmpty) {
      throw const _BaselineLostException();
    }
    if (!versionOnly) {
      // 新版本必须带至少一个可用币种。空列表、缺列表或全部缺名称都是异常响应，
      // 不能覆盖内存、版本和磁盘，向调用方报错，由上层沿用本地币种兜底。
      final replacement = currencies == null ? null : _toMap(currencies);
      if (replacement == null || replacement.isEmpty) {
        throw StateError('RWA 币种配置没有可用币种');
      }
      _currencies = replacement;
      _version = config.version;
      _store.save(assetType, response);
    }
    return true;
  }

  /// 仅测试：模拟请求期间基线被清掉。
  @visibleForTesting
  void debugClearCurrenciesForTest() {
    _currencies = const {};
    _version = null;
  }

  /// 币种名收成小写键，和现有 RWA 币种表的约定一致，列表按币种查询。
  static Map<String, MSXCurrencyConfig> _toMap(List<MSXCurrencyConfig> list) {
    final map = <String, MSXCurrencyConfig>{};
    for (final item in list) {
      final key = item.currency?.trim().toLowerCase() ?? '';
      if (key.isEmpty) continue;
      map[key] = item;
    }
    return Map.unmodifiable(map);
  }
}

/// 仅版本响应到达时本地基线已经丢失，需要不带版本重新拉取完整币种。
class _BaselineLostException implements Exception {
  const _BaselineLostException();
}
