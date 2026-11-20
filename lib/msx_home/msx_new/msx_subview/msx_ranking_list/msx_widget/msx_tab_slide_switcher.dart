import 'package:flutter/material.dart';

/// 按索引切换内容，并在切换时让新旧内容一起横向滑动，效果与 TabBarView 一致。
///
/// 首页榜单的内容高度要跟着列表走，不能放进需要固定高度的 TabBarView，
/// 这里只做切换过渡：索引变大时新内容从右边滑入、旧内容向左滑出，变小时相反。
/// 从右到左书写方向下左右镜像。没有切换时不画任何额外的东西。
///
/// 调用方需要保证 [index] 变化时 [child] 也是对应新索引的内容。旧内容沿用上一次
/// 传入的 widget 实例，动画期间不会随外部重建而变成新索引的内容。
class MSXTabSlideSwitcher extends StatefulWidget {
  const MSXTabSlideSwitcher({
    super.key,
    required this.index,
    required this.child,
    this.contentPadding = EdgeInsets.zero,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.ease,
  });

  /// 当前选中的 Tab 索引，变化时触发滑动。
  final int index;

  /// 当前索引对应的内容。
  final Widget child;

  /// 每一页内容自己的内边距。
  ///
  /// 不要在 [MSXTabSlideSwitcher] 外面再包左右内边距：滑动的裁剪框会被一起收窄，
  /// 内容在离屏幕边缘一个内边距处就被截断，出现左右空隙。内边距放在每一页内部，
  /// 裁剪框保持通栏，页面滑动时可以一直滑到屏幕边缘，与 TabBarView 一致。
  final EdgeInsetsGeometry contentPadding;

  final Duration duration;
  final Curve curve;

  @override
  State<MSXTabSlideSwitcher> createState() => _MSXTabSlideSwitcherState();
}

class _MSXTabSlideSwitcherState extends State<MSXTabSlideSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener(_onStatus);

  /// 正在滑出的旧内容及其索引；动画结束后清空。
  Widget? _outgoing;
  int? _outgoingIndex;

  /// 新内容相对旧内容的方向：1 表示索引变大（新内容从右边进）。
  int _direction = 1;

  /// 上一次 build 用的内容，索引变化时它就是要滑出的旧内容。
  /// 不能用 late 懒初始化：第一次读取发生在 didUpdateWidget，此时 widget 已是新内容。
  Widget? _lastChild;

  @override
  void initState() {
    super.initState();
    _lastChild = widget.child;
  }

  @override
  void didUpdateWidget(MSXTabSlideSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      // 连续切换时，上一次没滑完的旧内容直接丢掉，从当前这一页开始滑。
      _outgoing = _lastChild;
      _outgoingIndex = oldWidget.index;
      _direction = widget.index > oldWidget.index ? 1 : -1;
      _controller.duration = widget.duration;
      _controller.forward(from: 0);
    }
    _lastChild = widget.child;
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _outgoing = null;
        _outgoingIndex = null;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outgoing = _outgoing;
    // 书写方向为从右到左时，滑动方向左右镜像。
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = ((rtl ? -1 : 1) * _direction).toDouble();
    final curved = CurvedAnimation(parent: _controller, curve: widget.curve);

    // 每一页始终是「按索引做 key 的 SlideTransition > IgnorePointer > 内容」。
    // 结构和 key 在切换前后保持一致，旧页变成滑出层、新页变成滑入层时，
    // 对应的列表 State 都会被保留，不会因为动画开始或结束而重建。
    final children = <Widget>[
      if (outgoing != null)
        SlideTransition(
          key: ValueKey<int>(_outgoingIndex!),
          // 旧内容：从 0 滑到 -sign。
          position: Tween<Offset>(
            begin: Offset.zero,
            end: Offset(-sign, 0),
          ).animate(curved),
          // 旧内容只用来过渡，不再响应点击。
          child: IgnorePointer(
            ignoring: true,
            child: Padding(padding: widget.contentPadding, child: outgoing),
          ),
        ),
      SlideTransition(
        key: ValueKey<int>(widget.index),
        // 新内容：切换中从 sign 滑到 0；平时固定在 0。
        position: outgoing == null
            ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
            : Tween<Offset>(
                begin: Offset(sign, 0),
                end: Offset.zero,
              ).animate(curved),
        child: IgnorePointer(
          ignoring: false,
          child: Padding(padding: widget.contentPadding, child: widget.child),
        ),
      ),
    ];
    return ClipRect(
      child: Stack(fit: StackFit.passthrough, children: children),
    );
  }
}
