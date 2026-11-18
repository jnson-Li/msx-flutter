import 'package:flutter/material.dart';

import 'msx_page_load_observer.dart';
import 'msx_page_performance.dart';

/// 覆盖未经过 GoRouter 的直接导航，保留 MaterialPageRoute 的转场、返回值和缓存语义。
/// 页面 Widget 只构建一次；名称来自代码类型，不从标题、URL 或业务参数推断。
class MSXPerformancePageRoute<T> extends MaterialPageRoute<T> {
  MSXPerformancePageRoute({
    required WidgetBuilder builder,
    super.settings,
    super.maintainState,
    super.fullscreenDialog,
    super.allowSnapshotting,
    super.barrierDismissible,
    super.requestFocus,
    MSXPagePerformance? performance,
  }) : super(builder: (context) {
          final child = builder(context);
          return MSXPageFirstFrame(
            page: '/widget/${child.runtimeType}',
            active: true,
            performance: performance,
            child: child,
          );
        });
}
