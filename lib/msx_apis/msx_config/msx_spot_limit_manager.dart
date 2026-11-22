import 'dart:async';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_home/user_symbol_limit_model.dart';
///黑白名单接口单利
class MSXSpotLimitManager {
  MSXSpotLimitManager._internal();

  static final MSXSpotLimitManager _singleton = MSXSpotLimitManager._internal();

  factory MSXSpotLimitManager() => _singleton;

  List<UserSymbolLimitModel>? _cachedSpotLimitList;
  bool _isLoading = false;
  Completer<List<UserSymbolLimitModel>?>? _completer;

  /// 加载黑白名单数据 只搞一次
  Future<void> initialize() async {
    if (_cachedSpotLimitList != null || _isLoading) {
      return; // 已经加载或正在加载
    }

    _isLoading = true;
    _completer = Completer<List<UserSymbolLimitModel>?>();

    try {
      final response = await MSXHomeRepository().getSpotLimitList();

      if (response is List) {
        _cachedSpotLimitList = response;
      } else {
        _cachedSpotLimitList = null;
      }

      _completer!.complete(_cachedSpotLimitList);

    } catch (e) {
      _completer!.complete(null);
    } finally {
      _isLoading = false;
      _completer = null;
    }
  }

  /// 获取黑白名单数据（从缓存中获取）
  Future<List<UserSymbolLimitModel>?> getSpotLimitList() async {
    // 如果正在初始化，等待初始化完成
    if (_isLoading && _completer != null) {
      return await _completer!.future;
    }

    // 直接返回缓存数据
    return _cachedSpotLimitList;
  }

  /// 刷新黑白名单数据
  Future<void> refresh() async {
    _cachedSpotLimitList = null;
    await initialize();
  }

  /// 清除缓存
  void clearCache() {
    _cachedSpotLimitList = null;
  }

  /// 获取缓存状态
  bool get isCached => _cachedSpotLimitList != null;
}