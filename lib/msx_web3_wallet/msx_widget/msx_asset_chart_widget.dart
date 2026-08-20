import 'package:path/path.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXAssetChartWidget extends StatefulWidget {

  final int animationSeconds;
  final Color? renderLineColor;
  final List<MSXChartPoint> list;
  final double lineWidth ;
  final Color labTxtColor;


  const MSXAssetChartWidget({
    required this.list,
    this.animationSeconds = 1,
    this.renderLineColor,
    this.lineWidth = 2,
    required this.labTxtColor,
  });

  @override
  State<MSXAssetChartWidget> createState() => MSX_AssetChartWidgetState();
}

class MSX_AssetChartWidgetState extends State<MSXAssetChartWidget>  with TickerProviderStateMixin{

  double? dividerPosition = null; // 分割线位置 (0.0 - 1.0)

  var isScrollChart = false;

  late AnimationController animationController;
  late Path smoothPath;
  late Offset? closestPoint;
  List<Offset> initPoints = [];
  Map<int, int> x2Index = {};
  double tolerance = 2;
  Offset? minPriceClosestPoint;
  Offset? maxPriceClosestPoint;
  int closestIndex = 0;
  int minPriceIndex = 0;
  int maxPriceIndex = 0;
  String minPriceLable = '';
  String maxPriceLable = '';

  List<MSXChartPoint> currentChatDataPoint = [];
  List<MSXChartPoint> oldChatDataPoint = [];
  Color _lineColor = Color(0xFFBCFF2F);

  @override
  void initState() {
    super.initState();

    currentChatDataPoint = widget.list;
    _lineColor = widget.renderLineColor ?? _lineColor;

    animationController = AnimationController(
        vsync: this, duration: Duration(seconds: widget.animationSeconds));
    animationController.forward();
  }

  void handleDataToPath(Size size, List<MSXChartPoint> data) {
    x2Index.clear();
    initPoints.clear();
    tolerance = (size.width / data.length) * 0.6;
    double minPrice = double.infinity;
    double maxPrice = -double.infinity;
    for (final e in data) {
      final price = e.price;
      if (price < minPrice) minPrice = price;
      if (price > maxPrice) maxPrice = price;
    }
    double priceRange = maxPrice - minPrice;

    bool allSamePrice = priceRange == 0;
    if (allSamePrice) {
      priceRange = 2; // 默认范围
      minPrice = minPrice - 1;
      maxPrice = maxPrice + 1;
    }

    if (priceRange == 0) {
      priceRange = 2; // 默认范围
      minPrice = minPrice - 1;
      maxPrice = maxPrice + 1;
    }

    // final tmpDividerPosition =
    //     dividerPosition == null ? 0.999999 : dividerPosition!;
    // double dividerX = size.width * tmpDividerPosition;
    final verticalPadding = 10.0;
    double minDistance = double.infinity;
    for (int i = 0; i < data.length; i++) {
      double x = (i / (data.length - 1)) * size.width;
      double y = (1 - (data[i].price - minPrice) / priceRange) *
          (size.height - verticalPadding * 2) +
          topLableH;
      final p = Offset(x, y);

      initPoints.add(p);
      final xKey = (x * 100000).round(); // 保留4位小数精度后转 int
      x2Index[xKey] = i;

      if (allSamePrice) {
        if (i == 0) {
          minPriceIndex = i;
          minPriceClosestPoint = p;
        }
        if (i == data.length - 1) {
          maxPriceIndex = i;
          maxPriceClosestPoint = p;
        }
      }else{
        if (data[i].price == minPrice) {
          minPriceIndex = i;
          minPriceClosestPoint = p;
        }
        if (data[i].price == maxPrice) {
          maxPriceIndex = i;
          maxPriceClosestPoint = p;
        }
      }
    }
    smoothPath = MSXCurveChartPainter.generateSmoothPath(initPoints);
  }

  void handleDataToSmallPath(Size size, List<MSXChartPoint> data) {
    x2Index.clear();
    initPoints.clear();
    tolerance = (size.width / data.length) * 0.06;
    double minPrice = double.infinity;
    double maxPrice = -double.infinity;
    for (final e in data) {
      final price = e.price;
      if (price < minPrice) minPrice = price;
      if (price > maxPrice) maxPrice = price;
    }
    double priceRange = maxPrice - minPrice;

    // final tmpDividerPosition =
    //     dividerPosition == null ? 0.999999 : dividerPosition!;
    // double dividerX = size.width * tmpDividerPosition;
    final verticalPadding = 0.0;
    double minDistance = double.infinity;
    for (int i = 0; i < data.length; i++) {
      double x = (i / (data.length - 1)) * size.width;
      double y = (1 - (data[i].price - minPrice) / priceRange) *
          (size.height - verticalPadding * 2);
      final p = Offset(x, y);

      initPoints.add(p);
      final xKey = (x * 100000).round(); // 保留4位小数精度后转 int
      x2Index[xKey] = i;

      if (data[i].price == minPrice) {
        minPriceIndex = i;
        minPriceClosestPoint = p;
      }
      if (data[i].price == maxPrice) {
        maxPriceIndex = i;
        maxPriceClosestPoint = p;
      }
    }
    smoothPath = MSXCurveChartPainter.generateSmoothPath(initPoints);
  }

  @override
  Widget build(BuildContext context) {

    if (currentChatDataPoint.length !=
        oldChatDataPoint.length ||
        currentChatDataPoint.last !=
            oldChatDataPoint.last) {
      double screenWidth = MediaQuery.of(context).size.width;
      handleDataToPath(
          Size(screenWidth - 40, 160), (currentChatDataPoint));
      oldChatDataPoint = currentChatDataPoint;
    }


    return Container(
      height: 160,
      width: double.infinity,
      child: GestureDetector(
          onTapDown: (details) {
            RenderBox renderBox = context.findRenderObject() as RenderBox;
            double width = renderBox.size.width;
            double newPosition = (details.localPosition.dx / width).clamp(0.0, 1.0);
            setState(() {
              dividerPosition = newPosition;
            });
            isScrollChart = true;
          },
          onTapUp: (details) {
            RenderBox renderBox = context.findRenderObject() as RenderBox;
            double width = renderBox.size.width;
            double newPosition = (details.localPosition.dx / width).clamp(0.0, 1.0);
            setState(() {
              dividerPosition = newPosition;
            });
          },
          onPanStart: (details) {
            RenderBox renderBox =
            context.findRenderObject() as RenderBox;
            double width = renderBox.size.width;
            double tolerance = 20.0; // 20像素的容差
            double newPosition = (details.localPosition.dx / width)
                .clamp(0.0, 0.999999);
            if (details.localPosition.dx >= width - tolerance) {
              newPosition = 1;
            }

            setState(() {
              dividerPosition =
                  newPosition.clamp(0.0000001, 0.9999999999);
            });
            isScrollChart = true;
          },
          onPanUpdate: (details) {
            RenderBox renderBox =
            context.findRenderObject() as RenderBox;
            double width = renderBox.size.width;
            double newPosition = (details.localPosition.dx / width)
                .clamp(0.0, 0.999999);

            setState(() {
              dividerPosition =
                  newPosition.clamp(0.0000001, 0.9999999999);
            });
          },
          onPanEnd: (details) {
            setState(() {
              dividerPosition = null;
            });
            isScrollChart = false;
          },
          onPanCancel: () {},
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: AnimatedBuilder(
              animation: animationController,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(double.infinity, 180),
                  painter: MSXCurveChartPainter(
                      ctx:context,
                      currentChatDataPoint,
                      dividerPosition,
                      Colors.white,
                      animationController.value,
                      smoothPath,
                      initPoints,
                      x2Index,
                      tolerance,
                      minPriceClosestPoint,
                      maxPriceClosestPoint,
                      minPriceIndex,
                      maxPriceIndex,
                      widget.labTxtColor,
                      maxAndMinlabeColor:
                      context.cvColors().textFirst),
                );
              },
            ),
          )),
    );
  }

}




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
  double lineStrokeWidth;
  Color lineColor;
  BuildContext ctx;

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
      {this.maxAndMinlabeColor,
      this.lineStrokeWidth = 2,
        this.lineColor = const Color(0xFFBCFF2F),
       required this.ctx,
      });

  String topLable = '';

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;



    maxAndMinlabeColor = maxAndMinlabeColor ?? labeColor;

    lineStrokeWidth = 2.5;

    final tmpDividerPosition =
    dividerPosition == null ? 0.999999 : dividerPosition!;
    double dividerX = size.width * tmpDividerPosition;

    closestPoint = _findReadClosestPointOnPath(initPoints, dividerX, 10);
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


    if (!justDisplay) {
      _drawRightSide(canvas, initPoints, closestPoint, size);
    }

    if (!justDisplay) {
      _drawDivider(canvas, initPoints, closestPoint, size, topLable);
    }
  }

  @override
  bool shouldRepaint(MSXCurveChartPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.dividerPosition != dividerPosition ||
        oldDelegate.smoothPath != smoothPath;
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
    canvas.clipRect(Rect.fromLTWH(0, 0, closestPoint.dx, size.height));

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

    Path fillPath = _createRectangleBasedFillPath(
        animatedPath, points, lastAnimatedPoint, size);
    Paint gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: .0),
          lineColor.withValues(alpha: .0),
          lineColor.withValues(alpha: .0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, gradientPaint);
    //线条下面绘制的点
    _drawDotPattern(canvas, fillPath, size, lineColor.withValues(alpha: .1));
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

    Paint gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: .0),
          lineColor.withValues(alpha: .0),
          lineColor.withValues(alpha: .0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, gradientPaint);
    //线条下面绘制的点
    _drawDotPattern(canvas, fillPath, size, lineColor.withValues(alpha: .5));
    canvas.restore();
  }



  void _drawLeftLine(Canvas canvas, Offset? closestPoint, Size size,
      Path linePath, bool justDisplay) {

    Paint glowPaint3 = Paint()
      ..color = lineColor
      ..strokeWidth = lineStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
    //阴影
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(linePath, glowPaint3);

    Paint corePaint = Paint()
      ..color = lineColor
      ..strokeWidth = lineStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawPath(linePath, corePaint);
  }



  void _drawMinAndMaxPotin(
      Canvas canvas, Offset? closestPoint, Size size, bool justDisplay) {
    if (justDisplay && maxPriceClosestPoint != null) {
      double appearProgress = maxPriceIndex / (data.length - 1);
      if (animationValue >= appearProgress) {
        final item = data[maxPriceIndex];
        final textPainter = TextPainter(
          text: TextSpan(
            text: '${item.priceStr}',
            style: TextStyle(
                color: maxAndMinlabeColor,
                fontSize: 10,
                fontWeight: MSXFontWeightXT.w700),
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
        final textPainter = TextPainter(
          text: TextSpan(
            text: '${item.fiat} ${item.priceStr}',
            style: TextStyle(
                color: maxAndMinlabeColor,
                fontSize: 10,
                fontWeight: MSXFontWeightXT.w700),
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
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    // 在填充区域内绘制点状图案
    for (double x = 0; x < size.width; x += 4) {
      for (double y = 0; y < size.height; y += 4) {
        double opacity = 0.5 * (size.height - y) / size.height;
        dotPaint.color = color.withValues(alpha: opacity.clamp(0.05, 1.0));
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
        ..color = ctx.cvColors().borderStrong
        // ..color = Colors.grey[400]!
        // ..color = const Color(0xFF2A2B2E)
        ..strokeWidth = lineStrokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt;

      if (points.isNotEmpty) {
        final smoothPath = generateSmoothPath(points);
        canvas.drawPath(smoothPath, linePaint);
        Path fillPath = Path.from(smoothPath);
        if (points.isNotEmpty) {
          fillPath.lineTo(points.last.dx, size.height);
          fillPath.lineTo(points.first.dx, size.height);
          fillPath.close();
        }
        //线条下面的 绘制点状图案
        _drawDotPattern(canvas, fillPath, size, Color(0xFFBCFF2F).withValues(alpha: 0.1));
      }

      canvas.restore();
    }
  }

  Offset? _findReadClosestPointOnPath(
      List<Offset> initPoints, double targetX, double tolerance) {

    if (initPoints.isEmpty) return null;

    Offset? closest;
    double minDx = double.infinity;

    for (final pos in initPoints) {
      double dx = (pos.dx - targetX).abs();
      if (dx < minDx) {  // 总是记录最近的点，即使超出 tolerance
        minDx = dx;
        closest = pos;
      }
    }


    return closest;
  }




  static Path generateSmoothPath(List<Offset> points) {
    final path = Path();
    if (points.length < 2) return path;

    path.moveTo(points[0].dx, points[0].dy);

    // 如果所有 y 值相同，直接连接成直线
    bool allSameY = points.every((p) => p.dy == points.first.dy);
    if (allSameY) {
      path.lineTo(points.last.dx, points.last.dy);
      return path;
    }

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
        ..color = ctx.cvColors().textSecond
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
          lineColor.withAlpha(100),
          lineColor.withAlpha(0),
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
        ..color = lineColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, redPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: topLable,
          style: TextStyle(
              color: maxAndMinlabeColor,fontSize: 10,
              fontWeight: MSXFontWeightXT.w700),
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