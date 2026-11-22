import 'dart:async';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';

/// 当前ip的城市代码 - 只在启动时请求一次接口
class MSXCurrentUserApiCityCodeRepository {
  MSXCurrentUserApiCityCodeRepository._internal();

  static final MSXCurrentUserApiCityCodeRepository _singleton = MSXCurrentUserApiCityCodeRepository._internal();

  factory MSXCurrentUserApiCityCodeRepository() => _singleton;

  String? _cachedCityCode;
  bool _isLoading = false;
  Completer<String?>? _completer;

  /// 加载城市代码数据 只搞一次
  Future<void> initialize() async {
    if (_cachedCityCode != null || _isLoading) {
      return; // 已经加载或正在加载
    }

    _isLoading = true;
    _completer = Completer<String?>();

    try {

      // 只在这里调用一次接口
      final response = await MSXHomeRepository().getUserCityCodeData();

      _cachedCityCode = response?.toString();

      _completer!.complete(_cachedCityCode);

    } catch (e) {
      _completer!.complete(null);
    } finally {
      _isLoading = false;
      _completer = null;
    }
  }

  /// 获取城市代码（从缓存中获取）
  Future<String?> getCityCode() async {
    // 如果正在初始化，等待初始化完成
    if (_isLoading && _completer != null) {
      return await _completer!.future;
    }

    // 直接返回缓存数据
    return _cachedCityCode;
  }

  /// 刷新城市代码数据
  Future<void> refresh() async {
    _cachedCityCode = null;
    await initialize();
  }

  /// 清除缓存
  void clearCache() {
    _cachedCityCode = null;
  }

  /// 获取缓存状态
  bool get isCached => _cachedCityCode != null;
}