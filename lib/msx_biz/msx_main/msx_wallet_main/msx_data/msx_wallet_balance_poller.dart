import 'dart:async';

import 'package:flutter/foundation.dart';

/// 钱包资产页的低频轮询调度器。只负责节奏，不关心具体请求和数据应用。
///
/// - 启动、停止幂等：页面连续收到 visible / active 时不会建出多个 Timer。
/// - 上一次 tick 未结束时跳过本次，避免请求叠加。
/// - tick 抛错只记录异常类型，不中断后续轮询，也不外抛到页面。
/// - 持有者（页面或 Controller）必须在离开页面、退出登录和销毁时调用 [stop] 或 [dispose]。
class MSXWalletBalancePoller {
  MSXWalletBalancePoller({
    required this.onTick,
    this.interval = defaultInterval,
    this.debugName = 'wallet',
  });

  /// 默认轮询间隔。资产页没有毫秒级实时需求，取低频以控制服务端压力。
  static const Duration defaultInterval = Duration(seconds: 8);

  final Future<void> Function() onTick;
  final Duration interval;

  /// 日志标识，只用于区分是哪个页面的轮询。
  final String debugName;

  Timer? _timer;
  bool _inFlight = false;

  /// Timer 是否在运行。
  bool get isActive => _timer != null;

  /// 开始轮询。已在运行时什么也不做。
  void start() {
    if (_timer != null) {
      return;
    }
    _timer = Timer.periodic(interval, (_) => _tick());
  }

  /// 停止轮询。在途请求不会被取消，由持有者的请求序号决定是否丢弃结果。
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => stop();

  Future<void> _tick() async {
    if (_inFlight) {
      return;
    }
    _inFlight = true;
    try {
      await onTick();
    } catch (error, stackTrace) {
      // 静默轮询失败保留页面旧数据，只记录异常类型，不输出响应内容。
      debugPrint(
        'MSXWalletBalancePoller[$debugName] tick failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      _inFlight = false;
    }
  }
}
