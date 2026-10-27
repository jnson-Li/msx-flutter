
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_asset_chart_widget.dart';

class MSXSmallAssetChartWidget extends StatefulWidget {
  final int animationSeconds;
  final Color? renderLineColor;
  final List<MSXChartPoint> list;
  final double lineWidth;
  final Color labTxtColor;
  final double scale;
  final double baseWidth;

  const MSXSmallAssetChartWidget({
    required this.list,
    this.animationSeconds = 1,
    this.renderLineColor,
    this.lineWidth = 2,
    required this.labTxtColor,
    this.scale = 0.7, // 默认缩放比例
    this.baseWidth = 300, // 默认基础宽度
  });

  @override
  State<MSXSmallAssetChartWidget> createState() => MSX_SmallAssetChartWidgetState();
}

class MSX_SmallAssetChartWidgetState extends State<MSXSmallAssetChartWidget> with TickerProviderStateMixin {
  double? dividerPosition = null;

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
  Color _lineColor = const Color(0xFFBCFF2F);

  // 根据缩放比例计算的尺寸
  double get chartHeight => 160 * widget.scale;
  double get chartWidth => widget.baseWidth * widget.scale; // 宽度也缩放
  double get topLableH => 17 * widget.scale;
  double get horizontalPadding => 20 * widget.scale;
  double get lineStrokeWidth => 2.5 * widget.scale;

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
      priceRange = 2;
      minPrice = minPrice - 1;
      maxPrice = maxPrice + 1;
    }

    if (priceRange == 0) {
      priceRange = 2;
      minPrice = minPrice - 1;
      maxPrice = maxPrice + 1;
    }

    final verticalPadding = 10.0 * widget.scale;
    double minDistance = double.infinity;
    for (int i = 0; i < data.length; i++) {
      double x = (i / (data.length - 1)) * size.width;
      double y = (1 - (data[i].price - minPrice) / priceRange) *
          (size.height - verticalPadding * 2) +
          topLableH;
      final p = Offset(x, y);

      initPoints.add(p);
      final xKey = (x * 100000).round();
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
      } else {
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

  @override
  Widget build(BuildContext context) {
    if (currentChatDataPoint.length != oldChatDataPoint.length ||
        currentChatDataPoint.last != oldChatDataPoint.last) {
      handleDataToPath(Size(chartWidth - horizontalPadding * 2, chartHeight), currentChatDataPoint);
      oldChatDataPoint = currentChatDataPoint;
    }

    return Container(
      height: chartHeight,
      width: chartWidth, // 使用缩放后的宽度
      child: Padding(
        padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 0),
        child: AnimatedBuilder(
          animation: animationController,
          builder: (context, child) {
            return CustomPaint(
              size: Size(chartWidth, chartHeight), // 使用缩放后的尺寸
              painter: MSXCurveChartPainter(
                  ctx: context,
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
                  scale: widget.scale,
                  lineStrokeWidth: lineStrokeWidth,
                  topLableH: topLableH,
                  maxAndMinlabeColor: context.cvColors().textFirst),
            );
          },
        ),
      ),
    );
  }
}

const double topLableH = 17;



class MSXCurveChartPainter extends CustomPainter {
  final List<MSXChartPoint> data;
  double? dividerPosition;
  Color dividerColor;
  final double animationValue;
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
  final double scale;
  final double topLableH;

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
        required this.scale,
        required this.topLableH});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    maxAndMinlabeColor = maxAndMinlabeColor ?? labeColor;

    // 只绘制左侧线条和填充效果，不绘制文字和分割线
    _drawLeftSideOptimized(
        canvas, initPoints, smoothPath, Offset(size.width, 0), size, animationValue, true);
  }

  @override
  bool shouldRepaint(MSXCurveChartPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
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
      bool justDisplay) {
    if (closestPoint == null) {
      closestPoint = Offset(size.width, 0);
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
    _drawDotPattern(canvas, fillPath, size, lineColor.withValues(alpha: .1));
    canvas.restore();
  }

  void _drawLeftLine(Canvas canvas, Offset? closestPoint, Size size,
      Path linePath, bool justDisplay) {

    Paint glowPaint3 = Paint()
      ..color = lineColor
      ..strokeWidth = lineStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * scale);
    canvas.drawPath(linePath, glowPaint3);

    Paint corePaint = Paint()
      ..color = lineColor
      ..strokeWidth = lineStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawPath(linePath, corePaint);
  }

  void _drawDotPattern(Canvas canvas, Path fillPath, Size size, Color color) {
    Paint dotPaint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    for (double x = 0; x < size.width; x += 4 * scale) {
      for (double y = 0; y < size.height; y += 4 * scale) {
        double opacity = 0.5 * (size.height - y) / size.height;
        dotPaint.color = color.withValues(alpha: opacity.clamp(0.05, 1.0));
        if (fillPath.contains(Offset(x, y))) {
          canvas.drawCircle(Offset(x, y), 1 * scale, dotPaint);
        }
      }
    }
  }

  static Path generateSmoothPath(List<Offset> points) {
    final path = Path();
    if (points.length < 2) return path;

    path.moveTo(points[0].dx, points[0].dy);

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
}