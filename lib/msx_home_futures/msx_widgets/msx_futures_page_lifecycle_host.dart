import 'package:flutter/material.dart';
import 'package:lifecycle/lifecycle.dart';

/// 嵌入交易页时继承外层真实分页的生命周期；独立入口才分发内层分页事件。
/// tabPages 的首项沿用旧的 ChildPage 包装，嵌入时必须同时去掉它，避免订阅错误索引。
class MSXFuturesPageLifecycleHost extends StatelessWidget {
  const MSXFuturesPageLifecycleHost({
    super.key,
    required this.embedded,
    required this.child,
  });

  final bool embedded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (embedded) {
      final page = child;
      return page is ChildPageLifecycleWrapper ? page.child : page;
    }
    return PageViewLifecycleWrapper(child: child);
  }
}
