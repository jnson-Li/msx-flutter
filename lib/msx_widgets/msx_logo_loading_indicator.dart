import 'package:flutter/material.dart';
import 'package:msx/msx_widgets/msx_logo_loading_frames.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

/// 全局 loading 指示器：循环播放设计稿「Loading.svg」的 Logo 描边接力动画（1.9s 一圈）。
///
/// 亮/暗色动画相同，仅颜色不同：亮色 `#EBEDF1` 轨道 + `#0D0E0F` 描边，
/// 暗色 `#2B2E33` 轨道 + `#F2F4F6` 描边。通过 [MSXLoading.config] 设置给
/// EasyLoading 的 `indicatorWidget`，所有 `MSXLoading.show()` 共用。
class MSXLogoLoadingIndicator extends StatefulWidget {
  const MSXLogoLoadingIndicator({super.key, this.size = defaultSize});

  /// 全局 loading 的默认尺寸。
  static const double defaultSize = 36;

  /// 亮色：轨道色 / 描边色。
  static const Color lightTrackColor = Color(0xFFEBEDF1);
  static const Color lightStrokeColor = Color(0xFF0D0E0F);

  /// 暗色：轨道色 / 描边色。
  static const Color darkTrackColor = Color(0xFF2B2E33);
  static const Color darkStrokeColor = Color(0xFFF2F4F6);

  final double size;

  @override
  State<MSXLogoLoadingIndicator> createState() =>
      _MSXLogoLoadingIndicatorState();
}

class _MSXLogoLoadingIndicatorState extends State<MSXLogoLoadingIndicator>
    with SingleTickerProviderStateMixin {
  /// 循环动画控制器，随 Widget 销毁释放，避免 loading 关闭后继续驱动。
  late final AnimationController _controller;

  /// 刷新（Loading）阶段固定为 true，绘制器据此按关键帧播放。
  final ValueNotifier<bool> _loading = ValueNotifier<bool>(true);

  /// 下拉进度在 loading 场景不使用，固定为 0。
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MSXLogoLoadingFrames.loading.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _loading.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // 全局 loading：固定尺寸的 Logo 描边动画，帧变化只触发 CustomPaint 重绘
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: MSXLogoRefreshPainter(
          progress: _progress,
          loading: _loading,
          loop: _controller,
          frames: MSXLogoLoadingFrames.loading,
          trackColor: isDark
              ? MSXLogoLoadingIndicator.darkTrackColor
              : MSXLogoLoadingIndicator.lightTrackColor,
          strokeColor: isDark
              ? MSXLogoLoadingIndicator.darkStrokeColor
              : MSXLogoLoadingIndicator.lightStrokeColor,
        ),
      ),
    );
  }
}

/// 带底框的全局 loading：圆角底框 + [MSXLogoLoadingIndicator]（36x36），底框颜色随亮/暗色切换。
///
/// - 亮色：白色底框（`#FFFFFF`）+ 浅阴影，避免在白色页面上"消失"；
/// - 暗色：深灰底框（`#222429`），与 `#2B2E33` 轨道、`#F2F4F6` 描边保持对比。
///
/// 仅用于验证码等需要底框的自绘 loading；全局 [MSXLoading.config] 使用无底框的 [MSXLogoLoadingIndicator]。
class MSXLogoLoadingBox extends StatelessWidget {
  const MSXLogoLoadingBox({super.key});

  /// 底框边长与圆角。
  static const double boxSize = 64;
  static const double boxRadius = 12;

  /// 亮色底框颜色与阴影。
  static const Color lightBackgroundColor = Color(0xFFFFFFFF);
  static const Color lightShadowColor = Color(0x1F000000);

  /// 暗色底框颜色。
  static const Color darkBackgroundColor = Color(0xFF222429);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // 底框：固定尺寸居中容器，颜色随主题；阴影仅亮色使用
    return Container(
      width: boxSize,
      height: boxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? darkBackgroundColor : lightBackgroundColor,
        borderRadius: BorderRadius.circular(boxRadius),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: lightShadowColor,
                  blurRadius: 12,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: const MSXLogoLoadingIndicator(),
    );
  }
}
