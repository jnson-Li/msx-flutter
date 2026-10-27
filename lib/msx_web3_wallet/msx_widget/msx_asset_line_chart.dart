import 'package:fl_chart/fl_chart.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_web3_wallet/msx_util/msx_date_time_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';

class MSXAssetLineChart extends StatefulWidget {
  final List<FlSpot> spots;
  final Color lineColor;
  final Color tooltipColor;
  final double lineWidth;
  final bool showTooltip;
  final bool isDashed;
  final double? minY;
  final double? maxY;
  final Duration? animationDuration;
  final Color? textColor;
  final int type;
  final String lang;

  const MSXAssetLineChart({
    Key? key,
    required this.spots,
    this.lineColor = const Color(0xFF14AE69),
    this.tooltipColor = Colors.blueGrey,
    this.lineWidth = 3,
    this.showTooltip = true,
    this.isDashed = false,
    this.minY,
    this.maxY,
    this.animationDuration,
    this.textColor,
    required this.type,
    required this.lang,
  }) : super(key: key);

  @override
  MSX_AssetLineChartState createState() => MSX_AssetLineChartState();
}

class MSX_AssetLineChartState extends State<MSXAssetLineChart> {
  double? _touchedX;
  bool _isLongPressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (details) {
        final box = context.findRenderObject() as RenderBox;
        final localOffset = box.globalToLocal(details.globalPosition);
        final chartWidth = box.size.width;
        final xRatio = localOffset.dx / chartWidth;

        // 计算最近的点的x值
        final nearestX = _findNearestSpotX(
            widget.spots.first.x + xRatio * (widget.spots.last.x - widget.spots.first.x)
        );

        setState(() {
          _touchedX = nearestX;
          _isLongPressed = true;
        });
      },
      onLongPressEnd: (_) {
        setState(() {
          _isLongPressed = false;
        });
      },
      onLongPressMoveUpdate: (details) {
        final box = context.findRenderObject() as RenderBox;
        final localOffset = box.globalToLocal(details.globalPosition);
        final chartWidth = box.size.width;
        final xRatio = localOffset.dx / chartWidth;

        // 计算最近的点的x值
        final nearestX = _findNearestSpotX(
            widget.spots.first.x + xRatio * (widget.spots.last.x - widget.spots.first.x)
        );

        setState(() {
          _touchedX = nearestX;
        });
      },
      child: Container(
        height: 200,
        padding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            LineChart(
              widget.spots.isEmpty ? _emptyChartData() : mainData(),
              duration: widget.animationDuration ?? const Duration(milliseconds: 300),
            ),
            if (_isLongPressed && _touchedX != null)
              _buildTouchIndicator(),
            if (!_isLongPressed)
              _buildEdgeLabels(),
          ],
        ),
      ),
    );
  }


  LineChartData _emptyChartData() {

    final midY = (widget.minY ?? 0) + ((widget.maxY ?? 1) - (widget.minY ?? 0)) / 2;

    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: 1,
      minY: widget.minY ?? 0,
      maxY: widget.maxY ?? 1,
      lineBarsData: [
        LineChartBarData(
          spots: [
            FlSpot(0, midY),
            FlSpot(1, midY),
          ],
          isCurved: false,
          color: widget.lineColor.withOpacity(0.3),
          barWidth: widget.lineWidth,
          isStrokeCapRound: true,
          dashArray: widget.isDashed ? [4, 3] : null,
          belowBarData: BarAreaData(show: false),
          dotData: const FlDotData(show: false),
        ),
      ],
      lineTouchData: const LineTouchData(enabled: false),
    );
  }


  double _calculateStopPosition(double xValue) {
    if (widget.spots.isEmpty) return 1;
    final totalRange = widget.spots.last.x - widget.spots.first.x;
    final position = (xValue - widget.spots.first.x) / totalRange;
    return position.clamp(0, 1);
  }


  double _findNearestSpotX(double x) {
    if (widget.spots.isEmpty) return x;
    int low = 0;
    int high = widget.spots.length - 1;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (widget.spots[mid].x < x) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }

    if (low > 0 && (x - widget.spots[low-1].x).abs() < (x - widget.spots[low].x).abs()) {
      return widget.spots[low-1].x;
    }
    return widget.spots[low].x;
  }

  Widget _buildEdgeLabels() {
    // if (widget.spots.isEmpty || _isAllZero) return Container(); // 全零时不显示标签
    if (widget.spots.isEmpty) return Container();
    return CustomPaint(
      painter: MSX_EdgeLabelsPainter(
        firstSpot: widget.spots.first,
        lastSpot: widget.spots.last,
        minX: widget.spots.first.x,
        maxX: widget.spots.last.x,
        minY: widget.minY ?? _calculateMinY(),
        maxY: widget.maxY ?? _calculateMaxY(),
        textColor: widget.textColor ?? const Color(0xff1d1d),
        lineColor: widget.lineColor,
        spots: widget.spots,
        context: context,
        type: widget.type
      ),
      child: Container(),
    );
  }

  Widget _buildTouchIndicator() {
    if (_touchedX == null) return Container();
    // 直接根据_touchedX找到对应的点
    final spot = widget.spots.firstWhere(
          (s) => s.x == _touchedX,
      orElse: () => widget.spots[_findNearestSpotIndex(_touchedX!)],
    );

    return CustomPaint(
      painter: MSX_TouchIndicatorPainter(
        x: spot.x,
        minX: widget.spots.first.x,
        maxX: widget.spots.last.x,
        y: spot.y,
        minY: widget.minY ?? _calculateMinY(),
        maxY: widget.maxY ?? _calculateMaxY(),
        spots: widget.spots,
        textColor: widget.textColor ?? const Color(0xff1d1d),
        type: widget.type
      ),
      child: Container(),
    );
  }

  int _findNearestSpotIndex(double x) {
    if (widget.spots.isEmpty) return -1;

    int nearestIndex = 0;
    double minDistance = (widget.spots[0].x - x).abs();

    for (int i = 1; i < widget.spots.length; i++) {
      final distance = (widget.spots[i].x - x).abs();
      if (distance < minDistance) {
        minDistance = distance;
        nearestIndex = i;
      }
    }
    return nearestIndex;
  }



  // 判断是否全零
  bool get _isAllZero => widget.spots.isNotEmpty &&
      widget.spots.every((spot) => spot.y == 0);

  LineChartData mainData() {
    final lineBarsData = [
      LineChartBarData(
        spots: widget.spots,
        isCurved: false,
        color: widget.lineColor.withOpacity(0.3),
        barWidth: widget.lineWidth,
        isStrokeCapRound: true,
        dashArray: widget.isDashed ? [4, 3] : null,
        belowBarData: BarAreaData(show: false),
        dotData: const FlDotData(show: false),
      ),
      LineChartBarData(
        spots: widget.spots,
        isCurved: false,
        barWidth: 2,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: false),
        gradient: LinearGradient(
          colors: [widget.lineColor, Colors.transparent],
          stops: [ _isLongPressed ? _calculateStopPosition(_touchedX ?? widget.spots.last.x) : 1,
            _isLongPressed ? _calculateStopPosition(_touchedX ?? widget.spots.last.x) : 1],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
    ];

    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      minX: widget.spots.isNotEmpty ? widget.spots.first.x : 0,
      maxX: widget.spots.isNotEmpty ? widget.spots.last.x : 0,
      minY: widget.minY ?? (widget.spots.isNotEmpty ? _calculateMinY() : 0),
      maxY: widget.maxY ?? (widget.spots.isNotEmpty ? _calculateMaxY() : 0),
      lineBarsData: lineBarsData,
      lineTouchData: const LineTouchData(enabled: false),
    );
  }

  double _calculateMinY() {
    // final minValue = widget.spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    // return minValue * 0.95;
    if (widget.spots.isEmpty) return 0;
    return _isAllZero ? -1 : widget.minY ??
        widget.spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) * 0.95;
  }

  double _calculateMaxY() {
    // final maxValue = widget.spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    // return maxValue * 1.05;
    if (widget.spots.isEmpty) return 1;
    return _isAllZero ? 1 : widget.maxY ??
        widget.spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) * 1.05;
  }
}

class MSX_EdgeLabelsPainter extends CustomPainter {
  final FlSpot firstSpot;
  final FlSpot lastSpot;
  final double minX;
  final double maxX;
  final double minY;
  final double maxY;
  final Color textColor;
  final Color lineColor;
  final List<FlSpot> spots;
  final BuildContext context;
  final int type;

  MSX_EdgeLabelsPainter({
    required this.firstSpot,
    required this.lastSpot,
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
    required this.textColor,
    required this.lineColor,
    required this.spots,
    required this.context,
    required this.type
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (spots.length < 2) return; // 至少需要两个点才能判断趋势

    // 绘制第一个点标签
    _drawLabel(
      canvas,
      size,
      spots.first,
      compareSpot: spots[1], // 用第二个点判断趋势
      isFirst: true,
    );

    // 绘制最后一个点标签
    _drawLabel(
      canvas,
      size,
      spots.last,
      compareSpot: spots[spots.length - 2], // 用倒数第二个点判断趋势
      isFirst: false,
    );
  }

  void _drawLabel(Canvas canvas, Size size, FlSpot spot,
      {required FlSpot compareSpot, required bool isFirst}) {

    final xRatio = (spot.x - minX) / (maxX - minX);
    final yRatio = 1 - (spot.y - minY) / (maxY - minY);

    final xPos = size.width * xRatio;
    final yPos = size.height * yRatio;


    final bool shouldPlaceBelow = spot.y < compareSpot.y;
    final double baseOffset = shouldPlaceBelow ? 20 : -20; // 基础偏移量


    final textPainter = TextPainter(
      text: TextSpan(
        text: "${MSXDateTimeUtils.formatTimestamp(timestamp: spot.x.toInt(), type: type)}\n\$${MSXNumberUtils.commonFormatNumber(input: spot.y.toStringAsFixed(2),decimalDigits: 2)}",
        style: TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: MSXFontWeightXT.w400
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    // 计算最终位置（确保不超出边界）
    double textX, textY;

    // X轴定位
    if (isFirst) {
      textX = xPos ; // 第一个点向右偏移
      if (textX + textPainter.width > size.width) {
        textX = xPos - textPainter.width;
      }
    } else {
      textX = xPos - textPainter.width - 10; // 最后一个点向左偏移
      if (textX < 0) {
        textX = xPos + 10;
      }
    }


    textY = yPos + baseOffset;


    final textHeight = textPainter.height;
    if (textY < textHeight) {
      textY = textHeight + 4;
    } else if (textY > size.height - textHeight / 2) { // 防止底部超出
      textY = size.height - textHeight / 2 - 4;
    }

    // 绘制文字
    textPainter.paint(canvas, Offset(textX, textY - textHeight / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class MSX_TouchIndicatorPainter extends CustomPainter {
  final double x;
  final double minX;
  final double maxX;
  final double y;
  final double minY;
  final double maxY;
  final List<FlSpot> spots;
  final Color textColor;
  final int type;

  MSX_TouchIndicatorPainter({
    required this.x,
    required this.minX,
    required this.maxX,
    required this.y,
    required this.minY,
    required this.maxY,
    required this.spots,
    required this.textColor,
    required this.type
  });

  @override
  void paint(Canvas canvas, Size size) {
    final xRatio = (x - minX) / (maxX - minX);
    final yRatio = 1 - (y - minY) / (maxY - minY);

    final xPos = size.width * xRatio;
    final yPos = size.height * yRatio;


    final linePaint = Paint()
      ..color = const Color(0xFF14AE69)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;


    final dashEndY = 30; // 留出顶部坐标空间
    final dashStartY = size.height; // 从最底部绘制

    // 虚线绘制
    double startY = dashStartY;
    while (startY > dashEndY) {
      if (startY > yPos + 4 || startY < yPos - 4) {
        canvas.drawLine(
          Offset(xPos, startY),
          Offset(xPos, startY - 4), // 虚线片段长度
          linePaint,
        );
      }
      startY -= 8; // 虚线间隔
    }

    // 再绘制顶部坐标标签
    final textPainter = TextPainter(
      text: TextSpan(
        text: "${MSXDateTimeUtils.formatTimestamp(timestamp: x.toInt(), type: type)}\n\$${MSXNumberUtils.commonFormatNumber(input: y.toStringAsFixed(2), decimalDigits: 2)}",
        style: TextStyle(
          color: textColor,
          fontSize: 14,
          fontWeight: MSXFontWeightXT.w400,
        ),
      ),
      textDirection: TextDirection.ltr,
    );


    textPainter.layout();

    // 固定在顶部中央
    final textX = (xPos - textPainter.width/2).clamp(8, size.width - textPainter.width - 8);
    final textY = 8; // 顶部固定位置

    // 直接绘制文字
    textPainter.paint(canvas, Offset(textX.toDouble(), textY.toDouble()));

    // 最后绘制圆点
    canvas.drawCircle(Offset(xPos, yPos), 4,
        Paint()..color = const Color(0xFF14AE69));

  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}