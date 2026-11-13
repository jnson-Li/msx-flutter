import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'
    hide RefreshIndicator, RefreshIndicatorState;
import 'package:msx/msx_widgets/msx_logo_loading_frames.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 下拉刷新头部：按设计稿「下拉.svg / Loading.svg」的线条 Logo 动画绘制。
///
/// - 下拉阶段：描边进度与手指下拉距离联动（进度条式填充），下拉到触发距离时刚好画满；
///   未松手时上推则填充逐步回退，手指停住即保持当前进度；松手未达触发距离则随回弹逐步消失；
/// - 松手刷新阶段：循环播放「Loading.svg」的描边接力追逐（1.9s）；
/// - 亮/暗色：动画时长相同，仅轨道色和描边色取设计稿对应的两套颜色。
///
/// 设计稿 SVG 的描边动画依赖 CSS（stroke-dasharray），flutter_svg 不支持，
/// 因此将 SVG 的路径数据转为 [Path]，通过 [PathMetric.extractPath] 原生绘制。
class MSXLogoRefreshHeader extends RefreshIndicator {
  const MSXLogoRefreshHeader({super.key})
      : super(refreshStyle: RefreshStyle.Follow, height: headerHeight);

  /// 头部占位高度，刷新中内容区会停留下移这个高度。
  static const double headerHeight = 50;

  /// 图标尺寸（对应设计稿 72×72 画布缩放后的大小）。
  static const double iconSize = 28;

  /// 未能读取全局配置时使用的触发距离，与 RefreshConfiguration 默认值一致。
  static const double defaultTriggerDistance = 80;

  @override
  State<StatefulWidget> createState() => MSXLogoRefreshHeaderState();
}

@visibleForTesting
class MSXLogoRefreshHeaderState
    extends RefreshIndicatorState<MSXLogoRefreshHeader>
    with TickerProviderStateMixin {
  /// 下拉阶段的描边进度（0~1），驱动 CustomPaint 重绘而不重建 Widget。
  final ValueNotifier<double> progress = ValueNotifier<double>(0);

  /// 是否处于刷新（Loading）阶段；为 true 时按 [_loopController] 播放 Loading.svg 关键帧。
  final ValueNotifier<bool> loading = ValueNotifier<bool>(false);

  late final AnimationController _loopController;

  /// 本轮刷新已结束（completed/failed），回到 idle 时需清零进度。
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _loopController = AnimationController(
      vsync: this,
      duration: MSXLogoLoadingFrames.loading.duration,
    );
  }

  @override
  void onOffsetChange(double offset) {
    // 刷新中由 Loading 关键帧驱动；仅在下拉阶段处理
    if (loading.value) return;
    if (mode != RefreshStatus.idle && mode != RefreshStatus.canRefresh) return;
    // 描边进度 = 下拉距离 / 触发距离：手指下拉填充、上推回退，到达触发距离时刚好画满；
    // 松手回弹时 offset 逐步减小，填充随之逐步消失
    final trigger = configuration?.headerTriggerDistance ??
        MSXLogoRefreshHeader.defaultTriggerDistance;
    progress.value = (offset / trigger).clamp(0.0, 1.0).toDouble();
  }

  @override
  void onModeChange(RefreshStatus? mode) {
    switch (mode) {
      case RefreshStatus.refreshing:
        // 松手进入刷新：从头循环播放 Loading 关键帧
        loading.value = true;
        _loopController.repeat();
        break;
      case RefreshStatus.completed:
      case RefreshStatus.failed:
        // 结束时停止循环并保持完整 Logo，随头部收起
        _loopController.stop();
        loading.value = false;
        _finished = true;
        progress.value = 1;
        break;
      case RefreshStatus.idle:
        _loopController.stop();
        _loopController.value = 0;
        loading.value = false;
        // 仅刷新结束收起后才清零；下拉/回弹中的 idle 切换由 onOffsetChange 驱动进度，避免填充突然消失
        if (_finished) progress.value = 0;
        _finished = false;
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    _loopController.dispose();
    loading.dispose();
    progress.dispose();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context, RefreshStatus? mode) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // 下拉刷新区域：居中展示描边 Logo，进度变化只触发 CustomPaint 重绘
    return Center(
      child: SizedBox(
        width: MSXLogoRefreshHeader.iconSize,
        height: MSXLogoRefreshHeader.iconSize,
        child: CustomPaint(
          painter: MSXLogoRefreshPainter(
            progress: progress,
            loading: loading,
            loop: _loopController,
            frames: MSXLogoLoadingFrames.loading,
            trackColor:
                isDark ? const Color(0xFF2B2E33) : const Color(0xFFEBEDF1),
            strokeColor:
                isDark ? const Color(0xFFF2F4F6) : const Color(0xFF0D0E0F),
          ),
        ),
      ),
    );
  }
}

/// 绘制 Logo 轨道（完整路径）与描边：下拉时按 [progress] 截取，刷新时按 Loading.svg 关键帧绘制。
class MSXLogoRefreshPainter extends CustomPainter {
  MSXLogoRefreshPainter({
    required this.progress,
    required this.loading,
    required this.loop,
    required this.frames,
    required this.trackColor,
    required this.strokeColor,
  }) : super(repaint: Listenable.merge([progress, loading, loop]));

  /// 下拉阶段描边进度（0~1）。
  final ValueListenable<double> progress;

  /// 是否处于刷新阶段。
  final ValueListenable<bool> loading;

  /// 刷新阶段的循环进度（0~1），对应 Loading.svg 一个周期。
  final Animation<double> loop;

  /// 当前主题的 Loading 帧数据。
  final MSXLogoLoadingFrames frames;
  final Color trackColor;
  final Color strokeColor;

  /// 设计稿画布尺寸（72×72），路径与线宽均基于此坐标系。
  static const double _designSize = 72;
  static const double _strokeWidth = 5.4;

  static final ui.Path _logoPath = _buildLogoPath();

  /// Logo 路径（72×72 设计稿坐标系），仅供测试在像素级校验时取点。
  @visibleForTesting
  static ui.Path get logoPath => _logoPath;

  /// 对应设计稿 SVG 中 Vector_3 / Vector_4 的路径，含 translate(6.05449, 4.99091)。
  static ui.Path _buildLogoPath() {
    final path = ui.Path()
      ..moveTo(39.5182, 43.2818)
      ..lineTo(40.2243, 44.9071)
      ..cubicTo(42.339, 49.7745, 48.3176, 51.5787, 52.7718, 48.6936)
      ..cubicTo(56.2, 46.473, 57.5903, 42.1453, 56.0966, 38.3436)
      ..lineTo(46.3582, 13.5569)
      ..cubicTo(44.3721, 8.50176, 37.2815, 8.329, 35.0515, 13.2815)
      ..lineTo(21.0623, 44.3497)
      ..cubicTo(19.0535, 48.811, 13.9618, 50.9894, 9.34789, 49.3616)
      ..cubicTo(4.26528, 47.5684, 1.72316, 41.8821, 3.77541, 36.8985)
      ..cubicTo(7.31406, 28.3053, 12.1761, 16.4903, 12.9682, 14.5227)
      ..cubicTo(15.2591, 9.24545, 20.4955, 8.95909, 23.2773, 11.25)
      ..cubicTo(23.9318, 11.789, 24.9545, 13.0091, 24.9545, 13.0091);
    return path.shift(const Offset(6.05449, 4.99091));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.shortestSide / _designSize;
    canvas.scale(scale);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round;

    // 轨道：完整路径
    canvas.drawPath(_logoPath, paint..color = trackColor);

    // 描边：下拉时从起点按进度截取；刷新时按关键帧绘制两段接力描边
    paint.color = strokeColor;
    final metrics = _logoPath.computeMetrics().toList();
    if (loading.value) {
      final position = loop.value.clamp(0.0, 1.0) * (frames.count - 1);
      for (var i = 0; i < frames.starts.length; i++) {
        _drawSegment(
          canvas,
          metrics,
          paint,
          _sample(frames.starts[i], position),
          _sample(frames.ends[i], position),
        );
      }
    } else {
      _drawSegment(canvas, metrics, paint, 0, progress.value);
    }
    canvas.restore();
  }

  /// 在帧数据 [table] 中按浮点帧位置做线性插值，与 CSS 关键帧间 linear 插值一致。
  static double _sample(List<double> table, double position) {
    final index = position.floor().clamp(0, table.length - 1);
    final next = (index + 1).clamp(0, table.length - 1);
    final fraction = position - index;
    return table[index] + (table[next] - table[index]) * fraction;
  }

  /// 绘制路径上 [start]~[end]（0~1 比例）的一段描边；长度非正时不绘制，避免圆头产生小圆点。
  static void _drawSegment(
    Canvas canvas,
    List<ui.PathMetric> metrics,
    Paint paint,
    double start,
    double end,
  ) {
    final from = start.clamp(0.0, 1.0).toDouble();
    final to = end.clamp(0.0, 1.0).toDouble();
    if (to - from <= 0) return;
    for (final metric in metrics) {
      canvas.drawPath(
          metric.extractPath(metric.length * from, metric.length * to), paint);
    }
  }

  @override
  bool shouldRepaint(MSXLogoRefreshPainter oldDelegate) {
    return oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.progress != progress ||
        oldDelegate.loading != loading ||
        oldDelegate.loop != loop ||
        oldDelegate.frames != frames;
  }
}
