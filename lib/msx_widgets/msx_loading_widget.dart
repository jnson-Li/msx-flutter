import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:lottie/lottie.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

/// 自定义加载组件
/// 提供多种样式的加载动画
class MSXJCLoadingWidget extends StatelessWidget {
  /// 加载动画类型
  final MSXJCLoadingType type;

  /// 加载提示文本
  final String? text;

  /// 加载动画颜色
  final Color? color;

  /// 加载动画大小
  final double size;

  /// 文本样式
  final TextStyle? textStyle;

  /// 是否显示遮罩背景
  final bool showMask;

  /// 遮罩背景颜色
  final Color? maskColor;

  const MSXJCLoadingWidget({
    Key? key,
    this.type = MSXJCLoadingType.circle,
    this.text,
    this.color,
    this.size = 50.0,
    this.textStyle,
    this.showMask = false,
    this.maskColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 获取主题颜色
    final themeColor = color ?? Theme.of(context).primaryColor;

    // 构建加载指示器
    Widget loadingIndicator;

    switch (type) {
      case MSXJCLoadingType.circle:
        loadingIndicator = SpinKitCircle(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.wave:
        loadingIndicator = SpinKitWave(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.doubleBounce:
        loadingIndicator = SpinKitDoubleBounce(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.pulse:
        loadingIndicator = SpinKitPulse(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.threeBounce:
        loadingIndicator = SpinKitThreeBounce(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.fadingCircle:
        loadingIndicator = SpinKitFadingCircle(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.chasingDots:
        loadingIndicator = SpinKitChasingDots(
          color: themeColor,
          size: size,
        );
        break;
      case MSXJCLoadingType.brand:
        // 品牌 Logo Lottie 动画，自动根据主题切换 Dark / Light 资源
        final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
        loadingIndicator = Lottie.asset(
          isDark
              ? 'assets/lottie/brand_loading_dark.json'
              : 'assets/lottie/brand_loading_light.json',
          width: size,
          height: size,
          fit: BoxFit.contain,
          repeat: true,
        );
        // 品牌动画不需要外层 padding 容器，直接返回
        return loadingIndicator;
      case MSXJCLoadingType.progressBar:
        // 顶部线性进度条，直接返回独立的动画组件
        return _MSXProgressBarLoading(color: themeColor, height: size);
      case MSXJCLoadingType.circleArc:
        // 圆弧旋转 Loading，直接返回独立的动画组件
        return _MSXCircleArcLoading(color: themeColor, size: size);
    }

    // 构建加载组件
    Widget loadingWidget = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        loadingIndicator,
        if (text != null && text!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: Text(
              text!,
              style: textStyle ??
                  TextStyle(
                    color: themeColor,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
      ],
    );

    // 添加容器和背景
    loadingWidget = Container(
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 32.0),
      decoration: BoxDecoration(
        color: showMask ? Colors.black.withOpacity(0.7) : Colors.transparent,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: loadingWidget,
    );

    // 如果有遮罩层，添加居中布局
    if (showMask) {
      return Material(
        type: MaterialType.transparency,
        child: Center(
          child: loadingWidget,
        ),
      );
    }

    return loadingWidget;
  }

  /// 在Overlay上显示全屏加载
  static OverlayEntry? _overlayEntry;

  /// 显示全屏加载
  static void show(
    BuildContext context, {
    MSXJCLoadingType type = MSXJCLoadingType.circle,
    String? text,
    Color? color,
    double size = 50.0,
    TextStyle? textStyle,
    Color? maskColor,
  }) {
    hide();

    _overlayEntry = OverlayEntry(
      builder: (context) => MSXJCLoadingWidget(
        type: type,
        text: text,
        color: color,
        size: size,
        textStyle: textStyle,
        showMask: true,
        maskColor: maskColor,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  /// 隐藏全屏加载
  static void hide() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }
}

/// 加载动画类型
enum MSXJCLoadingType {
  /// 圆形旋转
  circle,

  /// 波浪
  wave,

  /// 双弹跳
  doubleBounce,

  /// 脉冲
  pulse,

  /// 三弹跳
  threeBounce,

  /// 渐变圆圈
  fadingCircle,

  /// 追逐点
  chasingDots,

  /// 品牌 Logo 动画（Lottie），自动跟随主题切换 Dark / Light
  brand,

  /// 顶部线性进度条，2px 高，从左到右滑动
  progressBar,

  /// 圆弧旋转 Loading，一比一还原设计稿 3/4 圆弧持续旋转
  circleArc,
}

/// 顶部进度条 Loading 动画
///
/// 一比一还原设计稿：全宽容器内一段约 40% 宽的色块从左到右循环滑动，
/// 高度 2px，颜色跟随主题 textFirst。
class _MSXProgressBarLoading extends StatefulWidget {
  const _MSXProgressBarLoading({
    required this.color,
    this.height = 2,
  });

  final Color color;
  final double height;

  @override
  State<_MSXProgressBarLoading> createState() => _MSXProgressBarLoadingState();
}

class _MSXProgressBarLoadingState extends State<_MSXProgressBarLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _ProgressBarPainter(
              progress: _controller.value,
              color: widget.color,
            ),
          );
        },
      ),
    );
  }
}

/// 绘制进度条滑块：约 40% 宽度的色块在全宽内循环移动
class _ProgressBarPainter extends CustomPainter {
  const _ProgressBarPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 滑块宽度约占容器的 40%（设计稿 159/390 ≈ 0.41）
    final barWidth = size.width * 0.4;
    // 滑块从 -barWidth 滑到 size.width，形成从左进入到右侧消失的循环
    final totalTravel = size.width + barWidth;
    final left = -barWidth + totalTravel * progress;
    final rect = Rect.fromLTWH(left, 0, barWidth, size.height);
    canvas.drawRect(rect, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ProgressBarPainter oldDelegate) {
    return progress != oldDelegate.progress || color != oldDelegate.color;
  }
}

/// 圆弧旋转 Loading 动画
///
/// 一比一还原设计稿：3/4 圆弧（270°）持续匀速旋转。
/// 设计稿 SVG 参数：16×16 容器，圆弧 strokeWidth = 1.33/16 ≈ 0.083 倍。
class _MSXCircleArcLoading extends StatefulWidget {
  const _MSXCircleArcLoading({
    required this.color,
    required this.size,
  });

  final Color color;
  final double size;

  @override
  State<_MSXCircleArcLoading> createState() => _MSXCircleArcLoadingState();
}

class _MSXCircleArcLoadingState extends State<_MSXCircleArcLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: _controller.value * 2 * 3.14159265,
            child: child,
          );
        },
        child: CustomPaint(
          painter: _CircleArcPainter(color: widget.color),
        ),
      ),
    );
  }
}

/// 绘制 3/4 圆弧（270°），一比一还原设计稿 SVG
class _CircleArcPainter extends CustomPainter {
  const _CircleArcPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // 设计稿 strokeWidth = 1.33/13.33 ≈ 0.1 的圆弧半径比例
    final strokeWidth = s * 0.1;
    final radius = (s - strokeWidth) / 2;
    final center = Offset(s / 2, s / 2);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // 从顶部 (-90°) 开始，绘制 270°（3/4 圆弧）
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708, // -π/2，即顶部
      4.7124, // 3π/2 = 270°
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircleArcPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
