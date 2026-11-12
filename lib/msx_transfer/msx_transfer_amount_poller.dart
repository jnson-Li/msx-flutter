import 'dart:async';

import 'package:flutter/foundation.dart';

/// 划转页可转数量的定时刷新器。
///
/// 只负责调度：固定间隔触发一次刷新；上一次刷新未结束或当前不应刷新时跳过本次。
/// 具体请求、结果落库和旧请求丢弃由调用方的 [refresh] 处理。
/// 调用方必须在页面销毁时调用 [stop]，避免定时器泄漏。
class MSXTransferAmountPoller {
  MSXTransferAmountPoller({
    required this.refresh,
    required this.shouldRefresh,
    this.interval = const Duration(seconds: 3),
  });

  /// 执行一次刷新。刷新中的异常由本类记录，不会向外抛出。
  final Future<void> Function() refresh;

  /// 当前是否允许刷新，例如页面是否仍在最上层。返回 false 时跳过本次，定时器继续运行。
  final bool Function() shouldRefresh;

  /// 刷新间隔，默认 3 秒。
  final Duration interval;

  Timer? _timer;
  bool _refreshing = false;

  /// 定时器是否在运行。
  bool get isRunning => _timer != null;

  /// 开始轮询。重复调用不会创建第二个定时器。
  /// [refreshImmediately] 为 true 时立即补刷新一次，用于从后台回到前台。
  void start({bool refreshImmediately = false}) {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(interval, (_) => _tick());
    if (refreshImmediately) {
      _tick();
    }
  }

  /// 停止轮询。已发出的请求不会被取消，由调用方在结果落库前判断页面是否仍有效。
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    // 上一次还没返回时不再叠加请求，避免慢接口把请求堆积起来。
    if (_refreshing || !shouldRefresh()) {
      return;
    }
    _refreshing = true;
    try {
      await refresh();
    } catch (error, stackTrace) {
      // 轮询失败不影响页面，保留上一次余额，下个周期自动重试。
      debugPrint(
        'MSXTransferAmountPoller refresh failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      _refreshing = false;
    }
  }
}
