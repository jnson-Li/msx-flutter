import 'dart:math';
import 'dart:ui';

import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 首页底部导航控件
class MSXHomeNavBarWidget extends StatefulWidget {
  // Tab数据
  final List<MSXNavItemData> tabs;

  // Tab 点击事件
  final Function(int) onTap;

  // 当前索引
  final int currentIndex;

  /// 需要登录才能进入的 Tab 索引（资产 Tab，随 hideFutures 动态变化）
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

class MSX_HomeNavBarState extends State<MSXHomeNavBarWidget> with SingleTickerProviderStateMixin {
  late int _selectedIndex = 0;
  late AnimationController _controller;
  double _backgroundOffset = 0;
  double _backgroundWidth = 0;
  double _parentWidth = 0; // 添加父容器宽度变量
  bool _isLayoutReady = false; // 添加布局就绪标志

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(MSXHomeNavBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外部索引变化时，延迟更新内部状态
    if (oldWidget.currentIndex != widget.currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _animateToIndex(widget.currentIndex);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 计算背景位置（基于父容器宽度）
  void _calculateBackgroundPositions() {
    if (_parentWidth <= 0) return;

    final tabCount = widget.tabs.length;
    final tabWidth = _parentWidth / tabCount;

    // 背景宽度为Tab宽度的100%
    _backgroundWidth = tabWidth * 1;

    // 计算当前选中Tab的背景位置
    _backgroundOffset = _selectedIndex * tabWidth + (tabWidth - _backgroundWidth) / 2;

    setState(() {
      _isLayoutReady = true;
    });
  }

  /// 执行动画到指定索引
  void _animateToIndex(int index) {
    if (index == _selectedIndex || !_isLayoutReady) return;

    final oldIndex = _selectedIndex;

    // 立即更新内部状态，但不调用外部回调
    setState(() {
      _selectedIndex = index;
    });

    // 计算动画起始值和结束值
    final tabWidth = _parentWidth / widget.tabs.length;
    final startOffset = oldIndex * tabWidth + (tabWidth - _backgroundWidth) / 2;
    final endOffset = index * tabWidth + (tabWidth - _backgroundWidth) / 2;

    // 使用Tween动画
    final tween = Tween<double>(begin: startOffset, end: endOffset);
    final animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    _controller.reset();
    _controller.duration = const Duration(milliseconds: 100);

    // 监听动画值变化
    animation.addListener(() {
      setState(() {
        _backgroundOffset = tween.evaluate(animation);
      });
    });

    _controller.forward().then((_) {
      // 动画完成后确保位置准确
      _backgroundOffset = endOffset;
      if (mounted) {
        setState(() {});
      }
      _controller.removeListener(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    // 半透明毛玻璃圆角背景
    return ClipRRect(
          borderRadius: BorderRadius.circular(80),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 15.0,
              sigmaY: 15.0,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: context.cvColors().colorBlack.withValues(alpha: 0.08),
              ),
              // 如果是黑夜模式，左上右下边缘增加高光
              child: CustomPaint(
                painter: context.isDarkMode
                    ? MSXGradientBorderPainter(
                  borderWidth: 1.5,
                  colors: [Colors.white, Colors.transparent, Colors.white],
                  rotationAngle: 70,
                  borderRadius: 80,
                )
                    : null,
                // 限定导航栏宽高
                child: Container(
                    height: 64,
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: _buildNavBar()),
              )),
        ),
      ).marginOnly(
          top: MSXUIConstants.px_5,
          left: MSXUIConstants.commonPageMarginPro,
          right: MSXUIConstants.commonPageMarginPro,
          bottom: MSXUIConstants.commonPageMarginPro);
  }

  /// 构建主题色光标滑动导航栏
  Widget _buildNavBar() {
    return LayoutBuilder(builder: (context, constraints) {
      // 在LayoutBuilder中获取宽度并计算位置
      if (_parentWidth != constraints.maxWidth) {
        _parentWidth = constraints.maxWidth;
        // 延迟一帧确保布局稳定
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _calculateBackgroundPositions();
        });
      }
      return Stack(
        children: [
          // 滑动背景
          if (_isLayoutReady)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: _backgroundOffset,
              top: 4,
              bottom: 4,
              child: Container(
                width: _backgroundWidth,
                height: 49,
                decoration: BoxDecoration(
                  color: context.cvColors().main.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(80),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 16,
                      spreadRadius: 0,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),

          // Tab按钮（图标+文字）
          Row(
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
                  _animateToIndex(index);
                  widget.onTap(index);
                },
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// 渐变边框绘制器
class MSXGradientBorderPainter extends CustomPainter {
  final double borderWidth;
  final List<Color> colors;
  final double borderRadius;
  final double rotationAngle; // 旋转角度

  MSXGradientBorderPainter({
    required this.borderWidth,
    required this.colors,
    required this.borderRadius,
    this.rotationAngle = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 使用GradientTransform旋转渐变
    final rotatedGradient = LinearGradient(
      colors: colors,
      transform: GradientRotation(rotationAngle * (pi / 180)),
    );

    final paint = Paint()
      ..strokeWidth = borderWidth
      ..style = PaintingStyle.stroke
      ..shader = rotatedGradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    final rect = Rect.fromLTWH(
      borderWidth / 2,
      borderWidth / 2,
      size.width - borderWidth,
      size.height - borderWidth,
    );

    final rRect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(borderRadius),
    );

    canvas.drawRRect(rRect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
