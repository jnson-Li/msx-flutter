import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// 简化的倒计时服务
class MSXCountdownService extends GetxService {
  static MSXCountdownService get instance => Get.find<MSXCountdownService>();
  
  /// 倒计时映射: ID -> 目标时间
  final Map<String, DateTime> _targetTimes = {};
  
  /// 完成回调映射
  final Map<String, VoidCallback?> _callbacks = {};
  
  /// 主计时器
  Timer? _timer;
  
  /// 更新回调映射
  final Map<String, Function(Duration)> _updateCallbacks = {};
  
  /// 全局计数器，确保ID唯一性
  static int _globalCounter = 0;
  
  /// 内存保护 - 最大倒计时数量
  static const int _maxCountdowns = 1000;

  @override
  void onInit() {
    super.onInit();
    _startTimer();
  }

  @override
  void onClose() {
    _stopTimer();
    super.onClose();
  }

  /// 启动计时器
  void _startTimer() {
    if (_timer != null) {
      return;
    }
    
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      try {
        if (_targetTimes.isNotEmpty) {
          _updateCountdowns();
        } else {
          _stopTimer();
        }
      } catch (e) {
      }
    },
    );
  }

  /// 停止计时器
  void _stopTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// 更新所有倒计时
  void _updateCountdowns() {
    if (_targetTimes.isEmpty) {
      _stopTimer();
      return;
    }

    final now = DateTime.now();
    final keysToRemove = <String>[];

    try {
      for (final entry in _targetTimes.entries) {
        final id = entry.key;
        final targetTime = entry.value;
        final onComplete = _callbacks[id];
        
        final remaining = targetTime.difference(now);
        
        if (remaining.isNegative || remaining.inSeconds == 0) {
          // 倒计时结束
          try {
            onComplete?.call();
          } catch (e) {
          }
          keysToRemove.add(id);
        } else {
          // 通知更新
          final callback = _updateCallbacks[id];
          if (callback != null) {
            try {
              callback(remaining);
            } catch (e) {
            }
          }
        }
      }

      // 清理已完成的倒计时
      if (keysToRemove.isNotEmpty) {
        for (final key in keysToRemove) {
          _targetTimes.remove(key);
          _callbacks.remove(key);
          _updateCallbacks.remove(key);
        }
      }

    } catch (e) {
    }
  }

  /// 添加倒计时
  String addCountdown({
    required DateTime targetTime,
    VoidCallback? onComplete,
    String? customId,
  }) {
    // 内存保护检查
    if (_targetTimes.length >= _maxCountdowns) {
      return '';
    }
    
    String id;
    
    if (customId != null) {
      // 如果提供了自定义ID，检查是否已存在
      if (_targetTimes.containsKey(customId)) {
        // 如果ID已存在，生成一个新的唯一ID
        id = _generateUniqueId(targetTime);
      } else {
        id = customId;
      }
    } else {
      // 生成新的唯一ID
      id = _generateUniqueId(targetTime);
    }
    
    _targetTimes[id] = targetTime;
    _callbacks[id] = onComplete;
    
    // 如果已经过期，立即执行回调
    final now = DateTime.now();
    if (targetTime.isBefore(now)) {
      try {
        onComplete?.call();
      } catch (e) {
      }
      // 过期倒计时不添加到活跃列表中
      _targetTimes.remove(id);
      _callbacks.remove(id);
      return id;
    }
    
    // 启动计时器
    if (_timer == null) {
      _startTimer();
    }
    
    return id;
  }

  /// 移除倒计时
  void removeCountdown(String id) {
    _targetTimes.remove(id);
    _callbacks.remove(id);
    _updateCallbacks.remove(id);
    
    if (_targetTimes.isEmpty) {
      _stopTimer();
    }
  }

  /// 添加更新回调
  void addCallback(String id, Function(Duration) callback) {
    _updateCallbacks[id] = callback;
  }

  /// 移除更新回调
  void removeCallback(String id) {
    _updateCallbacks.remove(id);
  }

  /// 生成唯一ID（主要方法）
  String _generateUniqueId(DateTime targetTime) {
    // 使用同步锁确保ID生成的原子性
    String id = '';
    
    // 使用简单的同步机制
    _globalCounter++;
    
    final now = DateTime.now();
    final targetTimestamp = targetTime.millisecondsSinceEpoch;
    final currentTimestamp = now.millisecondsSinceEpoch;
    final microsecond = now.microsecondsSinceEpoch % 1000000; // 使用微秒级精度
    final nanoSecond = now.microsecondsSinceEpoch % 1000; // 纳秒级精度
    
    // 组合多个唯一因子：目标时间戳、当前时间戳、微秒、纳秒、全局计数器、实例哈希码
    id = 'countdown_${targetTimestamp}_${currentTimestamp}_${microsecond}_${nanoSecond}_${_globalCounter}_${identityHashCode(this)}';
    
    return id;
  }

  /// 获取活跃倒计时数量
  int get count => _targetTimes.length;

  /// 清理所有倒计时
  void clearAll() {
    _targetTimes.clear();
    _callbacks.clear();
    _updateCallbacks.clear();
    _stopTimer();
  }

  /// 检查ID是否已存在
  bool isIdExists(String id) {
    return _targetTimes.containsKey(id);
  }

}

