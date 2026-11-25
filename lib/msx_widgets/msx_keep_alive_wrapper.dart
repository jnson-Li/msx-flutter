import 'package:flutter/material.dart';

/// 状态缓存组件，用于切换tab之后，缓存上一组件的状态
class MSXKeepAliveWrapper extends StatefulWidget {
  final Widget? child;
  final bool keepAlive;

  const MSXKeepAliveWrapper({super.key, this.child, this.keepAlive = true});

  @override
  State<StatefulWidget> createState() => MSX_KeepAliveWrapperState();
}

class MSX_KeepAliveWrapperState extends State<MSXKeepAliveWrapper>
    with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child!;
  }

  @override
  bool get wantKeepAlive => widget.keepAlive;

  @override
  void didUpdateWidget(covariant MSXKeepAliveWrapper oldWidget) {
    if (oldWidget.keepAlive != widget.keepAlive) {
      updateKeepAlive();
    }
    super.didUpdateWidget(
      oldWidget,
    );
  }
}
