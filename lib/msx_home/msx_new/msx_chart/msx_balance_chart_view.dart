import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_interface/msx_balance_chart_data_interface.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_controller.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:get/get.dart';

enum MSXBalanceChartDataType {
  oneDay,
  sevenDay,
  thirtyDay,
}

class MSXBalanceChartView extends StatefulWidget {
  final String controllerTag;
  final MSXBalanceChartDataType initDataType;
  final List<MSXBalanceChartTrendDataInterface>? initTrendItems;
  final int animationSeconds;

  // if you set this value is true then must set onlyChartDisplaySize
  final bool onlyChartDisplay;
  final Size? onlyChartDisplaySize;

  //render line color and bottom point color
  final Color? renderLineColor;

  // 是否显示资产（控制价格显示）
  final bool isShowAsset;

  // call back
  final void Function(MSXBalanceChartDataType dataType,
          List<MSXBalanceChartTrendDataInterface>? trendItems)?
      changedDataTypeCallBack;

  const MSXBalanceChartView(
      {Key? key,
      required this.controllerTag,
      this.initDataType = MSXBalanceChartDataType.oneDay,
      this.initTrendItems,
      this.onlyChartDisplay = false,
      this.onlyChartDisplaySize,
      this.animationSeconds = 1,
      this.renderLineColor,
      this.isShowAsset = true,
      this.changedDataTypeCallBack})
      : super(key: key);

  @override
  MSXBalanceChartState createState() => MSXBalanceChartState();
}

class MSXBalanceChartState extends State<MSXBalanceChartView>
    with TickerProviderStateMixin {
  double? dividerPosition = null; // 分割线位置 (0.0 - 1.0)
  late MSXBalanceChartController controller;

  void dispose() {
    Get.delete<MSXBalanceChartController>(tag: widget.controllerTag);
    super.dispose();
  }

  @override
  void initState() {
    _lineColor = widget.renderLineColor ?? _lineColor;
    controller = Get.put(
      MSXBalanceChartController(
          initDataType: widget.initDataType,
          initTrendItems: widget.initTrendItems,
          isShowAsset: widget.isShowAsset),
      tag: widget.controllerTag,
    );
    super.initState();
    controller.animationController = AnimationController(
        vsync: this, duration: Duration(seconds: widget.animationSeconds));
    if (controller.isLoading.value == false) {
      controller.animationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    Size newScreenSize = MediaQuery.of(context).size;
    double screenWidth = MediaQuery.of(context).size.width;

    return GetBuilder<MSXBalanceChartController>(
      tag: widget.controllerTag,
      builder: (controller) {
        if (controller.isLoading.value == false) {
          if (widget.onlyChartDisplay) {
            controller.handleDataToPath(
                widget.onlyChartDisplaySize ?? const Size(0, 0),
                (controller.currentChatDataPoint));
            controller.oldChatDataPoint = controller.currentChatDataPoint;
            if (controller.currentChatDataPoint.isEmpty) {
              return const Center(
                child: MSXEmptyDataWidget(),
              );
            }
            return _onlyChartWidget();
          }
          if (controller.currentChatDataPoint.isNotEmpty &&
                  (controller.currentChatDataPoint.length !=
                          controller.oldChatDataPoint.length ||
                      controller.currentChatDataPoint.last !=
                          controller.oldChatDataPoint.last) ||
              controller.oldScreenSize != newScreenSize) {
            controller.oldScreenSize = newScreenSize;
            controller.handleDataToPath(
                Size(screenWidth - 32, 140), (controller.currentChatDataPoint));
            controller.oldChatDataPoint = controller.currentChatDataPoint;
          }
        }
        return Container(
          child: Column(
            children: [
              Obx(() => controller.isLoading.value
                  ? const MSXLineChartLoading()
                  : Container(
                      height: 140,
                      width: double.infinity,
                      child: controller.currentChatDataPoint.isEmpty
                          ? const MSXEmptyDataWidget(
                              top: 15,
                              isCenter: true,
                            )
                          : GestureDetector(
                              onTapDown: (details) {
                                RenderBox renderBox =
                                    context.findRenderObject() as RenderBox;
                                double width = renderBox.size.width;
                                double tolerance = 20.0; // 20像素的容差
                                double newPosition =
                                    (details.localPosition.dx / width)
                                        .clamp(0.0, 0.999999);
                                if (details.localPosition.dx >=
                                    width - tolerance) {
                                  newPosition = 1;
                                }

                                setState(() {
                                  dividerPosition = newPosition.clamp(
                                      0.0000001, 0.9999999999);
                                });
                                controller.isScrollChart.value = true;
                              },
                              onTapUp: (details) {
                                setState(() {
                                  dividerPosition = null;
                                  // _controller.forward(from: 0);
                                });
                                controller.isScrollChart.value = false;
                              },
                              onHorizontalDragStart: (details) {
                                RenderBox renderBox =
                                    context.findRenderObject() as RenderBox;
                                double width = renderBox.size.width;
                                double tolerance = 20.0; // 20像素的容差
                                double newPosition =
                                    (details.localPosition.dx / width)
                                        .clamp(0.0, 0.999999);
                                if (details.localPosition.dx >=
                                    width - tolerance) {
                                  newPosition = 1;
                                }

                                setState(() {
                                  dividerPosition = newPosition.clamp(
                                      0.0000001, 0.9999999999);
                                });
                                controller.isScrollChart.value = true;
                              },
                              onHorizontalDragUpdate: (details) {
                                RenderBox renderBox =
                                    context.findRenderObject() as RenderBox;
                                double width = renderBox.size.width;
                                double newPosition =
                                    (details.localPosition.dx / width)
                                        .clamp(0.0, 0.999999);

                                setState(() {
                                  dividerPosition = newPosition.clamp(
                                      0.0000001, 0.9999999999);
                                });
                              },
                              onHorizontalDragEnd: (details) {
                                setState(() {
                                  dividerPosition = null;
                                  // _controller.forward(from: 0);
                                });
                                controller.isScrollChart.value = false;
                              },
                              onHorizontalDragCancel: () {
                                setState(() {
                                  dividerPosition = null;
                                  // _controller.forward(from: 0);
                                });
                                controller.isScrollChart.value = false;
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                                child: AnimatedBuilder(
                                  animation: controller.animationController,
                                  builder: (context, child) {
                                    return CustomPaint(
                                      size: const Size(double.infinity, 180),
                                      painter: MSXCurveChartPainter(
                                          controller.currentChatDataPoint,
                                          dividerPosition,
                                          context.cvColors().textSecond,
                                          controller.animationController.value,
                                          controller.smoothPath,
                                          controller.initPoints,
                                          controller.x2Index,
                                          controller.tolerance,
                                          controller.minPriceClosestPoint,
                                          controller.maxPriceClosestPoint,
                                          controller.minPriceIndex,
                                          controller.maxPriceIndex,
                                          context.cvColors().textFirst,
                                          maxAndMinlabeColor:
                                              context.cvColors().textThird,
                                          isShowAsset: widget.isShowAsset),
                                    );
                                  },
                                ),
                              )),
                    )),
              const SizedBox(height: 16),
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: controller.isScrollChart.value
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: controller.bottomDisplayLable
                              .map((t) => SizedBox(
                                    height: 28,
                                    child: Text(t,
                                        style: context
                                            .font14()
                                            .copyWith(color: context.cvColors().textFirst)),
                                  ))
                              .toList())
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                                onTap: () async {
                                  final newData = await controller.requestBalance(type: 1);
                                  widget.changedDataTypeCallBack
                                      ?.call(MSXBalanceChartDataType.oneDay, newData);
                                },
                                child: Obx(() => Container(
                                      height: 24,
                                      alignment: AlignmentDirectional.center,
                                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                                      decoration: controller.currentType.value == 1
                                          ? BoxDecoration(
                                              color: context.cvColors().bgSecond,
                                              borderRadius: BorderRadius.circular(24))
                                          : null,
                                      child: Text(context.l10n().chart_1_day,
                                          style: context.font12().copyWith(
                                              color: controller.currentType.value == 1
                                                  ? context.cvColors().textFirst
                                                  : context.cvColors().textThird)),
                                    ))),
                            InkWell(
                                onTap: () async {
                                  final newData = await controller.requestBalance(type: 2);
                                  widget.changedDataTypeCallBack
                                      ?.call(MSXBalanceChartDataType.sevenDay, newData);
                                },
                                child: Obx(() => Container(
                                      height: 24,
                                      alignment: AlignmentDirectional.center,
                                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                                      decoration: controller.currentType.value == 2
                                          ? BoxDecoration(
                                              color: context.cvColors().bgSecond,
                                              borderRadius: BorderRadius.circular(24))
                                          : null,
                                      child: Text(context.l10n().chart_7_day,
                                          style: context.font12().copyWith(
                                              color: controller.currentType.value == 2
                                                  ? context.cvColors().textFirst
                                                  : context.cvColors().textThird)),
                                    ))),
                            InkWell(
                                onTap: () async {
                                  final newData = await controller.requestBalance(type: 3);
                                  widget.changedDataTypeCallBack
                                      ?.call(MSXBalanceChartDataType.thirtyDay, newData);
                                },
                                child: Obx(() => Container(
                                      height: 24,
                                      alignment: AlignmentDirectional.center,
                                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                                      decoration: controller.currentType.value == 3
                                          ? BoxDecoration(
                                              color: context.cvColors().bgSecond,
                                              borderRadius: BorderRadius.circular(24))
                                          : null,
                                      child: Text(context.l10n().chart_30_day,
                                          style: context.font12().copyWith(
                                              color: controller.currentType.value == 3
                                                  ? context.cvColors().textFirst
                                                  : context.cvColors().textThird)),
                                    ))),
                          ],
                        )),
            ],
          ),
        );
      },
    );
  }

  Widget _onlyChartWidget() {
    return Obx(() => controller.isLoading.value
        ? Container().intoShimmer(context)
        : Container(
            width: widget.onlyChartDisplaySize?.width ?? 0,
            height: widget.onlyChartDisplaySize?.height ?? 0,
            child: AnimatedBuilder(
              animation: controller.animationController,
              builder: (context, child) {
                return CustomPaint(
                  size: widget.onlyChartDisplaySize ?? const Size(0, 0),
                  painter: MSXCurveChartPainter(
                      controller.currentChatDataPoint,
                      null,
                      context.cvColors().textSecond,
                      controller.animationController.value,
                      controller.smoothPath,
                      controller.initPoints,
                      controller.x2Index,
                      controller.tolerance,
                      null,
                      null,
                      controller.minPriceIndex,
                      controller.maxPriceIndex,
                      context.cvColors().textFirst,
                      onlyChartDisplay: widget.onlyChartDisplay,
                      isShowAsset: widget.isShowAsset),
                );
              },
            )));
  }
}

class MSXLineChartLoading extends StatelessWidget {
  final double height;
  final double width;

  const MSXLineChartLoading({
    super.key,
    this.height = 140,
    this.width = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: SizedBox(
        height: height,
        width: width,
      ),
    );
  }
}

class MSX_LineChartSkeletonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final points = [
      Offset(0, size.height * 0.7),
      Offset(size.width * 0.2, size.height * 0.6),
      Offset(size.width * 0.4, size.height * 0.65),
      Offset(size.width * 0.6, size.height * 0.5),
      Offset(size.width * 0.8, size.height * 0.6),
      Offset(size.width, size.height * 0.4),
    ];

    path.moveTo(points[0].dx, points[0].dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

//mark -- about chart
double lineStrokeWidth = 4;
Color _lineColor = MSXJCBaseColor.green6;
const double topLableH = 17;

class MSXChartPoint {
  final DateTime date;
  final double price;
  final String label;
  final String priceStr;
  final String fiat;

  MSXChartPoint(this.date, this.price, this.priceStr, this.label, this.fiat);
}

class MSXCurveChartPainter extends CustomPainter {
  final List<MSXChartPoint> data;
  double? dividerPosition;
  Color dividerColor;
  final double animationValue; // 0~1动画进度
  Map<int, int> x2Index;
  final double tolerance;
  Offset? minPriceClosestPoint;
  Offset? maxPriceClosestPoint;
  int minPriceIndex;
  int maxPriceIndex;

  final Path smoothPath;
  Offset? closestPoint;
  List<Offset> initPoints = [];
  Color labeColor;
  Color? maxAndMinlabeColor;

  ///only chart display not any touch for small chart display
  final bool onlyChartDisplay;

  /// 是否显示资产（控制价格显示）
  final bool isShowAsset;

  MSXCurveChartPainter(
      this.data,
      this.dividerPosition,
      this.dividerColor,
      this.animationValue,
      this.smoothPath,
      this.initPoints,
      this.x2Index,
      this.tolerance,
      this.minPriceClosestPoint,
      this.maxPriceClosestPoint,
      this.minPriceIndex,
      this.maxPriceIndex,
      this.labeColor,
      {this.onlyChartDisplay = false,
      this.maxAndMinlabeColor,
      this.isShowAsset = true});

  String topLable = '';

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    // handleDataToPath(size);
    // size = Size(size.width - 40, size.height);
    maxAndMinlabeColor = maxAndMinlabeColor ?? labeColor;

    if (onlyChartDisplay == true) {
      lineStrokeWidth = 2;
    } else {
      lineStrokeWidth = 3;
    }

    final tmpDividerPosition = dividerPosition == null ? 1 : dividerPosition!;
    double dividerX = size.width * tmpDividerPosition;
    double tolerance = size.width / initPoints.length - 2;
    closestPoint = _findReadClosestPointOnPath(initPoints, dividerX, tolerance);
    if (closestPoint != null) {
      final xKey = (closestPoint!.dx * 100000).round(); // 保留4位小数精度后转 int
      final index = x2Index[xKey];
      if (index != null) {
        topLable = data[index].label;
      }
    }

    final justDisplay = dividerPosition == null;
    if (justDisplay) {
      _drawLeftSideOptimized(canvas, initPoints, smoothPath, closestPoint, size,
          animationValue, justDisplay);

      _drawMinAndMaxPotin(canvas, closestPoint, size, justDisplay);
    } else {
      _drawLeftSideOptimizedNew(canvas, initPoints, smoothPath, closestPoint,
          size, animationValue, justDisplay);
    }

    // _dubugTest(canvas, initPoints, smoothPath, closestPoint, size,
    //     animationValue, justDisplay);

    if (!justDisplay) {
      _drawRightSide(canvas, initPoints, closestPoint, size);
    }

    if (!justDisplay) {
      _drawDivider(canvas, initPoints, closestPoint, size, topLable);
    }
  }

  @override
  bool shouldRepaint(MSXCurveChartPainter oldDelegate) {
    final repaint = oldDelegate.animationValue != animationValue ||
        oldDelegate.dividerPosition != dividerPosition ||
        oldDelegate.smoothPath != smoothPath ||
        oldDelegate.initPoints != initPoints ||
        oldDelegate.minPriceIndex != minPriceIndex ||
        oldDelegate.maxPriceIndex != maxPriceIndex;
    return repaint;
  }

  // base new
  void _drawLeftSide(
    Canvas canvas,
    List<Offset> points,
    Path renderPath,
    Offset? closestPoint,
    Size size,
    double animationValue,
    bool justDisplay,
  ) {
    if (closestPoint == null) {
      return;
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, closestPoint.dx, size.height));

    final fullPath = renderPath;

    final pathMetrics = fullPath.computeMetrics();
    Path animatedPath = Path();
    Offset? lastAnimatedPoint;

    for (final metric in pathMetrics) {
      final length = metric.length * animationValue.clamp(0.0, 1.0);
      final extractedPath = metric.extractPath(0, length);
      animatedPath.addPath(extractedPath, Offset.zero);

      if (length > 0) {
        final tangent = metric.getTangentForOffset(length);
        lastAnimatedPoint = tangent?.position;
      }
    }

    _drawLeftLine(canvas, closestPoint, size, animatedPath, justDisplay);

    Path fillPath =
        _createStraightFillPath(animatedPath, points, lastAnimatedPoint, size);

    Paint gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _lineColor.withValues(alpha: .3),
          _lineColor.withValues(alpha: .1),
          _lineColor.withValues(alpha: .05),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, gradientPaint);

    _drawDotPattern(canvas, fillPath, size, Colors.blue.withValues(alpha: .5));
    canvas.restore();
  }

  Path _createStraightFillPath(Path animatedPath, List<Offset> points,
      Offset? lastAnimatedPoint, Size size) {
    if (points.isEmpty) return Path();

    Path fillPath = Path.from(animatedPath);

    if (lastAnimatedPoint != null) {
      fillPath.lineTo(lastAnimatedPoint.dx, size.height);

      fillPath.lineTo(points.first.dx, size.height);

      fillPath.lineTo(points.first.dx, points.first.dy);

      fillPath.close();
    }

    return fillPath;
  }

  Path _createPerfectStraightFillPath(Path animatedPath, List<Offset> points,
      Offset? lastAnimatedPoint, Size size) {
    if (points.isEmpty || lastAnimatedPoint == null) return Path();

    Path fillPath = Path();

    fillPath.moveTo(points.first.dx, points.first.dy);

    fillPath.addPath(animatedPath, Offset.zero);

    fillPath = Path.from(animatedPath);

    fillPath.lineTo(lastAnimatedPoint.dx, size.height);

    fillPath.lineTo(points.first.dx, size.height);

    fillPath.close();

    return fillPath;
  }

  Path _createRectangleBasedFillPath(Path animatedPath, List<Offset> points,
      Offset? lastAnimatedPoint, Size size) {
    if (points.isEmpty || lastAnimatedPoint == null) return Path();

    Path fillPath = Path();

    fillPath.addPath(animatedPath, Offset.zero);

    double startX = points.first.dx;
    double endX = lastAnimatedPoint.dx;
    double bottomY = size.height;

    fillPath.lineTo(endX, bottomY);

    fillPath.lineTo(startX, bottomY);

    fillPath.close();

    return fillPath;
  }

  void _drawLeftSideOptimized(
    Canvas canvas,
    List<Offset> points,
    Path renderPath,
    Offset? closestPoint,
    Size size,
    double animationValue,
    bool justDisplay,
  ) {
    if (closestPoint == null) {
      closestPoint = Offset(size.width, 0);
      // return;
    }

    canvas.save();
    if (justDisplay) {
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));
    } else {
      canvas.clipRect(Rect.fromLTWH(0, 0, closestPoint.dx, size.height));
    }

    final pathMetrics = renderPath.computeMetrics();
    Path animatedPath = Path();
    Offset? lastAnimatedPoint;

    for (final metric in pathMetrics) {
      final length = metric.length * animationValue.clamp(0.0, 1.0);
      animatedPath.addPath(metric.extractPath(0, length), Offset.zero);
      if (length > 0) {
        final tangent = metric.getTangentForOffset(length);
        lastAnimatedPoint = tangent?.position;
      }
    }

    _drawLeftLine(canvas, closestPoint, size, animatedPath, justDisplay);

    if (onlyChartDisplay) {
      Path fillPath = _createRectangleBasedFillPath(
          animatedPath, points, lastAnimatedPoint, size);
      _drawSmallDotPattern(canvas, fillPath, size, _lineColor);
    } else {
      Path fillPath = _createRectangleBasedFillPath(
          animatedPath, points, lastAnimatedPoint, size);
      //shadow bottom
      Paint gradientPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _lineColor.withValues(alpha: .3),
            _lineColor.withValues(alpha: .1),
            _lineColor.withValues(alpha: .05),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(fillPath, gradientPaint);
      // _drawDotPattern(canvas, fillPath, size, _lineColor);
    }

    canvas.restore();
  }

  void _drawLeftSideOptimizedNew(
    Canvas canvas,
    List<Offset> points,
    Path renderPath,
    Offset? closestPoint,
    Size size,
    double animationValue,
    bool justDisplay,
  ) {
    if (closestPoint == null) {
      return;
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, closestPoint.dx, size.height));

    final pathMetrics = renderPath.computeMetrics();
    Path animatedPath = Path();
    Offset? lastAnimatedPoint;

    for (final metric in pathMetrics) {
      final length = metric.length;
      animatedPath.addPath(metric.extractPath(0, length), Offset.zero);

      if (length > 0) {
        final tangent = metric.getTangentForOffset(length);
        lastAnimatedPoint = tangent?.position;
      }
    }

    _drawLeftLine(canvas, closestPoint, size, animatedPath, justDisplay);

    Path fillPath = _createRectangleBasedFillPath(
        animatedPath, points, lastAnimatedPoint, size);
    //bottom shadow
    Paint gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _lineColor.withValues(alpha: .3),
          _lineColor.withValues(alpha: .1),
          _lineColor.withValues(alpha: .05),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, gradientPaint);
    // _drawDotPattern(canvas, fillPath, size, _lineColor);

    // _drawDotPattern(canvas, fillPath, size, _lineColor.withValues(alpha: .5));
    canvas.restore();
  }

// 额外的调试方法：绘制参考线来检查边界
  void _drawDebugLines(Canvas canvas, Offset? lastAnimatedPoint,
      List<Offset> points, Size size) {
    if (lastAnimatedPoint == null || points.isEmpty) return;

    Paint debugPaint = Paint()
      ..color = Colors.red
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(lastAnimatedPoint.dx, lastAnimatedPoint.dy),
      Offset(lastAnimatedPoint.dx, size.height),
      debugPaint,
    );

    canvas.drawLine(
      Offset(lastAnimatedPoint.dx, size.height),
      Offset(points.first.dx, size.height),
      debugPaint,
    );
  }

  void _drawLeftLine(Canvas canvas, Offset? closestPoint, Size size,
      Path linePath, bool justDisplay) {
    // Paint glowPaint1 = Paint()
    //   ..color = lineColor.withValues(alpha: 0.15)
    //   ..strokeWidth = lineStrokeWidth + 8
    //   ..style = PaintingStyle.stroke
    //   ..strokeCap = StrokeCap.butt
    //   ..maskFilter = MaskFilter.blur(BlurStyle.normal, 15);
    // canvas.drawPath(linePath, glowPaint1);

    // Paint glowPaint2 = Paint()
    //   ..color = lineColor.withValues(alpha: 0.4)
    //   ..strokeWidth = lineStrokeWidth + 3
    //   ..style = PaintingStyle.stroke
    //   ..strokeCap = StrokeCap.butt
    //   ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8);
    // canvas.drawPath(linePath, glowPaint2);

    Paint glowPaint3 = Paint()
      ..color = _lineColor.withValues(alpha: 0.6)
      ..strokeWidth = lineStrokeWidth + 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(linePath, glowPaint3);

    Paint corePaint = Paint()
      ..color = _lineColor
      ..strokeWidth = lineStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawPath(linePath, corePaint);
  }

  void _dubugTest(
      Canvas canvas,
      List<Offset> points,
      Path renderPath,
      Offset? closestPoint,
      Size size,
      double animationValue,
      bool justDisplay) {
    for (var item in points) {
      final whiteRadius = 5 * 1.3;
      final whitePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(item, whiteRadius, whitePaint);
    }
  }

  void _drawMinAndMaxPotin(
      Canvas canvas, Offset? closestPoint, Size size, bool justDisplay) {
    if (justDisplay && maxPriceClosestPoint != null) {
      double appearProgress = maxPriceIndex / (data.length - 1);
      if (animationValue >= appearProgress) {
        final item = data[maxPriceIndex];

        // 根据isShowAsset状态决定是否显示实际价格
        final displayText =
            isShowAsset ? '${item.fiat} ${item.priceStr}' : '******';

        final textPainter = TextPainter(
          text: TextSpan(
            text: displayText,
            style: TextStyle(
                color: maxAndMinlabeColor,
                fontSize: 12,
                fontWeight: MSXFontWeightXT.regular),
          ),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout();

        double labelX = maxPriceClosestPoint!.dx - textPainter.width / 2;
        double labelY = 0;

        if (labelX < 0) {
          labelX = 0;
        }

        if (labelX + textPainter.width > size.width) {
          labelX = size.width - textPainter.width;
        }
        textPainter.paint(canvas, Offset(labelX, labelY));
      }
    }
    //min
    if (justDisplay && minPriceClosestPoint != null) {
      double appearProgress = minPriceIndex / (data.length - 1);
      if (animationValue >= appearProgress) {
        final item = data[minPriceIndex];

        // 根据isShowAsset status决定是否显示实际价格
        final displayText =
            isShowAsset ? '${item.fiat} ${item.priceStr}' : '******';

        final textPainter = TextPainter(
          text: TextSpan(
            text: displayText,
            style: TextStyle(
                color: maxAndMinlabeColor,
                fontSize: 12,
                fontWeight: MSXFontWeightXT.regular),
          ),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout();

        double labelX = minPriceClosestPoint!.dx - textPainter.width / 2;
        double labelY = size.height;

        if (labelX < 0) {
          labelX = 0;
        }

        if (labelX + textPainter.width > size.width) {
          labelX = size.width - textPainter.width;
        }

        textPainter.paint(canvas, Offset(labelX, labelY));
      }
    }
  }

  void _drawDotPattern(Canvas canvas, Path fillPath, Size size, Color color) {
    Paint dotPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    // 在填充区域内绘制点状图案

    for (double x = 0; x < size.width; x += 4) {
      for (double y = 0; y < size.height; y += 4) {
        double opacity = 1 * (size.height - y) / size.height;
        dotPaint.color = color.withValues(alpha: opacity.clamp(0.0, 1.0));
        if (fillPath.contains(Offset(x, y))) {
          canvas.drawCircle(Offset(x, y), 1, dotPaint);
        }
      }
    }
  }

  void _drawSmallDotPattern(
      Canvas canvas, Path fillPath, Size size, Color color) {
    //color.withValues(alpha: 0.5)
    Paint dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // 在填充区域内绘制点状图案

    for (double x = 0; x < size.width; x += 4) {
      for (double y = 0; y < size.height; y += 4) {
        double opacity = 1 * (size.height - y) / size.height;
        dotPaint.color = color.withValues(alpha: opacity.clamp(0.3, 1.0));
        if (fillPath.contains(Offset(x, y))) {
          canvas.drawCircle(Offset(x, y), 1, dotPaint);
        }
      }
    }
  }

  void _drawRightSide(
      Canvas canvas, List<Offset> points, Offset? closestPoint, Size size) {
    if (closestPoint != null) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(
          closestPoint.dx, 0, size.width - closestPoint.dx, size.height));

      Paint linePaint = Paint()
        ..color = Colors.grey[400]!
        ..strokeWidth = lineStrokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      if (points.isNotEmpty) {
        final smoothPath = generateSmoothPath(points);
        canvas.drawPath(smoothPath, linePaint);
        Path fillPath = Path.from(smoothPath);
        if (points.isNotEmpty) {
          fillPath.lineTo(points.last.dx, size.height);
          fillPath.lineTo(points.first.dx, size.height);
          fillPath.close();
        }
        // 绘制点状图案
        _drawDotPattern(canvas, fillPath, size, Colors.grey);
      }

      canvas.restore();
    }
  }

  Offset? _findReadClosestPointOnPath(
      List<Offset> initPoints, double targetX, double tolerance) {
    Offset? closest;
    double minDx = double.infinity;

    for (int t = 0; t < initPoints.length; t += 1) {
      final pos = initPoints[t];
      // if (pos == null) continue;
      double dx = (pos.dx - targetX).abs();
      if (dx < minDx && dx < tolerance) {
        minDx = dx;
        closest = pos;
        break;
      }
    }

    return closest;
  }

  Offset? _findClosestPointOnPath(Path path, double targetX, double tolerance) {
    final metrics = path.computeMetrics();
    Offset? closest;
    double minDx = double.infinity;

    for (final metric in metrics) {
      for (double t = 0; t <= metric.length; t += 1) {
        final pos = metric.getTangentForOffset(t)?.position;
        if (pos == null) continue;
        double dx = (pos.dx - targetX).abs();
        if (dx < minDx && dx < tolerance) {
          minDx = dx;
          closest = pos;
          break;
        }
      }
    }

    return closest;
  }

  // static Path generateSmoothPath(List<Offset> points) {
  //   final path = Path();
  //   if (points.length < 2) return path;

  //   path.moveTo(points[0].dx, points[0].dy);
  //   for (int i = 1; i < points.length - 1; i++) {
  //     final p0 = points[i];
  //     final p1 = points[i + 1];
  //     final midPoint = Offset(
  //       (p0.dx + p1.dx) / 2,
  //       (p0.dy + p1.dy) / 2,
  //     );
  //     path.quadraticBezierTo(p0.dx, p0.dy, midPoint.dx, midPoint.dy);
  //   }

  //   path.lineTo(points.last.dx, points.last.dy);
  //   return path;
  // }

  static Path generateSmoothPath(List<Offset> points) {
    final path = Path();
    if (points.length < 2) return path;

    path.moveTo(points[0].dx, points[0].dy);

    for (int i = 1; i < points.length; i++) {
      final controlPoint = points[i - 1];
      final endPoint = points[i];
      path.quadraticBezierTo(
        controlPoint.dx,
        controlPoint.dy,
        endPoint.dx,
        endPoint.dy,
      );
    }

    return path;
  }

  void _drawDivider(Canvas canvas, List<Offset> points, Offset? closestPoint,
      Size size, String topLable) {
    if (closestPoint != null) {
      Paint dividerPaint = Paint()
        ..color = Colors.grey
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;

      double dashHeight = 1;
      double dashSpace = 1;
      double startY = topLableH - 3;

      while (startY < size.height) {
        canvas.drawLine(
          Offset(closestPoint.dx, startY),
          Offset(closestPoint.dx, startY + dashHeight),
          dividerPaint,
        );
        startY += dashHeight + dashSpace;
      }

      final center = closestPoint;
      final radius = lineStrokeWidth;
      final glowRadius = radius * 2.5;
      final glowRect = Rect.fromCircle(center: center, radius: glowRadius);
      final glowGradient = RadialGradient(
        colors: [
          _lineColor.withAlpha(100),
          _lineColor.withAlpha(0),
        ],
        stops: [0.0, 1.0],
      );
      final glowPaint = Paint()..shader = glowGradient.createShader(glowRect);
      canvas.drawCircle(center, glowRadius, glowPaint);

      final whiteRadius = radius * 1.3;
      final whitePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, whiteRadius, whitePaint);

      final redPaint = Paint()
        ..color = _lineColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, redPaint);

      // 根据isShowAsset状态决定是否显示实际价格
      final displayText = isShowAsset ? topLable : '******';

      final textPainter = TextPainter(
        text: TextSpan(
          text: displayText,
          style: TextStyle(
              color: labeColor, fontSize: 10, fontWeight: MSXFontWeightXT.regular),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();

      double labelX = closestPoint.dx - textPainter.width / 2;
      double labelY = 0;

      if (labelX < 0) {
        labelX = 0;
      }

      if (labelX + textPainter.width > size.width) {
        labelX = size.width - textPainter.width;
      }

      textPainter.paint(canvas, Offset(labelX, labelY));
    }
  }
}
