import 'package:collection/collection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class MSXAppNetworkUtil {
  // 私有构造函数
  MSXAppNetworkUtil._privateConstructor();

  // 单例实例
  static final MSXAppNetworkUtil _instance = MSXAppNetworkUtil._privateConstructor();

  // 工厂构造函数
  factory MSXAppNetworkUtil() {
    return _instance;
  }

  bool? _isConnected;

  Future<bool> isConnected() async {
    if (_isConnected == null) {
      var connectivityResult = await Connectivity().checkConnectivity();
      _isConnected = connectivityResult != ConnectivityResult.none;
    }
    return _isConnected!;
  }

  void updateConnectionStatus(ConnectivityResult result) {
    _isConnected = null;
  }

  /// 当前网络连接状态，直接使用listen中的result值
  ConnectivityResult _currentConnectivityResult = ConnectivityResult.none;

  /// 是否已经调用过 initDeviceInfo 初始话函数
  bool hasInit = false;

  /// 初始化网络状态，及监听网络变化
  Future<void> initNetworkStatus() async {
    if (hasInit) {
      return;
    } else {
      hasInit = true;
    }

    // 监听网络状态变化，直接更新_currentConnectivityResult
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      ConnectivityResult? result = results.firstWhereOrNull((r) => r != ConnectivityResult.none);
      _currentConnectivityResult = result ?? ConnectivityResult.none;
    });

    // 取初始网络状态
    await _initializeCurrentStatus();
  }

  /// 初始化当前网络状态
  Future<void> _initializeCurrentStatus() async {
    try {
      final results = await Connectivity().checkConnectivity().timeout(
        Duration(seconds: 1),
        onTimeout: () {
          return [ConnectivityResult.none];
        }
      );
      ConnectivityResult? result = results.firstWhereOrNull((r) => r != ConnectivityResult.none);
      _currentConnectivityResult = result ?? ConnectivityResult.none;
    } catch (error) {
      _currentConnectivityResult = ConnectivityResult.none;
    }
  }

  /// 获取当前网络类型值
  String getNetType() {
    return _currentConnectivityResult.name;
  }
}
