import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// Figma Tabbar Container 高度
const double _kTabBarHeight = 52;

/// 交易 44px 圆标探出 Container 的高度（实例 y = -13）
const double _kTradeOverflow = 13;

/// 首页底部导航控件
class MSXHomeNavBarWidget extends StatefulWidget {
  // Tab数据
  final List<MSXNavItemData> tabs;

  // Tab 点击事件
  final Function(int) onTap;

  // 当前索引
  final int currentIndex;

  /// 需要登录才能进入的 Tab 索引（资产 Tab）
  final int loginRequiredTabIndex;

  const MSXHomeNavBarWidget(
      {super.key,
      required this.tabs,
      required this.onTap,
      required this.currentIndex,
      required this.loginRequiredTabIndex});

  @override
  State<MSXHomeNavBarWidget> createState() => MSX_HomeNavBarState();
}

class MSX_HomeNavBarState extends State<MSXHomeNavBarWidget> {
  late int _selectedIndex = widget.currentIndex;

  @override
  void didUpdateWidget(MSXHomeNavBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _selectedIndex = widget.currentIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = max(mediaQuery.padding.bottom, mediaQuery.viewPadding.bottom);
    final bg = context.cvColors().bgFirst;
    // 导航栏根节点只向 Scaffold 申报标准容器高度，避免 Trade 图标上探的
    // 13px 提前截断页面内容；根节点同时接管溢出区域的命中测试。
    return _OverflowHitTestStack(
      overflowTop: _kTradeOverflow,
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: double.infinity,
          height: _kTabBarHeight + bottomInset,
        ),
        Positioned.fill(child: ColoredBox(color: bg)),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: ColoredBox(
            color: context.cvColors().borderSubtle,
            child: const SizedBox(height: 0.5, width: double.infinity),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: -_kTradeOverflow,
          height: _kTradeOverflow + _kTabBarHeight,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(
                widget.tabs.length,
                (index) => MSXHomeTabWidget(
                  itemData: widget.tabs[index],
                  isActive: _selectedIndex == index,
                  onTap: () {
                    if (index == widget.loginRequiredTabIndex &&
                        !MSXUserInfoManager().isLogin()) {
                      pushToLogin();
                      return;
                    }
                    setState(() {
                      _selectedIndex = index;
                    });
                    widget.onTap(index);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 允许 Trade 图标在导航栏标准高度上方绘制并响应点击。
///
/// Flutter 默认只会在 RenderBox 自身范围内继续对子节点做命中测试；导航栏缩短
/// 13px 后，普通 Stack 会导致 Trade 图标上探部分可见但无法点击。
class _OverflowHitTestStack extends Stack {
  const _OverflowHitTestStack({
    required this.overflowTop,
    required super.children,
    super.clipBehavior,
  });

  final double overflowTop;

  @override
  RenderStack createRenderObject(BuildContext context) {
    return _RenderOverflowHitTestStack(
      overflowTop: overflowTop,
      alignment: alignment,
      textDirection: textDirection ?? Directionality.maybeOf(context),
      fit: fit,
      clipBehavior: clipBehavior,
    );
  }

  @override
  void updateRenderObject(
      BuildContext context, _RenderOverflowHitTestStack renderObject) {
    renderObject
      ..overflowTop = overflowTop
      ..alignment = alignment
      ..textDirection = textDirection ?? Directionality.maybeOf(context)
      ..fit = fit
      ..clipBehavior = clipBehavior;
  }
}

class _RenderOverflowHitTestStack extends RenderStack {
  _RenderOverflowHitTestStack({
    required double overflowTop,
    required super.alignment,
    required super.textDirection,
    required super.fit,
    required super.clipBehavior,
  }) : _overflowTop = overflowTop;

  double _overflowTop;

  double get overflowTop => _overflowTop;

  set overflowTop(double value) {
    if (_overflowTop == value) return;
    _overflowTop = value;
    markNeedsPaint();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final hitBounds = Rect.fromLTWH(
      0,
      -overflowTop,
      size.width,
      size.height + overflowTop,
    );
    if (!hitBounds.contains(position)) return false;
    if (hitTestChildren(result, position: position) || hitTestSelf(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}
