/// 美股总览顶部三块的本地数据。接口接入前只给页面展示，不代表真实行情。
class MSXQuotaIndexMock {
  const MSXQuotaIndexMock({
    required this.price,
    required this.changePercent,
    required this.spark,
  });

  /// 指数点位，已经带千分位。
  final String price;

  /// 涨跌幅，单位是百分点。负数表示下跌。
  final double changePercent;

  /// 迷你走势，从左到右。
  final List<double> spark;
}

class MSXQuotaHoldingMock {
  const MSXQuotaHoldingMock({
    required this.name,
    required this.changePercent,
    required this.spark,
  });

  final String name;
  final double changePercent;
  final List<double> spark;
}

enum MSXQuotaMacroKind { retail, cpi, nonfarm, pce }

class MSXQuotaMacroMock {
  const MSXQuotaMacroMock({
    required this.kind,
    required this.leftTicks,
    required this.rightTicks,
    required this.years,
    required this.leftSeries,
    required this.rightSeries,
  });

  final MSXQuotaMacroKind kind;

  /// 左轴刻度，从上到下。
  final List<String> leftTicks;

  /// 右轴刻度，从上到下，和左轴一一对应。
  final List<String> rightTicks;

  final List<String> years;

  /// 左轴序列，和右轴序列等长。
  final List<double> leftSeries;
  final List<double> rightSeries;
}

/// 把百分点格式化成带符号的百分比。0 显示 0.00%。
String msxQuotaSignedPercent(double percent) {
  final text = percent.abs().toStringAsFixed(2);
  if (percent > 0) {
    return '+$text%';
  }
  if (percent < 0) {
    return '-$text%';
  }
  return '0.00%';
}

const List<MSXQuotaIndexMock> msxQuotaIndexMocks = [
  MSXQuotaIndexMock(
    price: '51,966.03',
    changePercent: -0.07,
    spark: [8, 7.2, 7.6, 6.4, 6.8, 5.2, 4.4, 4.8, 3.6, 2.4, 2.8, 1.6],
  ),
  MSXQuotaIndexMock(
    price: '26,430.89',
    changePercent: 1.11,
    spark: [2, 2.6, 2.2, 3.4, 4.2, 3.6, 4.8, 5.4, 4.6, 5.8, 6.6, 7.4],
  ),
  MSXQuotaIndexMock(
    price: '7,690.73',
    changePercent: 0.41,
    spark: [3, 3.8, 3.2, 4.4, 5.2, 4.6, 5.6, 6.2, 5.4, 6.4, 7.2, 6.8],
  ),
];

const List<MSXQuotaHoldingMock> msxQuotaHoldingMocks = [
  MSXQuotaHoldingMock(
    name: 'Buffett Holdings',
    changePercent: -2.43,
    spark: [8, 7.4, 6.2, 6.8, 5.2, 4.4, 5.6, 4.8, 3.6, 4.2, 2.8, 2.2],
  ),
  MSXQuotaHoldingMock(
    name: 'Buffett Holdings',
    changePercent: -2.43,
    spark: [8, 7.4, 6.2, 6.8, 5.2, 4.4, 5.6, 4.8, 3.6, 4.2, 2.8, 2.2],
  ),
];

const List<MSXQuotaMacroMock> msxQuotaMacroMocks = [
  MSXQuotaMacroMock(
    kind: MSXQuotaMacroKind.retail,
    leftTicks: ['\$7000', '\$6000', '\$5000', '\$4000', '\$3000'],
    rightTicks: ['30%', '20%', '10%', '0%', '-10%'],
    years: ['2016', '2021', '2026'],
    leftSeries: [
      3200,
      3800,
      4300,
      4700,
      5200,
      6100,
      5400,
      5200,
      5600,
      6000,
      6800
    ],
    rightSeries: [-6, -2, 2, 6, 10, 18, 4, 2, 8, 14, 26],
  ),
  MSXQuotaMacroMock(
    kind: MSXQuotaMacroKind.cpi,
    leftTicks: ['8%', '6%', '4%', '2%', '0%'],
    rightTicks: ['1.2%', '0.8%', '0.4%', '0%', '-0.4%'],
    years: ['2016', '2021', '2026'],
    leftSeries: [1.4, 1.8, 2.1, 1.6, 4.2, 7.6, 6.4, 4.1, 3.2, 2.8, 2.6],
    rightSeries: [0.1, 0.2, 0.3, -0.1, 0.6, 1.1, 0.4, 0.2, 0.3, 0.1, 0.2],
  ),
  MSXQuotaMacroMock(
    kind: MSXQuotaMacroKind.nonfarm,
    leftTicks: ['600', '450', '300', '150', '0'],
    rightTicks: ['4%', '2%', '0%', '-2%', '-4%'],
    years: ['2016', '2021', '2026'],
    leftSeries: [180, 220, 160, 90, 420, 560, 310, 240, 180, 210, 160],
    rightSeries: [1.2, 1.6, 0.4, -1.2, 2.4, 3.6, 1.1, 0.2, -0.4, 0.6, -0.2],
  ),
  MSXQuotaMacroMock(
    kind: MSXQuotaMacroKind.pce,
    leftTicks: ['6%', '4.5%', '3%', '1.5%', '0%'],
    rightTicks: ['0.8%', '0.4%', '0%', '-0.4%', '-0.8%'],
    years: ['2016', '2021', '2026'],
    leftSeries: [1.6, 1.7, 1.9, 1.5, 3.4, 5.8, 5.1, 3.6, 2.8, 2.5, 2.4],
    rightSeries: [0.1, 0.2, 0.1, -0.2, 0.4, 0.7, 0.3, 0.1, 0.2, 0.0, 0.1],
  ),
];
