import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class MSXSolPriceChart extends StatelessWidget {
  final double price;
  final double changePercent;
  final List<double> priceData;

  const MSXSolPriceChart({
    Key? key,
    this.price = 60826.15,
    this.changePercent = 2.69,
    this.priceData = const [
      100,
      95,
      110,
      105,
      120,
      115,
      130,
      125,
      140,
      145,
      150
    ],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[300]!, width: 2),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题和涨幅
          Row(
            children: [
              const Text(
                'Sol',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '+${changePercent.toStringAsFixed(2)}%',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF00C896),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 价格
          Text(
            price.toStringAsFixed(2).replaceAllMapped(
                RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                (Match m) => '${m[1]},'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          // 图表
          Expanded(
            child: CustomPaint(
              painter: MSXChartPainter(priceData),
              size: const Size(double.infinity, double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}

class MSXChartPainter extends CustomPainter {
  final List<double> data;

  MSXChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || data.length < 2) return;

    final linePaint = Paint()
      ..color = const Color(0xFF00C896)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF00C896).withOpacity(0.3),
          const Color(0xFF00C896).withOpacity(0.1),
          const Color(0xFF00C896).withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // 计算归一化坐标
    final points = <Offset>[];
    final minValue = data.reduce((a, b) => a < b ? a : b);
    final maxValue = data.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final isFlat = range == 0;

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final y = isFlat
          ? size.height / 2
          : size.height -
              ((data[i] - minValue) / range * size.height * 0.8) -
              size.height * 0.1;
      points.add(Offset(x, y));
    }

    // 曲线路径
    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final current = points[i];
      final controlX = prev.dx + (current.dx - prev.dx) / 2;
      path.quadraticBezierTo(controlX, prev.dy, current.dx, current.dy);
    }

    // 渐变填充路径
    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(fillPath, gradientPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant MSXChartPainter oldDelegate) {
    return !listEquals(oldDelegate.data, data);
  }
}

// 使用示例
class MSXMyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: MSXSolPriceChart(
            price: 60826.15,
            changePercent: 2.69,
            priceData: [
              100,
              95,
              110,
              105,
              120,
              115,
              130,
              125,
              140,
              135,
              150,
              155,
              160
            ],
          ),
        ),
      ),
    );
  }
}
