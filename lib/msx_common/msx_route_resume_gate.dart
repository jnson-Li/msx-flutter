import 'package:flutter/widgets.dart';

/// 盖在当前页上面的页面转场是否已经结束。
///
/// 返回动画进行中时，底下页面的 `isCurrent` 会先变成 true，
/// 但 [secondaryAnimation] 仍未 dismissed。弹窗不会推动这条动画。
bool msxPageRouteCoverIsClear(Animation<double>? secondaryAnimation) {
  return secondaryAnimation == null || secondaryAnimation.isDismissed;
}

/// 把回到页面后的重活推迟到覆盖页转场结束。
///
/// 路由在 `didPop` 的同一时刻就通知 visible，侧滑动画还要再跑一会儿。
/// 这时重拉榜单、刷新首页会和转场抢同一段时间。
class MSXRouteResumeGate {
  Animation<double>? _animation;
  AnimationStatusListener? _listener;
  int _generation = 0;
  bool _waiting = false;

  /// 已经登记了一次延迟恢复，转场结束前不会重复登记。
  bool get isWaiting => _waiting;

  /// 没有覆盖动画，或动画已经收回时立刻执行。
  /// 正在返回时等到 dismissed。手势取消、动画回到 completed 时放弃。
  void runWhenSettled(Animation<double>? secondary, VoidCallback action) {
    cancel();
    if (msxPageRouteCoverIsClear(secondary)) {
      action();
      return;
    }
    final generation = _generation;
    _waiting = true;
    _animation = secondary;
    void listener(AnimationStatus status) {
      if (generation != _generation) return;
      if (status == AnimationStatus.dismissed) {
        _finish(generation, action);
      } else if (status == AnimationStatus.completed) {
        cancel();
      }
    }

    // 个别时机里 visible 比反向动画更早到，下一帧再确认一次。
    if (secondary!.status == AnimationStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (generation != _generation) return;
        if (secondary.isDismissed) {
          _finish(generation, action);
          return;
        }
        // 下一帧仍是 completed 时不能放弃：visible 可能先于反向动画到达，
        // 放弃会让这次刷新永远丢失。继续监听，等动画真正收回再执行；
        // 页面确实没回来时由 invisible/pop 事件调用 cancel 清掉。
        _listener = listener;
        secondary.addStatusListener(listener);
        if (secondary.isDismissed) {
          _finish(generation, action);
        }
      });
      return;
    }
    _listener = listener;
    secondary.addStatusListener(listener);
  }

  void _finish(int generation, VoidCallback action) {
    if (generation != _generation) return;
    cancel();
    action();
  }

  void cancel() {
    _generation++;
    _waiting = false;
    final listener = _listener;
    if (listener != null) {
      _animation?.removeStatusListener(listener);
    }
    _listener = null;
    _animation = null;
  }
}
