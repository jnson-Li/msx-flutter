// ignore_for_file: prefer_const_constructors

import 'package:dartx/dartx.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 鲨鱼鳍表的UI数据
class MSXSharkFinIncomeChartUI {
  String coin = ""; // 币种
  bool isUp = true; // 是否为看涨
  double baseApy = 0; //基础收益
  double minApy = 0; //最低年化率
  double maxApy = 0; //最高年化率
  double minPrice = 0; //最低价格
  double maxPrice = 0; //最高价格
  double? clearingPrice; //结算价格
  double duration = 0; //周期
  MSXSharkFinIncomeChartUI({
    required this.coin,
    required this.isUp,
    required this.baseApy,
    required this.minApy,
    required this.maxApy,
    required this.minPrice,
    required this.maxPrice,
    required this.clearingPrice,
    required this.duration,
  });
}

class MSXSharkFinIncomeChartWidget extends ConsumerStatefulWidget {
  final MSXSharkFinIncomeChartUI chartData;
  final String? coinSpotPrice;
  const MSXSharkFinIncomeChartWidget({
    super.key,
    required this.chartData,
    this.coinSpotPrice,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_SharkFinIncomeChartWidgetState();
}

class MSX_SharkFinIncomeChartWidgetState extends ConsumerState<MSXSharkFinIncomeChartWidget> {
  MSXSharkFinIncomeChartUI get _chartData => widget.chartData;
  final double _baseY = 20;
  // 触摸点x
  double _touchX = 50;

  // 点数据
  late List<FlSpot> _line1Spots;
  late List<FlSpot> _line2Spots;
  late List<FlSpot> _line3Spots;
  late List<FlSpot> _line4Spots;

  bool get _isShowLine4 {
    return widget.coinSpotPrice != null;
  }

  Color get _lineColor {
    return widget.chartData.isUp ? context.cvColors().positive : context.cvColors().negative;
  }

  // 根据斜率和已知点，计算并返回直线上的点
  FlSpot _findPointOnLine(FlSpot p1, FlSpot p2, double value, bool isXValue) {
    double slope = (p2.y - p1.y) / (p2.x - p1.x);
    double x, y;

    if (isXValue) {
      x = value;
      y = slope * (x - p1.x) + p1.y;
    } else {
      y = value;
      x = (y - p1.y) / slope + p1.x;
    }

    return FlSpot(x, y);
  }

  double _mathTouchX() {
    final price = widget.coinSpotPrice?.toDouble();
    if (price == null) {
      return 50;
    }

    final p1 = FlSpot(33, _chartData.minPrice);
    final p2 = FlSpot(66, _chartData.maxPrice);
    final p3 = _findPointOnLine(p1, p2, price, false);
    final res = p3.x;
    return res;
  }

  void _initLineSpots() {
    _line1Spots = [
      FlSpot(0, _baseY),
      FlSpot(33, _baseY),
    ];
    final line2 = [
      FlSpot(33, widget.chartData.isUp ? 40 : 80),
      FlSpot(66, widget.chartData.isUp ? 80 : 40),
    ];

    _line2Spots = [
      line2[0],
      line2[1],
    ];

    _line3Spots = [
      FlSpot(66, _baseY),
      FlSpot(100, _baseY),
    ];

    
    FlSpot spot = _findPointOnLine(line2[0], line2[1], _touchX, true);
    if (spot.x <= 33 || spot.x >= 66) {
      spot = FlSpot(spot.x, _baseY);
    }
    _line4Spots = [spot];
  }
  
  // 是否在滑动中
  // ignore: unused_field
  bool _isDraging = false;
  // 是否移动过（滑动或点击）
  bool _isMoved = false;

  @override
  Widget build(BuildContext context) {
    // 非交互更新
    if (_isMoved == false) {
      _touchX = _mathTouchX();
    }
    _initLineSpots();

    return GestureDetector(
      onTapDown: (details) {
        final dx = (details.globalPosition.dx / 375) * 100;
        setState(() {
          _isMoved = true;
          _isDraging = true;
          _touchX = dx;
        });
      },
      onTapUp: (details) {
        Future.delayed(Duration(milliseconds: 200)).then((value) {
          setState(() {
            _isDraging = false;
          });
        });
      },
      onHorizontalDragUpdate: (details) {
        final width = MediaQuery.of(context).size.width;
        final dx = (details.globalPosition.dx / width) * 100;
        setState(() {
          _isMoved = true;
          _isDraging = true;
          _touchX = dx;
        });
      },
      onHorizontalDragEnd: (details) {
        Future.delayed(Duration(milliseconds: 200)).then((value) {
          setState(() {
            _isDraging = false;
          });
        });
      },
      child: Stack(
        children: [
          _chartWidget(),
          Positioned(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _topTitleWidget(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topTitleWidget() {
    if (_isShowLine4 == false) {
      return Container();
    }
    final p1 = FlSpot(33, _chartData.minPrice);
    final p2 = FlSpot(66, _chartData.maxPrice);
    final p3 = _findPointOnLine(p1, p2, _touchX, true);

    var price = widget.coinSpotPrice?.toDouble() ?? 0;
    price = _isMoved ? p3.y : price;
    
    final priceText = price.decimal.formatString(digits: widget.coinSpotPrice?.decimal.scale ?? 2);

    var apy = _chartData.baseApy;
    if (_touchX > 33 && _touchX < 66) {
      final base = (_touchX - 33) / 33 * (_chartData.maxApy - _chartData.minApy);
      apy = widget.chartData.isUp ? base + _chartData.minApy : _chartData.maxApy - base;
    }
    final apyText = apy.decimal.scaleString(digits: 2);
    return Container(
      height: 23,
      padding: const EdgeInsets.fromLTRB(11, 0, 11, 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _lineColor,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        '${context.l10n().finance_coin_price} \$$priceText  |  ${context.l10n().reference_annualization}: $apyText%',
        style: context.h6().copyWith(color: context.cvColors().white),
      ),
    );
  }

  Widget _chartWidget() {
    return Container(
      // color: Colors.red.shade100,
      margin: const EdgeInsets.only(top: 20),
      width: double.infinity,
      child: LineChart(data),
    );
  }

  LineChartData get data => LineChartData(

        lineTouchData: LineTouchData(enabled: false),
        gridData: FlGridData(show: false),
        titlesData: titlesData,
        borderData: FlBorderData(
          border: const Border(
            bottom: BorderSide(width: 1, color: Colors.black12),
          ),
        ),
        minX: 0,
        maxX: 100,
        minY: 0,
        maxY: 100,
        lineBarsData: [
          _lineChartBarData(_line1Spots),
          _lineChartBarData(_line2Spots, isShowBelow: true),
          _lineChartBarData(_line3Spots),
          if (_isShowLine4) _lineChartBarData(_line4Spots),
        ],
        extraLinesData: ExtraLinesData(
          extraLinesOnTop: false,
          horizontalLines: [
            HorizontalLine(
              y: 80,
              strokeWidth: 1,
              color: context.cvColors().bgStrokeTertiaryLine,
              dashArray: [6, 3],
            ),
            HorizontalLine(
              y: 47,
              strokeWidth: 1,
              color: context.cvColors().bgStrokeTertiaryLine,
              dashArray: [6, 3],
            ),
          ],
          verticalLines: [
            if (_isShowLine4)
              VerticalLine(
                x: _touchX,
                strokeWidth: 1,
                color: _lineColor,
              ),
          ],
        ),
      );

  LineChartBarData _lineChartBarData(List<FlSpot>? spots, {bool isShowBelow = false}) => LineChartBarData(
        isCurved: true,
        curveSmoothness: 0,
        color: _lineColor,
        barWidth: 1,
        isStrokeCapRound: true,
        dotData: FlDotData(
          show: true,
          getDotPainter: (p0, p1, p2, p3) {
            double radius = 0;
            double strokeWidth = 0;
            // 实心圆
            if (p0 == _line1Spots[1] || p0 == _line3Spots[0] || p0 == _line4Spots[0]) {
              radius = 0;
              strokeWidth = 4;
            }
            // 空心圆
            if (p0 == _line2Spots[0] || p0 == _line2Spots[1]) {
              radius = 2;
              strokeWidth = 2;
            }

            return FlDotCirclePainter(
              radius: radius,
              color: Colors.white,
              strokeWidth: strokeWidth,
              strokeColor: _lineColor,
            );
          },
        ),
        spots: spots ?? [],
        belowBarData: BarAreaData(
          show: isShowBelow,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _lineColor.withOpacity(0.3),
              _lineColor.withOpacity(0),
            ],
          ),
        ),
      );

  FlTitlesData get titlesData => FlTitlesData(
        bottomTitles: AxisTitles(
          // axisNameWidget: Container(color: Colors.red.shade100, child: Text("市价")),
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            interval: 1,
            getTitlesWidget: bottomTitleWidgets,
          ),
        ),
        rightTitles: AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          // axisNameWidget: Container(color: Colors.red.shade100, child: Text("参考年化")),
          sideTitles: SideTitles(
            getTitlesWidget: leftTitleWidgets,
            showTitles: true,
            interval: 1,
            reservedSize: 40,
          ),
        ),
      );

  Widget leftTitleWidgets(double value, TitleMeta meta) {
    final style = TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 10,
      color: context.cvColors().textDisable,
    );
    String text = "";
    if (value.decimal == meta.max.decimal) {
      text = context.l10n().reference_annualization;
    } else if (value == 20) {
      text = "${_chartData.baseApy.decimal.scaleString(digits: 2)}%";
    } else if (value == 40) {
      text = "${_chartData.minApy.decimal.scaleString(digits: 2)}%";
    } else if (value == 83) {
      text = "${_chartData.maxApy.decimal.scaleString(digits: 2)}%";
    }

    return text.isNullOrEmpty ? Container() : Text(text, style: style, textAlign: TextAlign.center);
  }

  Widget bottomTitleWidgets(double value, TitleMeta meta) {
    final style = TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 10,
      color: context.cvColors().textDisable,
    );
    Widget text = const Text('');
    if (value == 33) {
      text = Text('\$${_chartData.minPrice.toDecimalString()}', style: style);
    } else if (value == 66) {
      text = Text('\$${_chartData.maxPrice.toDecimalString()}', style: style);
    } else if (value == meta.max) {
      text = Padding(
        padding: const EdgeInsets.only(right: 0),
        child: Container(color: Colors.transparent, child: Text(context.l10n().finance_coin_price, style: style)),
      );
    }

    return SideTitleWidget(
      axisSide: meta.axisSide,
      space: 5,
      fitInside: SideTitleFitInsideData.fromTitleMeta(meta, distanceFromEdge: -16),
      child: text,
    );
  }
}
