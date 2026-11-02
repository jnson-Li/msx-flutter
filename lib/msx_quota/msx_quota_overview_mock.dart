/// 美股总览宏观数据的本地数据。三大指数和名人持仓已接接口，不在这里。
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
