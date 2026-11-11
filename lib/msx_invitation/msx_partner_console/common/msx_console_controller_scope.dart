import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// 把页面级 GetX Controller 的生命周期绑定到 Widget 上。
///
/// 进入时以唯一 tag 注册（触发 onInit），销毁时删除（触发 onClose），
/// 同一页面重复打开或多个实例并存时互不覆盖，也不会留下 permanent 实例。
class MSXConsoleControllerScope<T extends GetxController>
    extends StatefulWidget {
  const MSXConsoleControllerScope({
    super.key,
    required this.create,
    required this.builder,
  });

  final T Function() create;
  final Widget Function(BuildContext context, T controller) builder;

  @override
  State<MSXConsoleControllerScope<T>> createState() =>
      _MSXConsoleControllerScopeState<T>();
}

class _MSXConsoleControllerScopeState<T extends GetxController>
    extends State<MSXConsoleControllerScope<T>> {
  late final String _tag = '${T}_${identityHashCode(this)}';
  late final T _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put<T>(widget.create(), tag: _tag);
  }

  @override
  void dispose() {
    Get.delete<T>(tag: _tag, force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
