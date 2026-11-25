import 'package:flutter/material.dart';

typedef AppLifecycleCallback = void Function(AppLifecycleState state);

/// 应用生命周期管理类
/// 用于监听应用前后台切换状态
class MSXAppLifecycleManager with WidgetsBindingObserver {
  static final MSXAppLifecycleManager _instance = MSXAppLifecycleManager._internal();
  factory MSXAppLifecycleManager() => _instance;
  MSXAppLifecycleManager._internal();

  /// 当前应用生命周期状态
  AppLifecycleState _currentState = AppLifecycleState.resumed;

  /// 生命周期回调函数集合
  final List<AppLifecycleCallback> _lifecycleCallbacks = [];

  /// 前台回调函数集合
  final List<VoidCallback> _resumedCallbacks = [];

  /// 后台回调函数集合
  final List<VoidCallback> _pausedCallbacks = [];

  /// 是否初始化
  bool _isInitialized = false;

  /// 应用是否在前台
  bool get isAppForeground => _currentState == AppLifecycleState.resumed;

  /// 应用是否在后台
  bool get isAppBackground => _currentState == AppLifecycleState.paused;

  /// 当前生命周期状态
  AppLifecycleState get currentState => _currentState;

  /// 初始化
  void init() {
    if (_isInitialized) return;

    WidgetsBinding.instance.addObserver(this);
    _isInitialized = true;
  }

  /// 释放资源
  void dispose() {
    if (!_isInitialized) return;

    WidgetsBinding.instance.removeObserver(this);
    _lifecycleCallbacks.clear();
    _resumedCallbacks.clear();
    _pausedCallbacks.clear();
    _isInitialized = false;
  }

  /// 添加生命周期状态变化监听
  void addLifecycleStateListener(AppLifecycleCallback callback) {
    if (!_lifecycleCallbacks.contains(
      callback,
    )) {
      _lifecycleCallbacks.add(callback);
    }
  }

  /// 移除生命周期状态变化监听
  void removeLifecycleStateListener(AppLifecycleCallback callback) {
    _lifecycleCallbacks.remove(callback);
  }

  /// 添加应用进入前台监听
  void addResumedListener(VoidCallback callback) {
    if (!_resumedCallbacks.contains(callback)) {
      _resumedCallbacks.add(callback);
    }
  }

  /// 移除应用进入前台监听
  void removeResumedListener(VoidCallback callback) {
    _resumedCallbacks.remove(callback);
  }

  /// 添加应用进入后台监听
  void addPausedListener(VoidCallback callback) {
    if (!_pausedCallbacks.contains(callback)) {
      _pausedCallbacks.add(callback);
    }
  }

  /// 移除应用进入后台监听
  void removePausedListener(VoidCallback callback) {
    _pausedCallbacks.remove(callback);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _currentState = state;

    // 通知所有监听器
    for (final callback in _lifecycleCallbacks) {
      callback(state);
    }

    // 应用进入前台通知
    if (state == AppLifecycleState.resumed) {
      for (final callback in _resumedCallbacks) {
        callback();
      }
    }

    // 应用进入后台通知
    if (state == AppLifecycleState.paused) {
      for (final callback in _pausedCallbacks) {
        callback();
      }
    }
  }
}