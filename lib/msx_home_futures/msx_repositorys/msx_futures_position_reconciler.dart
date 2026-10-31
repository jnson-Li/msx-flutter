import 'dart:async';

import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';

/// 止盈止损触发不等于成交；只触发对账，绝不据此推算或删除持仓。
bool shouldReconcileFuturesPosition(MSXFuturesOrderModel order,
    {bool isProfitEvent = false}) {
  final closesPosition =
      (order.positionSide == 'LONG' && order.orderSide == 'SELL') ||
          (order.positionSide == 'SHORT' && order.orderSide == 'BUY');
  if (isProfitEvent &&
      const {'TRIGGERED', 'TRIGGERING', 'FILLED'}.contains(order.state)) {
    return true;
  }
  return closesPosition &&
      (order.state == 'FILLED' ||
          (order.state == 'PARTIALLY_FILLED' &&
              order.executedQty.decimal > 0.decimal));
}

/// 成交事件合并为近期及稍后两次对账，持续推送也不推迟已安排的刷新。
class MSXFuturesPositionReconciler {
  MSXFuturesPositionReconciler({required this.refresh});

  final Future<void> Function() refresh;
  Timer? _soon;
  Timer? _confirmation;

  void schedule() {
    // 第一轮尽快核对，第二轮容忍短暂落库延迟；两轮都保留正常开仓的 WS 保护。
    _soon ??= Timer(const Duration(milliseconds: 350), () {
      _soon = null;
      unawaited(refresh());
    });
    _confirmation ??= Timer(const Duration(milliseconds: 3500), () {
      _confirmation = null;
      unawaited(refresh());
    });
  }

  /// 页面销毁、退出登录及切换账号时取消，防止旧会话事件刷新新账号。
  void cancel() {
    _soon?.cancel();
    _confirmation?.cancel();
    _soon = null;
    _confirmation = null;
  }
}

/// 页面账号轮询：重复登录刷新不叠加 Timer，退出和销毁后停止刷新。
class MSXFuturesPositionPolling {
  MSXFuturesPositionPolling({required this.refresh, required this.isActive});

  final Future<void> Function() refresh;
  final bool Function() isActive;
  Timer? _timer;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 5), (_) {
      if (!isActive()) return;
      MSXFuturesRefreshDiagnostics.log('position.refresh.poll', {
        'intervalSeconds': 5,
      });
      unawaited(_refreshSafely());
    });
  }

  // 网络失败保留当前状态，下一个周期继续对账；不让定时器产生未处理异常。
  Future<void> _refreshSafely() async {
    try {
      await refresh();
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('position.poll.error', {
        'errorType': error.runtimeType,
      });
    }
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
