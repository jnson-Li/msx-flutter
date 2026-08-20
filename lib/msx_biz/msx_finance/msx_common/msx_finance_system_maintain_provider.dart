import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/* 需求: 每日UTC23:50-24:10的20分钟为系统维护时间，前端需要禁止用户申购，所有申购按键置灰，
    点击后Toast提示：系统维护中，请稍后再试 */

// 是否系统维护provider
// final isSystemMaintainProvider = NotifierProvider<MSXSystemMaintainNotifier, bool?>(MSXSystemMaintainNotifier.new);
// Web和App端删除每日UTC结束20分钟的申购/赎回限制，不做限制
final isSystemMaintainProvider = StateProvider<bool?>((ref) => false);

class MSXSystemMaintainNotifier extends Notifier<bool?> {
  @override
  bool? build() {
    final timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _update();
    });
    ref.onDispose(timer.cancel);
    return null;
  }

  // 更新状态
  void _update() {
    final value = _isSystemMaintain();
    state = value;
    // state = true; // 强制维护测试
  }

  /// 是否系统维护
  bool? _isSystemMaintain() {
    // 获取当前utc时间
    DateTime now = DateTime.now().toUtc();
    // 系统维护开始时间
    DateTime start = DateTime.utc(now.year, now.month, now.day, 23, 50, 0);
    // 系统维护结束时间
    DateTime end = start.add(const Duration(minutes: 20));
    // 判断当前时间是否在范围内
    if (now.isAfter(start) && now.isBefore(end)) {
      return true;
    }
    // // 维护时间前后3s秒钟返回false, 触发业务的定时器刷新UI状态, nul
    // if (now.isAfter(start.subtract(const Duration(seconds: 3))) && now.isBefore(start)) {
    //   return false;
    // }
    // if (now.isAfter(end) && now.isBefore(end.add(const Duration(seconds: 3)))) {
    //   return false;
    // }
    return null;
  }
}
